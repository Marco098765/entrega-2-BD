from typing import Optional, List
from app.db import get_db_connection
from app.schemas.evaluacion import EvaluacionCreate, EvaluacionUpdate


def crear_evaluacion(
    codigo_resena: str,
    calificacion: int,
    indice_seguridad: int,
    opinion_textual: Optional[str],
    hito_id: Optional[int],
    ruta_id: Optional[int],
    visitante_id: int
) -> dict:
    """Crear una nueva evaluación en la base de datos."""
    from psycopg2 import sql
    
    conn = get_db_connection()
    with conn.cursor() as cur:
        # Ejecutar la inserción; los triggers de BD validarán las reglas
        cur.execute("""
            INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, 
                                  fecha_emision, opinion_textual, verificado, activo, 
                                  visitante_id, hito_id, ruta_id)
            VALUES (%s, %s, %s, CURRENT_TIMESTAMP, %s, FALSE, TRUE, 
                    %s, %s, %s)
            RETURNING id, codigo_resena, calificacion, indice_seguridad, 
                      fecha_emision, verificado, activo, visitante_id, 
                      hito_id, ruta_id
        """, (codigo_resena, calificacion, indice_seguridad, 
              opinion_textual, visitante_id, hito_id, ruta_id))
        
        result = cur.fetchone()
        conn.commit()
        return {
            "id": result[0],
            "codigo_resena": result[1],
            "calificacion": result[2],
            "indice_seguridad": result[3],
            "fecha_emision": result[4],
            "verificado": result[5],
            "activo": result[6],
            "visitante_id": result[7],
            "hito_id": result[8],
            "ruta_id": result[9]
        }


def listar_evaluaciones(
    pagina: int = 1,
    tamanio: int = 10,
    buscar: Optional[str] = None,
    calificación_minima: Optional[int] = None
) -> tuple:
    """Listar evaluaciones con paginado y búsqueda opcional."""
    conn = get_db_connection()
    with conn.cursor() as cur:
        # Construir query de búsqueda
        where_conditions = ["e.activo = TRUE"]
        params = []
        
        if buscar:
            where_conditions.append("(e.opinion_textual ILIKE %s OR h.nombre_hito ILIKE %s OR r.nombre IS NOT NULL)")
            params.extend([f"%{buscar}%", f"%{buscar}%"])
        
        if calificación_minima is not None:
            where_conditions.append("e.calificacion >= %s")
            params.append(calificación_minima)
        
        where_clause = " AND ".join(where_conditions)
        
        # Query de count
        cur.execute(f"""
            SELECT COUNT(*) 
            FROM evaluacion e
            LEFT JOIN hito h ON e.hito_id = h.id
            LEFT JOIN ruta r ON e.ruta_id = r.id
            WHERE {where_clause}
        """, params)
        
        total = cur.fetchone()[0]
        
        # Query con paginado
        offset = (pagina - 1) * tamanio
        cur.execute(f"""
            SELECT e.id, e.codigo_resena, e.calificacion, e.indice_seguridad, 
                   e.fecha_emision, e.verificado, e.activo,
                   h.nombre_hito, r.nombre
            FROM evaluacion e
            LEFT JOIN hito h ON e.hito_id = h.id
            LEFT JOIN ruta r ON e.ruta_id = r.id
            WHERE {where_clause}
            ORDER BY e.fecha_emision DESC
            LIMIT %s OFFSET %s
        """, params + [tamanio, offset])
        
        rows = cur.fetchall()
        evaluaciones = []
        for row in rows:
            evaluaciones.append({
                "id": row[0],
                "codigo_resena": row[1],
                "calificacion": row[2],
                "indice_seguridad": row[3],
                "fecha_emision": row[4],
                "verificado": row[5],
                "activo": row[6],
                "hito_nombre": row[7],
                "ruta_nombre": row[8]
            })
        
        return total, evaluaciones


def obtener_evaluacion(evaluacion_id: int) -> Optional[dict]:
    """Obtener una evaluación por su ID."""
    conn = get_db_connection()
    with conn.cursor() as cur:
        cur.execute("""
            SELECT e.id, e.codigo_resena, e.calificacion, e.indice_seguridad, 
                   e.fecha_emision, e.opinion_textual, e.verificado, e.activo,
                   e.visitante_id, e.hito_id, e.ruta_id,
                   h.nombre_hito, r.nombre
            FROM evaluacion e
            LEFT JOIN hito h ON e.hito_id = h.id
            LEFT JOIN ruta r ON e.ruta_id = r.id
            WHERE e.id = %s AND e.activo = TRUE
        """, (evaluacion_id,))
        
        row = cur.fetchone()
        if row is None:
            return None
        
        return {
            "id": row[0],
            "codigo_resena": row[1],
            "calificacion": row[2],
            "indice_seguridad": row[3],
            "fecha_emision": row[4],
            "opinion_textual": row[5],
            "verificado": row[6],
            "activo": row[7],
            "visitante_id": row[8],
            "hito_id": row[9],
            "ruta_id": row[10],
            "hito_nombre": row[11],
            "ruta_nombre": row[12]
        }


def actualizar_evaluacion(
    evaluacion_id: int,
    calificacion: Optional[int] = None,
    indice_seguridad: Optional[int] = None,
    opinion_textual: Optional[str] = None,
    verificado: Optional[bool] = None,
    activo: Optional[bool] = None
) -> Optional[dict]:
    """Actualizar una evaluación (solo campos proporcionados)."""
    # Construir la query dinámicamente solo con campos que no sean None
    set_clauses = []
    params = []
    
    if calificacion is not None:
        set_clauses.append("calificacion = %s")
        params.append(calificacion)
    if indice_seguridad is not None:
        set_clauses.append("indice_seguridad = %s")
        params.append(indice_seguridad)
    if opinion_textual is not None:
        set_clauses.append("opinion_textual = %s")
        params.append(opinion_textual)
    if verificado is not None:
        set_clauses.append("verificado = %s")
        params.append(verificado)
    if activo is not None:
        set_clauses.append("activo = %s")
        params.append(activo)
    
    if not set_clauses:
        return None
    
    params.append(evaluacion_id)
    update_query = f"UPDATE evaluacion SET {', '.join(set_clauses)} WHERE id = %s RETURNING *"
    
    conn = get_db_connection()
    with conn.cursor() as cur:
        cur.execute(update_query, params)
        row = cur.fetchone()
        conn.commit()
        
        if row is None:
            return None
        
        return {
            "id": row[0],
            "codigo_resena": row[1],
            "calificacion": row[2],
            "indice_seguridad": row[3],
            "fecha_emision": row[4],
            "opinion_textual": row[5],
            "verificado": row[6],
            "activo": row[7],
            "visitante_id": row[8],
            "hito_id": row[9],
            "ruta_id": row[10]
        }


def desactivar_evaluacion(evaluacion_id: int) -> bool:
    """Desactivar (borrado lógico) una evaluación."""
    conn = get_db_connection()
    with conn.cursor() as cur:
        cur.execute("UPDATE evaluacion SET activo = FALSE WHERE id = %s", (evaluacion_id,))
        conn.commit()
        return cur.rowcount > 0
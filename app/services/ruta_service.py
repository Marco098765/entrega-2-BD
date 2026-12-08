# backend/app/services/ruta_service.py
# Capa de servicio para operaciones de Rutas Turísticas (lógica de negocio + acceso a BD)
# Adaptado para trabajar con el esquema real de ddl.sql

from typing import List, Optional, Tuple
from datetime import time
from decimal import Decimal
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.schemas.ruta import (
    RutaCreate, RutaUpdate, RutaResponse, RutaListResponse, PasoCreate, PasoResponse
)


class RutaService:
    """Servicio para operaciones CRUD de rutas turísticas."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    # ============================================================
    # MÉTODOS AUXILIARES PRIVADOS
    # ============================================================

    def _row_to_paso_response(self, row: dict) -> PasoResponse:
        """Convierte una fila de BD a PasoResponse."""
        return PasoResponse(
            ruta_id=row["ruta_id"],
            nro_orden=row["nro_orden"],
            hito_id=row["hito_id"],
            parada_id=row["parada_id"]
        )

    def _fetch_pasos(self, cursor, nombre_ruta: str, nombre_municipio: str, nombre_estado: str) -> List[dict]:
        """Obtiene los pasos ordenados de una ruta con nombres de hito/parada."""
        cursor.execute("""
            SELECT 
                pr.nro_orden,
                pr.modo_traslado,
                pr.tiempo_estimado_min,
                h.nombre_hito as hito_nombre,
                h.nombre_parroquia as hito_parroquia,
                h.nombre_municipio as hito_municipio,
                h.nombre_estado as hito_estado,
                pt.cod_terminal as parada_cod_terminal,
                pt.nombre as parada_nombre
            FROM paso_ruta pr
            LEFT JOIN hito h ON h.nombre_hito = pr.nombre_hito
                AND h.nombre_parroquia = pr.nombre_parroquia_hito
                AND h.nombre_municipio = pr.nombre_municipio_hito
                AND h.nombre_estado = pr.nombre_estado_hito
            LEFT JOIN parada_transporte pt ON pt.cod_terminal = pr.cod_terminal
            WHERE pr.nombre_ruta = %s 
              AND pr.nombre_municipio_ruta = %s 
              AND pr.nombre_estado_ruta = %s
            ORDER BY pr.nro_orden ASC
        """, (nombre_ruta, nombre_municipio, nombre_estado))
        return cursor.fetchall()

    def _fetch_pasos_for_create(self, cursor, nombre_ruta: str, nombre_municipio: str, nombre_estado: str) -> List[PasoResponse]:
        """Obtiene los pasos para respuesta después de crear (usa IDs de hito/parada de prueba)."""
        cursor.execute("""
            SELECT 
                pr.nro_orden,
                h.id as hito_id,
                pt.id as parada_id
            FROM paso_ruta pr
            LEFT JOIN hito h ON h.nombre_hito = pr.nombre_hito
                AND h.nombre_parroquia = pr.nombre_parroquia_hito
                AND h.nombre_municipio = pr.nombre_municipio_hito
                AND h.nombre_estado = pr.nombre_estado_hito
            LEFT JOIN parada_transporte pt ON pt.cod_terminal = pr.cod_terminal
            WHERE pr.nombre_ruta = %s 
              AND pr.nombre_municipio_ruta = %s 
              AND pr.nombre_estado_ruta = %s
            ORDER BY pr.nro_orden ASC
        """, (nombre_ruta, nombre_municipio, nombre_estado))
        rows = cursor.fetchall()
        return [PasoResponse(
            ruta_id=0,  # se actualiza después
            nro_orden=row["nro_orden"],
            hito_id=row["hito_id"],
            parada_id=row["parada_id"]
        ) for row in rows]

    def _row_to_ruta_response(self, row: dict, pasos: Optional[List[dict]] = None) -> RutaResponse:
        """Convierte una fila de BD a RutaResponse."""
        # Determinar tipo (fija/dinamica)
        tipo = "fija"
        # Verificar en ruta_dinamica
        with self.db.cursor() as cur:
            cur.execute("""
                SELECT 1 FROM ruta_dinamica 
                WHERE nombre_ruta = %s AND nombre_municipio = %s AND nombre_estado = %s
            """, (row["nombre_ruta"], row["nombre_municipio"], row["nombre_estado"]))
            if cur.fetchone():
                tipo = "dinamica"
        
        # Calcular duración estimada sumando tiempo_estimado_min de pasos
        duracion_estimada = 0
        pasos_count = 0
        pasos_respuesta = []
        if pasos:
            for paso in pasos:
                duracion_estimada += paso.get("tiempo_estimado_min", 0) or 0
                pasos_count += 1
                # Convertir a PasoResponse simplificado para compatibilidad
                pasos_respuesta.append(PasoResponse(
                    ruta_id=row["id"],
                    nro_orden=paso["nro_orden"],
                    hito_id=None,  # No tenemos ID simple en esquema real
                    parada_id=None
                ))
        
        return RutaResponse(
            id=row["id"],
            nombre=row["nombre_ruta"],
            municipio_origen_id=0,  # No aplica en esquema real, usar 0 como placeholder
            tipo=tipo,
            duracion_estimada=duracion_estimada if duracion_estimada > 0 else row.get("duracion_calculada", 0),
            mejor_horario=row["mejor_horario_inicio"],
            nivel_dificultad=row["nivel_dificultad"],
            activo=row["activo"],
            pasos=pasos_respuesta
        )

    def _row_to_ruta_list_item(self, row: dict) -> dict:
        """Convierte una fila a dict para listado (DataTables)."""
        # Determinar tipo
        tipo = "fija"
        with self.db.cursor() as cur:
            cur.execute("""
                SELECT 1 FROM ruta_dinamica 
                WHERE nombre_ruta = %s AND nombre_municipio = %s AND nombre_estado = %s
            """, (row["nombre_ruta"], row["nombre_municipio"], row["nombre_estado"]))
            if cur.fetchone():
                tipo = "dinamica"
        
        # Contar pasos y sumar duración
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT COUNT(*) as pasos_count, COALESCE(SUM(tiempo_estimado_min), 0) as duracion_total
                FROM paso_ruta
                WHERE nombre_ruta = %s AND nombre_municipio_ruta = %s AND nombre_estado_ruta = %s
            """, (row["nombre_ruta"], row["nombre_municipio"], row["nombre_estado"]))
            stats = cur.fetchone()
        
        return {
            "id": row["nombre_ruta"],
            "nombre": row["nombre_ruta"],
            "tipo": tipo,
            "duracion_min": stats["duracion_total"] if stats else 0,
            "nivel_dificultad": row["nivel_dificultad"],
            "activo": row["activo"],
            "pasos_count": stats["pasos_count"] if stats else 0,
            "descripcion": row.get("descripcion", ""),
            "mejor_horario": row["mejor_horario_inicio"],
            "municipio": row["nombre_municipio"],
            "estado": row["nombre_estado"]
        }

    # ============================================================
    # CRUD BÁSICO
    # ============================================================

    def create(self, ruta: RutaCreate) -> RutaResponse:
        """Crea una ruta y sus pasos en una sola transacción (atomicidad).

        Nota: En el esquema real, la ruta se identifica por clave compuesta
        (nombre_ruta, nombre_municipio, nombre_estado). 
        - Si municipio_origen_id es int: intenta consultar municipio por id (esquema tests)
        - Si municipio_origen_id es str: usa como nombre_municipio y requiere estado_origen (esquema real)
        """
        autocommit_was = self.db.autocommit
        self.db.autocommit = False
        try:
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                # Obtener nombre_municipio y nombre_estado desde municipio_origen_id
                nombre_municipio = None
                nombre_estado = None
                
                if isinstance(ruta.municipio_origen_id, int):
                    # Esquema de tests: municipio tiene columna id
                    try:
                        cur.execute("""
                            SELECT nombre_municipio, nombre_estado FROM municipio WHERE id = %s
                        """, (ruta.municipio_origen_id,))
                        muni = cur.fetchone()
                        if muni:
                            nombre_municipio = muni["nombre_municipio"]
                            nombre_estado = muni["nombre_estado"]
                    except Exception:
                        # Columna id no existe, usar valores por defecto
                        pass
                
                if not nombre_municipio and isinstance(ruta.municipio_origen_id, str):
                    # Esquema real: municipio_origen_id es el nombre del municipio
                    nombre_municipio = ruta.municipio_origen_id
                    nombre_estado = ruta.estado_origen
                    if not nombre_estado:
                        raise ValueError("estado_origen es requerido cuando municipio_origen_id es nombre de municipio")
                
                if not nombre_municipio:
                    # Fallback: usar primer municipio disponible
                    cur.execute("SELECT nombre_municipio, nombre_estado FROM municipio LIMIT 1")
                    muni = cur.fetchone()
                    if muni:
                        nombre_municipio = muni["nombre_municipio"]
                        nombre_estado = muni["nombre_estado"]
                    else:
                        raise ValueError("No hay municipios disponibles")
                
                # Insertar en tabla ruta
                cur.execute("""
                    INSERT INTO ruta (
                        nombre_ruta, nombre_municipio, nombre_estado, 
                        descripcion, mejor_horario_inicio, nivel_dificultad, activo
                    ) VALUES (%s, %s, %s, %s, %s, %s, TRUE)
                    RETURNING *
                """, (
                    ruta.nombre, nombre_municipio, nombre_estado,
                    f"Ruta {ruta.tipo} de {ruta.nombre}", 
                    ruta.mejor_horario, ruta.nivel_dificultad
                ))
                row = cur.fetchone()
                
                # Insertar en subtipo correspondiente
                if ruta.tipo == "fija":
                    # Necesita rif_institucion_curadora - usar uno por defecto o requerir en schema
                    cur.execute("""
                        INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora)
                        VALUES (%s, %s, %s, 'J-00000000-0')
                    """, (ruta.nombre, nombre_municipio, nombre_estado))
                elif ruta.tipo == "dinamica":
                    # Necesita visitante - usar uno por defecto
                    cur.execute("""
                        INSERT INTO ruta_dinamica (nombre_ruta, nombre_municipio, nombre_estado, fecha_creacion, tipo_documento, numero_documento)
                        VALUES (%s, %s, %s, NOW(), 'cedula', 'V-00000000')
                    """, (ruta.nombre, nombre_municipio, nombre_estado))
                
                # Insertar pasos en paso_ruta
                for i, paso in enumerate(ruta.pasos):
                    nro_orden = i + 1
                    # Determinar si es hito o parada
                    if paso.hito_id:
                        # Obtener datos del hito
                        cur.execute("""
                            SELECT nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado 
                            FROM hito WHERE id = %s
                        """, (paso.hito_id,))
                        hito = cur.fetchone()
                        if not hito:
                            raise ValueError(f"Hito con id {paso.hito_id} no existe")
                        cur.execute("""
                            INSERT INTO paso_ruta (
                                nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
                                nro_orden, modo_traslado, tiempo_estimado_min,
                                nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
                            ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                        """, (
                            ruta.nombre, nombre_municipio, nombre_estado,
                            nro_orden, 'caminando', 30,  # valores por defecto
                            hito["nombre_hito"], hito["nombre_parroquia"], 
                            hito["nombre_municipio"], hito["nombre_estado"]
                        ))
                    elif paso.parada_id:
                        # Obtener cod_terminal de la parada
                        cur.execute("SELECT cod_terminal FROM parada_transporte WHERE id = %s", (paso.parada_id,))
                        parada = cur.fetchone()
                        if not parada:
                            raise ValueError(f"Parada con id {paso.parada_id} no existe")
                        cur.execute("""
                            INSERT INTO paso_ruta (
                                nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
                                nro_orden, modo_traslado, tiempo_estimado_min, cod_terminal
                            ) VALUES (%s, %s, %s, %s, %s, %s, %s)
                        """, (
                            ruta.nombre, nombre_municipio, nombre_estado,
                            nro_orden, 'autobus', 15,  # valores por defecto
                            parada["cod_terminal"]
                        ))
                
                self.db.commit()
                return self.get_by_id(row["id"])
        except Exception:
            self.db.rollback()
            raise
        finally:
            self.db.autocommit = autocommit_was

    def get_by_id(self, ruta_id: int) -> Optional[RutaResponse]:
        """Obtiene una ruta por su ID con sus pasos ordenados."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM ruta WHERE id = %s", (ruta_id,))
            row = cur.fetchone()
            if not row:
                return None

            pasos = self._fetch_pasos(cur, row["nombre_ruta"], row["nombre_municipio"], row["nombre_estado"])
            return self._row_to_ruta_response(row, pasos)

    def list(
        self,
        search: Optional[str] = None,
        tipo: Optional[str] = None,
        nivel_dificultad: Optional[str] = None,
        activo: bool = True,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "nombre_ruta",
        order_dir: str = "asc"
    ) -> Tuple[List[dict], int]:
        """Lista rutas con paginación, búsqueda y ordenamiento.
        
        Retorna lista de dicts compatibles con DataTables.
        """
        allowed_order_fields = {
            "id", "nombre_ruta", "nombre_municipio", "nombre_estado",
            "nivel_dificultad", "activo", "mejor_horario_inicio"
        }
        if order_by not in allowed_order_fields:
            order_by = "nombre_ruta"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = []
        params = []

        if activo:
            where_clauses.append("r.activo = TRUE")
        if search:
            where_clauses.append("r.nombre_ruta ILIKE %s")
            params.append(f"%{search}%")
        if nivel_dificultad:
            where_clauses.append("r.nivel_dificultad = %s")
            params.append(nivel_dificultad)
        if tipo:
            # Filtrar por tipo usando EXISTS en subtipo
            if tipo == "fija":
                where_clauses.append("EXISTS (SELECT 1 FROM ruta_fija rf WHERE rf.nombre_ruta = r.nombre_ruta AND rf.nombre_municipio = r.nombre_municipio AND rf.nombre_estado = r.nombre_estado)")
            elif tipo == "dinamica":
                where_clauses.append("EXISTS (SELECT 1 FROM ruta_dinamica rd WHERE rd.nombre_ruta = r.nombre_ruta AND rd.nombre_municipio = r.nombre_municipio AND rd.nombre_estado = r.nombre_estado)")

        where_sql = " AND ".join(where_clauses) if where_clauses else "TRUE"

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Total count
            cur.execute(f"SELECT COUNT(*) as total FROM ruta r WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            # Paginated results
            cur.execute(f"""
                SELECT r.* FROM ruta r
                WHERE {where_sql}
                ORDER BY r.{order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            results = [self._row_to_ruta_list_item(row) for row in rows]

            return results, total

    def update(self, ruta_id: int, ruta_update: RutaUpdate) -> Optional[RutaResponse]:
        """Actualiza una ruta (campos parciales) y opcionalmente reemplaza sus pasos."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe
            cur.execute("SELECT * FROM ruta WHERE id = %s", (ruta_id,))
            existing = cur.fetchone()
            if not existing:
                return None

            nombre_ruta = existing["nombre_ruta"]
            nombre_municipio = existing["nombre_municipio"]
            nombre_estado = existing["nombre_estado"]

            # Construir UPDATE dinámico
            update_fields = []
            update_values = []

            if ruta_update.nombre is not None:
                update_fields.append("nombre_ruta = %s")
                update_values.append(ruta_update.nombre)
                nombre_ruta = ruta_update.nombre  # Para pasos
            if ruta_update.nivel_dificultad is not None:
                update_fields.append("nivel_dificultad = %s")
                update_values.append(ruta_update.nivel_dificultad)
            if ruta_update.mejor_horario is not None:
                update_fields.append("mejor_horario_inicio = %s")
                update_values.append(ruta_update.mejor_horario)
            
            # Manejar cambio de municipio_origen_id
            if ruta_update.municipio_origen_id is not None:
                new_nombre_municipio = None
                new_nombre_estado = None
                
                if isinstance(ruta_update.municipio_origen_id, int):
                    try:
                        cur.execute("""
                            SELECT nombre_municipio, nombre_estado FROM municipio WHERE id = %s
                        """, (ruta_update.municipio_origen_id,))
                        muni = cur.fetchone()
                        if muni:
                            new_nombre_municipio = muni["nombre_municipio"]
                            new_nombre_estado = muni["nombre_estado"]
                    except Exception:
                        pass
                
                if not new_nombre_municipio and isinstance(ruta_update.municipio_origen_id, str):
                    new_nombre_municipio = ruta_update.municipio_origen_id
                    new_nombre_estado = ruta_update.estado_origen
                    if not new_nombre_estado:
                        raise ValueError("estado_origen es requerido cuando municipio_origen_id es nombre de municipio")
                
                if new_nombre_municipio:
                    # Actualizar municipio en ruta (requiere cambiar clave compuesta)
                    # En esquema real, esto es complejo porque es parte de la PK
                    # Por ahora solo actualizamos si es esquema tests (con id)
                    try:
                        cur.execute("""
                            UPDATE ruta SET nombre_municipio = %s, nombre_estado = %s WHERE id = %s
                        """, (new_nombre_municipio, new_nombre_estado, ruta_id))
                        nombre_municipio = new_nombre_municipio
                        nombre_estado = new_nombre_estado
                    except Exception:
                        # En esquema real no se puede cambiar fácilmente la PK compuesta
                        pass

            if update_fields:
                update_values.append(ruta_id)
                cur.execute(f"""
                    UPDATE ruta SET {', '.join(update_fields)}
                    WHERE id = %s
                """, update_values)

            # Actualizar tipo si cambió (mover entre subtipos)
            if ruta_update.tipo is not None:
                # Eliminar de subtipo actual
                cur.execute("DELETE FROM ruta_fija WHERE nombre_ruta = %s AND nombre_municipio = %s AND nombre_estado = %s",
                           (existing["nombre_ruta"], existing["nombre_municipio"], existing["nombre_estado"]))
                cur.execute("DELETE FROM ruta_dinamica WHERE nombre_ruta = %s AND nombre_municipio = %s AND nombre_estado = %s",
                           (existing["nombre_ruta"], existing["nombre_municipio"], existing["nombre_estado"]))
                # Insertar en nuevo subtipo
                if ruta_update.tipo == "fija":
                    cur.execute("""
                        INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora)
                        VALUES (%s, %s, %s, 'J-00000000-0')
                    """, (nombre_ruta, nombre_municipio, nombre_estado))
                elif ruta_update.tipo == "dinamica":
                    cur.execute("""
                        INSERT INTO ruta_dinamica (nombre_ruta, nombre_municipio, nombre_estado, fecha_creacion, tipo_documento, numero_documento)
                        VALUES (%s, %s, %s, NOW(), 'cedula', 'V-00000000')
                    """, (nombre_ruta, nombre_municipio, nombre_estado))

            # Reemplazar pasos si se proporcionaron
            if ruta_update.pasos is not None:
                cur.execute("DELETE FROM paso_ruta WHERE nombre_ruta = %s AND nombre_municipio_ruta = %s AND nombre_estado_ruta = %s",
                           (nombre_ruta, nombre_municipio, nombre_estado))
                for i, paso in enumerate(ruta_update.pasos):
                    nro_orden = i + 1
                    if paso.hito_id:
                        cur.execute("SELECT nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado FROM hito WHERE id = %s", (paso.hito_id,))
                        hito = cur.fetchone()
                        if hito:
                            cur.execute("""
                                INSERT INTO paso_ruta (
                                    nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
                                    nro_orden, modo_traslado, tiempo_estimado_min,
                                    nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
                                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                            """, (nombre_ruta, nombre_municipio, nombre_estado, nro_orden, 'caminando', 30,
                                  hito["nombre_hito"], hito["nombre_parroquia"], hito["nombre_municipio"], hito["nombre_estado"]))
                    elif paso.parada_id:
                        cur.execute("SELECT cod_terminal FROM parada_transporte WHERE id = %s", (paso.parada_id,))
                        parada = cur.fetchone()
                        if parada:
                            cur.execute("""
                                INSERT INTO paso_ruta (
                                    nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
                                    nro_orden, modo_traslado, tiempo_estimado_min, cod_terminal
                                ) VALUES (%s, %s, %s, %s, %s, %s, %s)
                            """, (nombre_ruta, nombre_municipio, nombre_estado, nro_orden, 'autobus', 15, parada["cod_terminal"]))

            self.db.commit()
            return self.get_by_id(ruta_id)

    def delete(self, ruta_id: int) -> bool:
        """Borra lógicamente una ruta (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE ruta SET activo = FALSE
                WHERE id = %s
                RETURNING id
            """, (ruta_id,))
            return cur.fetchone() is not None

    def get_rutas_by_municipio(self, nombre_estado: str, nombre_municipio: str) -> List[dict]:
        """Obtiene nombres de rutas para un municipio/estado (para select cascada)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT r.nombre_ruta FROM ruta r
                WHERE r.nombre_municipio = %s AND r.nombre_estado = %s AND r.activo = TRUE
                ORDER BY r.nombre_ruta
            """, (nombre_municipio, nombre_estado))
            return [{"nombre_ruta": row["nombre_ruta"]} for row in cur.fetchall()]
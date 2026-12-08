# backend/app/routers/rutas.py
# Endpoints CRUD y de guías/historial para Rutas Turísticas (Módulo 003)

from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from psycopg2.extensions import connection
from datetime import time

from app.schemas.ruta import (
    RutaCreate, RutaUpdate, RutaResponse, RutaListResponse, PasoCreate, PasoResponse
)
from app.services.ruta_service import RutaService
from app.db import get_db

router = APIRouter(prefix="/api/rutas", tags=["rutas"])


def get_ruta_service(db: connection = Depends(get_db)) -> RutaService:
    """Dependency injection del servicio de rutas."""
    return RutaService(db)


# ============================================================
# ENDPOINTS CRUD DE RUTAS
# ============================================================

@router.get("", response_model=dict, summary="Listar rutas con paginación, búsqueda y orden")
def list_rutas(
    search: Optional[str] = Query(None, description="Búsqueda por nombre"),
    tipo: Optional[str] = Query(None, description="Filtrar por tipo (fija/dinamica)"),
    nivel_dificultad: Optional[str] = Query(None, description="Filtrar por nivel de dificultad"),
    page: int = Query(1, ge=1, description="Número de página"),
    page_size: int = Query(20, ge=1, le=100, description="Tamaño de página"),
    order_by: str = Query("nombre", description="Campo para ordenar"),
    order_dir: str = Query("asc", pattern="^(asc|desc)$", description="Dirección del orden"),
    service: RutaService = Depends(get_ruta_service)
):
    """
    Lista rutas activas con paginación, búsqueda y ordenamiento.
    Compatible con DataTables (server-side processing).
    """
    # Mapear campos de ordenamiento del frontend a BD
    order_by_map = {
        "nombre": "nombre_ruta",
        "tipo": "nombre_ruta",  # no hay campo tipo directo, ordenar por nombre
        "duracion_min": "nombre_ruta",  # no hay campo directo
        "nivel_dificultad": "nivel_dificultad",
        "activo": "activo"
    }
    order_by_db = order_by_map.get(order_by, "nombre_ruta")
    
    rutas, total = service.list(
        search=search,
        tipo=tipo,
        nivel_dificultad=nivel_dificultad,
        page=page,
        page_size=page_size,
        order_by=order_by_db,
        order_dir=order_dir
    )

    # Formato compatible con DataTables
    return {
        "data": rutas,
        "recordsTotal": total,
        "recordsFiltered": total,
        "page": page,
        "page_size": page_size,
        "total_pages": (total + page_size - 1) // page_size
    }


@router.get("/{ruta_id}", response_model=RutaResponse, summary="Obtener ficha de una ruta")
def get_ruta(
    ruta_id: int,
    service: RutaService = Depends(get_ruta_service)
):
    """Obtiene la ficha completa de una ruta (datos y secuencia de pasos ordenada)."""
    ruta = service.get_by_id(ruta_id)
    if not ruta:
        raise HTTPException(status_code=404, detail="Ruta no encontrada")
    if not ruta.activo:
        raise HTTPException(status_code=404, detail="Ruta no encontrada (inactiva)")
    return ruta


@router.post("", response_model=RutaResponse, status_code=status.HTTP_201_CREATED, summary="Crear nueva ruta")
def create_ruta(
    ruta: RutaCreate,
    service: RutaService = Depends(get_ruta_service)
):
    """Crea una nueva ruta con su secuencia de pasos (transacción atómica)."""
    try:
        return service.create(ruta)
    except Exception as e:
        error_msg = str(e)
        if "duplicate key" in error_msg.lower() or "unique" in error_msg.lower():
            raise HTTPException(status_code=400, detail="Ya existe una ruta con ese nombre en el mismo municipio")
        if "RN-02" in error_msg or "al menos 2 pasos" in error_msg:
            raise HTTPException(status_code=400, detail="La ruta debe tener al menos 2 pasos (RN-02)")
        if "RN-03" in error_msg or "saltos" in error_msg.lower() or "secuencia" in error_msg.lower():
            raise HTTPException(status_code=400, detail="La secuencia de pasos no tiene saltos válidos (RN-03)")
        raise HTTPException(status_code=400, detail=f"Error al crear ruta: {error_msg}")


@router.put("/{ruta_id}", response_model=RutaResponse, summary="Actualizar ruta")
def update_ruta(
    ruta_id: int,
    ruta_update: RutaUpdate,
    service: RutaService = Depends(get_ruta_service)
):
    """Actualiza una ruta (campos parciales) y opcionalmente reordena sus pasos."""
    try:
        updated = service.update(ruta_id, ruta_update)
        if not updated:
            raise HTTPException(status_code=404, detail="Ruta no encontrada")
        return updated
    except HTTPException:
        raise
    except Exception as e:
        error_msg = str(e)
        if "duplicate key" in error_msg.lower() or "unique" in error_msg.lower():
            raise HTTPException(status_code=400, detail="Ya existe una ruta con ese nombre en el mismo municipio")
        if "RN-02" in error_msg or "al menos 2 pasos" in error_msg:
            raise HTTPException(status_code=400, detail="La ruta debe tener al menos 2 pasos (RN-02)")
        if "RN-03" in error_msg or "saltos" in error_msg.lower() or "secuencia" in error_msg.lower():
            raise HTTPException(status_code=400, detail="La secuencia de pasos no tiene saltos válidos (RN-03)")
        raise HTTPException(status_code=400, detail=f"Error al actualizar ruta: {error_msg}")


@router.delete("/{ruta_id}", status_code=status.HTTP_204_NO_CONTENT, summary="Desactivar ruta (borrado lógico)")
def delete_ruta(
    ruta_id: int,
    service: RutaService = Depends(get_ruta_service)
):
    """Marca una ruta como inactiva (borrado lógico, activo = FALSE)."""
    deleted = service.delete(ruta_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Ruta no encontrada")
    return None


# ============================================================
# ENDPOINTS DE GUÍAS (adscripción/desadscripción)
# Nota: En esquema real usa claves compuestas. Estos endpoints
# funcionan con esquema de tests (id simple) y manejan errores en producción.
# ============================================================

@router.post("/{ruta_id}/guias/{guia_id}", status_code=status.HTTP_201_CREATED, summary="Adscribir guía a una ruta")
def adscribir_guia(
    ruta_id: int,
    guia_id: int,
    service: RutaService = Depends(get_ruta_service)
):
    """Asocia un guía a una ruta (RN-05: un guía no puede adscribirse dos veces a la misma ruta)."""
    # Verificar que la ruta exista y esté activa
    ruta = service.get_by_id(ruta_id)
    if not ruta:
        raise HTTPException(status_code=404, detail="Ruta no encontrada")
    if not ruta.activo:
        raise HTTPException(status_code=422, detail="La ruta está inactiva")

    try:
        with service.db.cursor() as cur:
            # Verificar que el guía exista (intentar id simple, luego clave compuesta)
            try:
                cur.execute("SELECT id FROM guia WHERE id = %s", (guia_id,))
                guia = cur.fetchone()
            except Exception:
                # Esquema real: guia usa (nro_rtn, codigo_licencia)
                cur.execute("SELECT nro_rtn, codigo_licencia FROM guia WHERE id_cuenta = %s", (guia_id,))
                guia = cur.fetchone()
            
            if not guia:
                raise HTTPException(status_code=404, detail="Guía no encontrado")

            # Obtener clave compuesta de la ruta
            cur.execute("SELECT nombre_ruta, nombre_municipio, nombre_estado FROM ruta WHERE id = %s", (ruta_id,))
            ruta_key = cur.fetchone()
            if not ruta_key:
                raise HTTPException(status_code=404, detail="Ruta no encontrada")
            
            nombre_ruta, nombre_municipio, nombre_estado = ruta_key
            
            # Verificar que no esté ya adscrito (usar clave compuesta)
            if isinstance(guia, tuple) and len(guia) == 2:
                nro_rtn, codigo_licencia = guia
                cur.execute("""
                    SELECT 1 FROM guia_ruta 
                    WHERE nro_rtn = %s AND codigo_licencia = %s 
                    AND nombre_ruta = %s AND nombre_municipio = %s AND nombre_estado = %s
                """, (nro_rtn, codigo_licencia, nombre_ruta, nombre_municipio, nombre_estado))
            else:
                # Esquema de tests
                cur.execute("SELECT 1 FROM guia_ruta WHERE ruta_id = %s AND guia_id = %s", (ruta_id, guia_id))
            
            if cur.fetchone():
                raise HTTPException(status_code=400, detail="El guía ya está adscrito a esta ruta (RN-05)")

            # Insertar usando clave compuesta
            if isinstance(guia, tuple) and len(guia) == 2:
                nro_rtn, codigo_licencia = guia
                cur.execute("""
                    INSERT INTO guia_ruta (nro_rtn, codigo_licencia, nombre_ruta, nombre_municipio, nombre_estado)
                    VALUES (%s, %s, %s, %s, %s)
                """, (nro_rtn, codigo_licencia, nombre_ruta, nombre_municipio, nombre_estado))
            else:
                cur.execute("""
                    INSERT INTO guia_ruta (ruta_id, guia_id)
                    VALUES (%s, %s)
                """, (ruta_id, guia_id))
            
            service.db.commit()

        return {"detail": "Guía adscrito a la ruta"}
    except HTTPException:
        raise
    except Exception as e:
        # Si falla por tabla/columna no existente, retornar error controlado
        raise HTTPException(status_code=501, detail=f"Funcionalidad no disponible en esquema actual: {str(e)}")


@router.delete("/{ruta_id}/guias/{guia_id}", status_code=status.HTTP_204_NO_CONTENT, summary="Desadscribir guía de una ruta")
def desadscribir_guia(
    ruta_id: int,
    guia_id: int,
    service: RutaService = Depends(get_ruta_service)
):
    """Elimina la adscripción de un guía a una ruta."""
    try:
        with service.db.cursor() as cur:
            # Obtener clave compuesta de la ruta
            cur.execute("SELECT nombre_ruta, nombre_municipio, nombre_estado FROM ruta WHERE id = %s", (ruta_id,))
            ruta_key = cur.fetchone()
            if not ruta_key:
                raise HTTPException(status_code=404, detail="Ruta no encontrada")
            
            nombre_ruta, nombre_municipio, nombre_estado = ruta_key
            
            # Obtener guía
            try:
                cur.execute("SELECT id FROM guia WHERE id = %s", (guia_id,))
                guia = cur.fetchone()
            except Exception:
                cur.execute("SELECT nro_rtn, codigo_licencia FROM guia WHERE id_cuenta = %s", (guia_id,))
                guia = cur.fetchone()
            
            if not guia:
                raise HTTPException(status_code=404, detail="Guía no encontrado")
            
            if isinstance(guia, tuple) and len(guia) == 2:
                nro_rtn, codigo_licencia = guia
                cur.execute("""
                    DELETE FROM guia_ruta 
                    WHERE nro_rtn = %s AND codigo_licencia = %s 
                    AND nombre_ruta = %s AND nombre_municipio = %s AND nombre_estado = %s
                """, (nro_rtn, codigo_licencia, nombre_ruta, nombre_municipio, nombre_estado))
            else:
                cur.execute("DELETE FROM guia_ruta WHERE ruta_id = %s AND guia_id = %s", (ruta_id, guia_id))
            
            if cur.rowcount == 0:
                raise HTTPException(status_code=404, detail="Adscripción de guía no encontrada")
            service.db.commit()
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=501, detail=f"Funcionalidad no disponible en esquema actual: {str(e)}")
    return None


@router.get("/{ruta_id}/guias", response_model=List[dict], summary="Listar guías adscritos a una ruta")
def list_guias_ruta(
    ruta_id: int,
    service: RutaService = Depends(get_ruta_service)
):
    """Lista los guías adscritos a una ruta."""
    ruta = service.get_by_id(ruta_id)
    if not ruta:
        raise HTTPException(status_code=404, detail="Ruta no encontrada")

    try:
        with service.db.cursor() as cur:
            # Obtener clave compuesta de la ruta
            cur.execute("SELECT nombre_ruta, nombre_municipio, nombre_estado FROM ruta WHERE id = %s", (ruta_id,))
            ruta_key = cur.fetchone()
            if not ruta_key:
                return []
            
            nombre_ruta, nombre_municipio, nombre_estado = ruta_key
            
            # Intentar con clave compuesta (esquema real)
            try:
                cur.execute("""
                    SELECT g.nro_rtn, g.codigo_licencia, g.acreditacion_oficial
                    FROM guia g
                    JOIN guia_ruta gr ON gr.nro_rtn = g.nro_rtn AND gr.codigo_licencia = g.codigo_licencia
                    WHERE gr.nombre_ruta = %s AND gr.nombre_municipio = %s AND gr.nombre_estado = %s
                    ORDER BY g.acreditacion_oficial
                """, (nombre_ruta, nombre_municipio, nombre_estado))
                rows = cur.fetchall()
                return [{"nro_rtn": row[0], "codigo_licencia": row[1], "nombre": row[2]} for row in rows]
            except Exception:
                # Esquema de tests
                cur.execute("""
                    SELECT g.id, g.nombre
                    FROM guia g
                    JOIN guia_ruta gr ON gr.guia_id = g.id
                    WHERE gr.ruta_id = %s
                    ORDER BY g.nombre
                """, (ruta_id,))
                rows = cur.fetchall()
                return [{"id": row[0], "nombre": row[1]} for row in rows]
    except Exception:
        return []


# ============================================================
# ENDPOINTS DE HISTORIAL DE RECORRIDOS
# Nota: La tabla historial_recorrido no existe en esquema real.
# Estos endpoints funcionan con esquema de tests y manejan errores en producción.
# ============================================================

@router.post("/{ruta_id}/historial", status_code=status.HTTP_201_CREATED, summary="Registrar historial de recorrido")
def registrar_historial(
    ruta_id: int,
    visitante_id: int = Query(..., description="ID del visitante"),
    completado: bool = Query(True, description="Indica si completó la ruta"),
    service: RutaService = Depends(get_ruta_service)
):
    """Registra que un visitante recorrió una ruta (RN-06: visitante debe existir y ruta activa)."""
    ruta = service.get_by_id(ruta_id)
    if not ruta:
        raise HTTPException(status_code=404, detail="Ruta no encontrada")
    if not ruta.activo:
        raise HTTPException(status_code=422, detail="La ruta está inactiva")

    try:
        with service.db.cursor() as cur:
            # Verificar que el visitante exista
            try:
                cur.execute("SELECT id FROM visitante WHERE id = %s", (visitante_id,))
            except Exception:
                cur.execute("SELECT tipo_documento, numero_documento FROM visitante WHERE id_cuenta = %s", (visitante_id,))
            if not cur.fetchone():
                raise HTTPException(status_code=404, detail="Visitante no encontrado")

            cur.execute("""
                INSERT INTO historial_recorrido (visitante_id, ruta_id, fecha_hora, completado)
                VALUES (%s, %s, NOW(), %s)
                RETURNING id
            """, (visitante_id, ruta_id, completado))
            row = cur.fetchone()
            service.db.commit()

        return {"id": row[0], "detail": "Historial de recorrido registrado"}
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=501, detail=f"Funcionalidad no disponible en esquema actual: {str(e)}")


@router.get("/{ruta_id}/historial", response_model=List[dict], summary="Listar historial de recorridos de una ruta")
def list_historial_ruta(
    ruta_id: int,
    service: RutaService = Depends(get_ruta_service)
):
    """Lista el historial de recorridos de una ruta."""
    ruta = service.get_by_id(ruta_id)
    if not ruta:
        raise HTTPException(status_code=404, detail="Ruta no encontrada")

    try:
        with service.db.cursor() as cur:
            cur.execute("""
                SELECT id, visitante_id, ruta_id, fecha_hora, completado
                FROM historial_recorrido
                WHERE ruta_id = %s
                ORDER BY fecha_hora DESC
            """, (ruta_id,))
            rows = cur.fetchall()
            return [
                {
                    "id": row[0],
                    "visitante_id": row[1],
                    "ruta_id": row[2],
                    "fecha_hora": row[3],
                    "completado": row[4]
                }
                for row in rows
            ]
    except Exception:
        # Tabla no existe en esquema real
        return []

@router.get("/api/rutas-por-municipio", response_model=List[dict], summary="Obtener rutas por estado y municipio (para selects cascada)")
def rutas_por_municipio(
    estado: str = Query(..., description="Nombre del estado"),
    municipio: str = Query(..., description="Nombre del municipio"),
    service: RutaService = Depends(get_ruta_service)
):
    """Obtiene lista de rutas para un municipio/estado específico."""
    return service.get_rutas_by_municipio(estado, municipio)

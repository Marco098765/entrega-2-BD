# backend/app/routers/incidencias.py
# Endpoints API para Incidencias

from datetime import datetime
from decimal import Decimal
from typing import List, Optional
from pydantic import BaseModel
from fastapi import APIRouter, Depends, HTTPException, Query, status
from psycopg2.extensions import connection

from app.schemas.incidencia import (
    IncidenciaCreate, IncidenciaUpdate, IncidenciaResponse
)
from app.services.incidencia_service import IncidenciaService
from app.db import get_db

router = APIRouter(prefix="/api/incidencias", tags=["incidencias"])


class CerrarIncidenciaRequest(BaseModel):
    """Schema para cerrar incidencia con RIF de institución."""
    institucion_cierra_rif: str


def get_incidencia_service(db: connection = Depends(get_db)) -> IncidenciaService:
    """Dependency injection del servicio de incidencias."""
    return IncidenciaService(db)


@router.get("", response_model=dict, summary="Listar incidencias con paginación, búsqueda y orden")
def list_incidencias(
    search: Optional[str] = Query(None, description="Búsqueda por narrativa o severidad"),
    estado: Optional[str] = Query(None, description="Filtrar por estado"),
    severidad: Optional[str] = Query(None, description="Filtrar por severidad"),
    page: int = Query(1, ge=1, description="Número de página"),
    page_size: int = Query(20, ge=1, le=100, description="Tamaño de página"),
    order_by: str = Query("numero_reporte", description="Campo para ordenar"),
    order_dir: str = Query("desc", pattern="^(asc|desc)$", description="Dirección del orden"),
    service: IncidenciaService = Depends(get_incidencia_service)
):
    """
    Lista incidencias con paginación, búsqueda y ordenamiento.
    Compatible con DataTables (server-side processing).
    """
    incidencias, total = service.list(
        search=search,
        estado=estado,
        severidad=severidad,
        page=page,
        page_size=page_size,
        order_by=order_by,
        order_dir=order_dir
    )
    
    # Formato compatible con DataTables
    return {
        "data": incidencias,
        "recordsTotal": total,
        "recordsFiltered": total,
        "page": page,
        "page_size": page_size,
        "total_pages": (total + page_size - 1) // page_size
    }


@router.get("", response_model=List[IncidenciaResponse], summary="Listar incidencias (solo respuesta)")
def list_incidencias_simple(
    search: Optional[str] = Query(None, description="Búsqueda por narrativa o severidad"),
    estado: Optional[str] = Query(None, description="Filtrar por estado"),
    severidad: Optional[str] = Query(None, description="Filtrar por severidad"),
    service: IncidenciaService = Depends(get_incidencia_service)
):
    """Lista incidencias simplificado sin metadatos de paginación."""
    incidencias, _ = service.list(
        search=search,
        estado=estado,
        severidad=severidad,
        page=1,
        page_size=1000,
    )
    return incidencias


@router.post("", response_model=IncidenciaResponse, status_code=status.HTTP_201_CREATED, summary="Crear nueva incidencia")
def create_incidencia(
    incidencia: IncidenciaCreate,
    service: IncidenciaService = Depends(get_incidencia_service)
):
    """Crea una nueva incidencia."""
    try:
        return service.create(incidencia)
    except Exception as e:
        error_msg = str(e)
        # Capturar errores de validación de BD (triggers, FK violations, etc.)
        if "exclusiva" in error_msg.lower() or "hito y tramo" in error_msg.lower():
            raise HTTPException(status_code=400, detail=error_msg)
        if "preliminar" in error_msg.lower() or "RN-01" in error_msg.lower():
            raise HTTPException(status_code=400, detail=error_msg)
        if "resuelto" in error_msg.lower() or "institucion" in error_msg.lower() or "RN-02" in error_msg.lower():
            raise HTTPException(status_code=400, detail=error_msg)
        raise HTTPException(status_code=400, detail=f"Error al crear incidencia: {error_msg}")


@router.get("/{numero_reporte}", response_model=IncidenciaResponse, summary="Obtener incidencia por número")
def get_incidencia(
    numero_reporte: int,
    service: IncidenciaService = Depends(get_incidencia_service)
):
    """Obtiene una incidencia por su número de reporte."""
    incidencia = service.get_by_id(numero_reporte)
    if not incidencia:
        raise HTTPException(status_code=404, detail="Incidencia no encontrada")
    return incidencia


@router.put("/{numero_reporte}/verificar", response_model=IncidenciaResponse, summary="Verificar incidencia (Institución)")
def verificar_incidencia(
    numero_reporte: int,
    service: IncidenciaService = Depends(get_incidencia_service)
):
    """Cambia estado de 'preliminar' a 'activo', ratificando o cambiando la severidad."""
    incidencia = service.get_by_id(numero_reporte)
    if not incidencia:
        raise HTTPException(status_code=404, detail="Incidencia no encontrada")
    
    if incidencia.estado_reporte != 'preliminar':
        raise HTTPException(status_code=400, detail=f"Solo se pueden verificar incidencias en estado 'preliminar', actual estado: {incidencia.estado_reporte}")
    
    # Actualizar estado a 'activo' (la institución ratifica la incidencia)
    actualizada = service.update(numero_reporte, IncidenciaUpdate(
        estado_reporte='activo',
    ))
    return actualizada


@router.put("/{numero_reporte}/rechazar", response_model=IncidenciaResponse, summary="Rechazar incidencia (Institución)")
def rechazar_incidencia(
    numero_reporte: int,
    service: IncidenciaService = Depends(get_incidencia_service)
):
    """Cambia estado de 'preliminar' a 'rechazado'."""
    incidencia = service.get_by_id(numero_reporte)
    if not incidencia:
        raise HTTPException(status_code=404, detail="Incidencia no encontrada")
    
    if incidencia.estado_reporte != 'preliminar':
        raise HTTPException(status_code=400, detail=f"Solo se pueden rechazar incidencias en estado 'preliminar', actual estado: {incidencia.estado_reporte}")
    
    actualizada = service.update(numero_reporte, IncidenciaUpdate(
        estado_reporte='rechazado',
    ))
    return actualizada


@router.put("/{numero_reporte}/cerrar", response_model=IncidenciaResponse, summary="Cerrar incidencia (Institución)")
def cerrar_incidencia(
    numero_reporte: int,
    payload: CerrarIncidenciaRequest,
    service: IncidenciaService = Depends(get_incidencia_service)
):
    """Cambia estado de 'activo' a 'resuelto'. Registra fecha/hora de cierre y RIF de la institución."""
    incidencia = service.get_by_id(numero_reporte)
    if not incidencia:
        raise HTTPException(status_code=404, detail="Incidencia no encontrada")
    
    if incidencia.estado_reporte != 'activo':
        raise HTTPException(status_code=400, detail=f"Solo se pueden cerrar incidencias en estado 'activo', actual estado: {incidencia.estado_reporte}")
    
    # Actualizar estado a 'resuelto' con el RIF de la institución
    actualizada = service.update(numero_reporte, IncidenciaUpdate(
        estado_reporte='resuelto',
        institucion_cierra_rif=payload.institucion_cierra_rif
    ))
    return actualizada


@router.post("/{numero_reporte}/prorrogas", response_model=IncidenciaResponse, summary="Registrar prórroga")
def registrar_prorroga(
    numero_reporte: int,
    servicio_prorroga: dict,
    service: IncidenciaService = Depends(get_incidencia_service)
):
    """Extiende la fecha estimada de resolución con justificación."""
    incidencia = service.get_by_id(numero_reporte)
    if not incidencia:
        raise HTTPException(status_code=404, detail="Incidencia no encontrada")
    
    if incidencia.estado_reporte not in ('preliminar', 'activo'):
        raise HTTPException(status_code=400, detail=f"No se puede registrar prórroga en estado '{incidencia.estado_reporte}'")
    
    nueva_fecha = servicio_prorroga.get("nueva_fecha_resolucion")
    justificacion = servicio_prorroga.get("justificacion", "")
    
    if not nueva_fecha:
        raise HTTPException(status_code=400, detail="Se requiere nueva_fecha_resolucion")
    
    with service.db.cursor() as cur:
        # Insertar prórroga
        cur.execute("""
            INSERT INTO incidencia_prorroga (numero_reporte, nueva_fecha_resolucion, justificacion, fecha_registro)
            VALUES (%s, %s, %s, CURRENT_TIMESTAMP)
        """, (numero_reporte, nueva_fecha, justificacion))
        
        # Actualizar fecha estimada de la incidencia
        cur.execute("""
            UPDATE incidencia SET fecha_estimada_resolucion = %s
            WHERE numero_reporte = %s
        """, (nueva_fecha, numero_reporte))
    
    return service.get_by_id(numero_reporte)
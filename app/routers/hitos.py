# backend/app/routers/hitos.py
# Endpoints CRUD y Haversine para Hitos

from decimal import Decimal
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from psycopg2.extensions import connection

from app.schemas.hito import (
    HitoCreate, HitoUpdate, HitoResponse,
    HitoCercanoParams, HitoCercanoResponse
)
from app.services.hito_service import HitoService
from app.db import get_db

router = APIRouter(prefix="/api/hitos", tags=["hitos"])


def get_hito_service(db: connection = Depends(get_db)) -> HitoService:
    """Dependency injection del servicio de hitos."""
    return HitoService(db)


@router.get("", response_model=dict, summary="Listar hitos con paginación, búsqueda y orden")
def list_hitos(
    search: Optional[str] = Query(None, description="Búsqueda por nombre o descripción"),
    estado: Optional[str] = Query(None, description="Filtrar por estado"),
    municipio: Optional[str] = Query(None, description="Filtrar por municipio"),
    parroquia: Optional[str] = Query(None, description="Filtrar por parroquia"),
    estado_operativo: Optional[str] = Query(None, description="Filtrar por estado operativo"),
    libre_acceso: Optional[bool] = Query(None, description="Filtrar por libre acceso"),
    page: int = Query(1, ge=1, description="Número de página"),
    page_size: int = Query(20, ge=1, le=100, description="Tamaño de página"),
    order_by: str = Query("nombre_hito", description="Campo para ordenar"),
    order_dir: str = Query("asc", pattern="^(asc|desc)$", description="Dirección del orden"),
    service: HitoService = Depends(get_hito_service)
):
    """
    Lista hitos activos con paginación, búsqueda y ordenamiento.
    Compatible con DataTables (server-side processing).
    """
    hitos, total = service.list(
        search=search,
        estado=estado,
        municipio=municipio,
        parroquia=parroquia,
        estado_operativo=estado_operativo,
        libre_acceso=libre_acceso,
        page=page,
        page_size=page_size,
        order_by=order_by,
        order_dir=order_dir
    )
    
    # Formato compatible con DataTables
    return {
        "data": hitos,
        "recordsTotal": total,
        "recordsFiltered": total,
        "page": page,
        "page_size": page_size,
        "total_pages": (total + page_size - 1) // page_size
    }


@router.get("/{nombre_hito}/{nombre_parroquia}/{nombre_municipio}/{nombre_estado}", 
            response_model=HitoResponse, summary="Obtener ficha integral de un hito")
def get_hito(
    nombre_hito: str,
    nombre_parroquia: str,
    nombre_municipio: str,
    nombre_estado: str,
    service: HitoService = Depends(get_hito_service)
):
    """Obtiene la ficha completa de un hito (datos, categorías, horarios, anclajes AR)."""
    hito = service.get_by_id(nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
    if not hito:
        raise HTTPException(status_code=404, detail="Hito no encontrado")
    if not hito.activo:
        raise HTTPException(status_code=404, detail="Hito no encontrado (inactivo)")
    return hito


@router.post("", response_model=HitoResponse, status_code=status.HTTP_201_CREATED, summary="Crear nuevo hito")
def create_hito(
    hito: HitoCreate,
    service: HitoService = Depends(get_hito_service)
):
    """Crea un nuevo hito con sus categorías y horarios."""
    try:
        return service.create(hito)
    except Exception as e:
        # Capturar errores de BD (unique constraint, triggers, etc.)
        error_msg = str(e)
        if "duplicate key" in error_msg.lower() or "unique" in error_msg.lower():
            raise HTTPException(status_code=400, detail="Ya existe un hito con ese nombre en la misma delimitación")
        if "RN-05" in error_msg or "categoría" in error_msg.lower():
            raise HTTPException(status_code=400, detail="El hito debe tener al menos una categoría (RN-05)")
        if "RN-07" in error_msg or "libre_acceso" in error_msg.lower():
            raise HTTPException(status_code=400, detail=error_msg)
        raise HTTPException(status_code=400, detail=f"Error al crear hito: {error_msg}")


@router.put("/{nombre_hito}/{nombre_parroquia}/{nombre_municipio}/{nombre_estado}", 
            response_model=HitoResponse, summary="Actualizar hito")
def update_hito(
    nombre_hito: str,
    nombre_parroquia: str,
    nombre_municipio: str,
    nombre_estado: str,
    hito_update: HitoUpdate,
    service: HitoService = Depends(get_hito_service)
):
    """Actualiza un hito (campos parciales)."""
    try:
        updated = service.update(nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, hito_update)
        if not updated:
            raise HTTPException(status_code=404, detail="Hito no encontrado")
        return updated
    except HTTPException:
        raise
    except Exception as e:
        error_msg = str(e)
        if "duplicate key" in error_msg.lower() or "unique" in error_msg.lower():
            raise HTTPException(status_code=400, detail="Ya existe un hito con ese nombre en la misma delimitación")
        if "RN-05" in error_msg or "categoría" in error_msg.lower():
            raise HTTPException(status_code=400, detail="El hito debe tener al menos una categoría (RN-05)")
        if "RN-07" in error_msg or "libre_acceso" in error_msg.lower():
            raise HTTPException(status_code=400, detail=error_msg)
        raise HTTPException(status_code=400, detail=f"Error al actualizar hito: {error_msg}")


@router.delete("/{nombre_hito}/{nombre_parroquia}/{nombre_municipio}/{nombre_estado}", 
               status_code=status.HTTP_204_NO_CONTENT, summary="Desactivar hito (borrado lógico)")
def delete_hito(
    nombre_hito: str,
    nombre_parroquia: str,
    nombre_municipio: str,
    nombre_estado: str,
    service: HitoService = Depends(get_hito_service)
):
    """Marca un hito como inactivo (borrado lógico, activo = FALSE)."""
    deleted = service.delete(nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
    if not deleted:
        raise HTTPException(status_code=404, detail="Hito no encontrado")
    return None


@router.get("/cercanos", response_model=List[HitoCercanoResponse], summary="Hitos cercanos (Haversine)")
def hitos_cercanos(
    latitud: Decimal = Query(..., ge=-90, le=90, description="Latitud origen"),
    longitud: Decimal = Query(..., ge=-180, le=180, description="Longitud origen"),
    elevacion: Decimal = Query(..., description="Elevación origen"),
    radio: Decimal = Query(..., gt=0, description="Radio de búsqueda en metros"),
    service: HitoService = Depends(get_hito_service)
):
    """
    Busca hitos activos dentro de un radio usando la fórmula de Haversine.
    Resultados ordenados por distancia ascendente.
    """
    params = HitoCercanoParams(
        latitud=latitud,
        longitud=longitud,
        elevacion=elevacion,
        radio=radio
    )
    return service.cercanos(params)
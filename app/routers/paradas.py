# backend/app/routers/paradas.py
# Endpoints CRUD y de equipamiento para Paradas de Transporte

from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from psycopg2.extensions import connection
from decimal import Decimal

from app.schemas.parada import (
    ParadaCreate, ParadaUpdate, ParadaResponse
)
from app.services.parada_service import ParadaService
from app.db import get_db

router = APIRouter(prefix="/api/paradas", tags=["paradas"])


def get_parada_service(db: connection = Depends(get_db)) -> ParadaService:
    """Dependency injection del servicio de paradas."""
    return ParadaService(db)


@router.get("", response_model=dict, summary="Listar paradas con paginación, búsqueda y orden")
def list_paradas(
    search: Optional[str] = Query(None, description="Búsqueda por nombre o código oficial"),
    estado_operativo: Optional[str] = Query(None, description="Filtrar por estado operativo (estado_disponibilidad)"),
    modalidad: Optional[str] = Query(None, description="Filtrar por modalidad"),
    nivel_accesibilidad: Optional[str] = Query(None, description="Filtrar por nivel de accesibilidad"),
    page: int = Query(1, ge=1, description="Número de página"),
    page_size: int = Query(20, ge=1, le=100, description="Tamaño de página"),
    order_by: str = Query("nombre", description="Campo para ordenar"),
    order_dir: str = Query("asc", pattern="^(asc|desc)$", description="Dirección del orden"),
    service: ParadaService = Depends(get_parada_service)
):
    """
    Lista paradas activas con paginación, búsqueda y ordenamiento.
    Compatible con DataTables (server-side processing).
    """
    paradas, total = service.list(
        search=search,
        estado_disponibilidad=estado_operativo,
        modalidad=modalidad,
        nivel_accesibilidad=nivel_accesibilidad,
        page=page,
        page_size=page_size,
        order_by=order_by,
        order_dir=order_dir
    )

    # Formato compatible con DataTables
    return {
        "data": paradas,
        "recordsTotal": total,
        "recordsFiltered": total,
        "page": page,
        "page_size": page_size,
        "total_pages": (total + page_size - 1) // page_size
    }


@router.get("/{cod_terminal}", response_model=ParadaResponse, summary="Obtener ficha de una parada")
def get_parada(
    cod_terminal: str,
    service: ParadaService = Depends(get_parada_service)
):
    """Obtiene la ficha completa de una parada (datos, equipamiento, vía asociada)."""
    parada = service.get_by_id(cod_terminal)
    if not parada:
        raise HTTPException(status_code=404, detail="Parada no encontrada")
    return parada


@router.post("", response_model=ParadaResponse, status_code=status.HTTP_201_CREATED, summary="Crear nueva parada")
def create_parada(
    parada: ParadaCreate,
    service: ParadaService = Depends(get_parada_service)
):
    """Crea una nueva parada con su equipamiento y vía asociada opcional."""
    try:
        return service.create(parada)
    except Exception as e:
        error_msg = str(e)
        if "duplicate key" in error_msg.lower() or "unique" in error_msg.lower():
            raise HTTPException(status_code=400, detail=f"Ya existe una parada con el código oficial {parada.codigo_oficial}")
        if "cierre_total" in error_msg.lower() or "fk_parada_via_via" in error_msg.lower():
            raise HTTPException(status_code=422, detail="La vía asociada no existe o no puede tener estado cierre_total")
        raise HTTPException(status_code=400, detail=f"Error al crear parada: {error_msg}")


@router.put("/{cod_terminal}", response_model=ParadaResponse, summary="Actualizar parada")
def update_parada(
    cod_terminal: str,
    parada_update: ParadaUpdate,
    service: ParadaService = Depends(get_parada_service)
):
    """Actualiza una parada (campos parciales)."""
    try:
        updated = service.update(cod_terminal, parada_update)
        if not updated:
            raise HTTPException(status_code=404, detail="Parada no encontrada")
        return updated
    except HTTPException:
        raise
    except Exception as e:
        error_msg = str(e)
        if "duplicate key" in error_msg.lower() or "unique" in error_msg.lower():
            raise HTTPException(status_code=400, detail="Ya existe una parada con ese código oficial")
        if "cierre_total" in error_msg.lower() or "fk_parada_via_via" in error_msg.lower():
            raise HTTPException(status_code=422, detail="La vía asociada no existe o no puede tener estado cierre_total")
        raise HTTPException(status_code=400, detail=f"Error al actualizar parada: {error_msg}")


@router.delete("/{cod_terminal}", status_code=status.HTTP_204_NO_CONTENT, summary="Desactivar parada (borrado lógico)")
def delete_parada(
    cod_terminal: str,
    service: ParadaService = Depends(get_parada_service)
):
    """Marca una parada como inactiva (borrado lógico, activo = FALSE)."""
    deleted = service.delete(cod_terminal)
    if not deleted:
        raise HTTPException(status_code=404, detail="Parada no encontrada")
    return None
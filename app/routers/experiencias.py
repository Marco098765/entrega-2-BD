# backend/app/routers/experiencias.py
# Endpoints CRUD para Experiencias Promocionales

from decimal import Decimal
from typing import List, Optional
from datetime import date
from fastapi import APIRouter, Depends, HTTPException, Query, status
from psycopg2.extensions import connection

from app.schemas.experiencia import (
    ExperienciaPromocionalCreate,
    ExperienciaPromocionalUpdate,
    ExperienciaPromocionalResponse,
)
from app.services.experiencia_service import ExperienciaService
from app.db import get_db

router = APIRouter(prefix="/api/experiencias", tags=["experiencias"])


def get_experiencia_service(db: connection = Depends(get_db)) -> ExperienciaService:
    """Dependency injection del servicio de experiencias."""
    return ExperienciaService(db)


@router.get("", response_model=dict, summary="Listar experiencias con paginación, búsqueda y orden")
def listar_experiencias(
    search: Optional[str] = Query(None, description="Búsqueda por título o descripción"),
    estado: Optional[str] = Query(None, description="Filtrar por estado"),
    municipio: Optional[str] = Query(None, description="Filtrar por municipio"),
    page: int = Query(1, ge=1, description="Número de página"),
    page_size: int = Query(20, ge=1, le=100, description="Tamaño de página"),
    order_by: str = Query("titulo", description="Campo para ordenar"),
    order_dir: str = Query("asc", pattern="^(asc|desc)$", description="Dirección del orden"),
    service: ExperienciaService = Depends(get_experiencia_service)
):
    """
    Lista experiencias promocionales con paginación, búsqueda y ordenamiento.
    Compatible con DataTables (server-side processing).
    """
    experiencias, total = service.listar(
        search=search,
        estado=estado,
        municipio=municipio,
        page=page,
        page_size=page_size,
        order_by=order_by,
        order_dir=order_dir
    )
    
    # Formato compatible con DataTables
    return {
        "data": experiencias,
        "recordsTotal": total,
        "recordsFiltered": total,
        "page": page,
        "page_size": page_size
    }


@router.post("", response_model=ExperienciaPromocionalResponse, status_code=status.HTTP_201_CREATED)
def crear_experiencia(
    request: ExperienciaPromocionalCreate,
    service: ExperienciaService = Depends(get_experiencia_service)
):
    """Crear una nueva experiencia promocional."""
    try:
        return service.crear(request)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.get("/{titulo}/{fecha_activacion}", response_model=ExperienciaPromocionalResponse)
def obtener_experiencia(
    titulo: str,
    fecha_activacion: date,
    service: ExperienciaService = Depends(get_experiencia_service)
):
    """Obtener una experiencia por su clave primaria compuesta (titulo, fecha_activacion)."""
    experiencia = service.obtener_por_pk(titulo, fecha_activacion)
    if not experiencia:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Experiencia no encontrada"
        )
    return experiencia


@router.put("/{titulo}/{fecha_activacion}", response_model=ExperienciaPromocionalResponse)
def actualizar_experiencia(
    titulo: str,
    fecha_activacion: date,
    request: ExperienciaPromocionalUpdate,
    service: ExperienciaService = Depends(get_experiencia_service)
):
    """Actualizar una experiencia promocional existente."""
    try:
        experiencia = service.actualizar(titulo, fecha_activacion, request)
        if not experiencia:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Experiencia no encontrada"
            )
        return experiencia
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))


@router.delete("/{titulo}/{fecha_activacion}", status_code=status.HTTP_204_NO_CONTENT)
def eliminar_experiencia(
    titulo: str,
    fecha_activacion: date,
    service: ExperienciaService = Depends(get_experiencia_service)
):
    """Eliminar una experiencia promocional."""
    eliminado = service.eliminar(titulo, fecha_activacion)
    if not eliminado:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Experiencia no encontrada"
        )
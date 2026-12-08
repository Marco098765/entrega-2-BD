# backend/app/routers/credenciales.py
# Endpoints CRUD y operaciones especiales para Credenciales Digitales

from datetime import datetime
from decimal import Decimal
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from psycopg2.extensions import connection

from app.schemas.credencial import (
    CredencialDigitalCreate, CredencialDigitalUpdate, CredencialDigitalResponse,
    CredencialCanjeRequest, CredencialCanjeResponse, CredencialValidarResponse
)
from app.services.credencial_service import CredencialService
from app.db import get_db

router = APIRouter(prefix="/api/credenciales", tags=["credenciales"])


def get_credencial_service(db: connection = Depends(get_db)) -> CredencialService:
    """Dependency injection del servicio de credenciales."""
    return CredencialService(db)


@router.get("", response_model=dict, summary="Listar credenciales con paginación, búsqueda y orden")
def list_credenciales(
    search: Optional[str] = Query(None, description="Búsqueda por código de verificación"),
    estado: Optional[str] = Query(None, description="Filtrar por estado (emitido, canjeado, cancelado, vencido)"),
    tipo: Optional[str] = Query(None, description="Filtrar por tipo: hito, comercio, guia"),
    page: int = Query(1, ge=1, description="Número de página"),
    page_size: int = Query(20, ge=1, le=100, description="Tamaño de página"),
    order_by: str = Query("fecha_hora_programada", description="Campo para ordenar"),
    order_dir: str = Query("desc", pattern="^(asc|desc)$", description="Dirección del orden"),
    service: CredencialService = Depends(get_credencial_service)
):
    """
    Lista credenciales activas con paginación, búsqueda y ordenamiento.
    Compatible con DataTables (server-side processing).
    """
    # Validar estado
    if estado and estado not in {"emitido", "canjeado", "cancelado", "vencido"}:
        raise HTTPException(status_code=400, detail="Estado inválido")
    
    # Validar tipo
    if tipo and tipo not in {"hito", "comercio", "guia"}:
        raise HTTPException(status_code=400, detail="Tipo inválido")
    
    credenciales, total = service.list(
        search=search,
        estado=estado,
        tipo=tipo,
        page=page,
        page_size=page_size,
        order_by=order_by,
        order_dir=order_dir
    )
    
    # Formato compatible con DataTables
    return {
        "data": credenciales,
        "recordsTotal": total,
        "recordsFiltered": total,
        "page": page,
        "page_size": page_size,
        "total_pages": (total + page_size - 1) // page_size
    }


@router.get("/{credencial_id}", response_model=CredencialDigitalResponse, summary="Obtener credencial por ID")
def get_credencial(
    credencial_id: int,
    service: CredencialService = Depends(get_credencial_service)
):
    """Obtiene una credencial por su ID."""
    credencial = service.get_by_id(credencial_id)
    if not credencial:
        raise HTTPException(status_code=404, detail="Credencial no encontrada")
    if not credencial.activo:
        raise HTTPException(status_code=404, detail="Credencial no encontrada (inactiva)")
    return credencial


@router.get("/codigo/{codigo_verificacion}", response_model=CredencialDigitalResponse, summary="Obtener credencial por código de verificación")
def get_credencial_by_codigo(
    codigo_verificacion: str,
    service: CredencialService = Depends(get_credencial_service)
):
    """Obtiene una credencial por su código de verificación."""
    credencial = service.get_by_codigo(codigo_verificacion)
    if not credencial:
        raise HTTPException(status_code=404, detail="Credencial no encontrada")
    if not credencial.activo:
        raise HTTPException(status_code=404, detail="Credencial no encontrada (inactiva)")
    return credencial


@router.post("", response_model=CredencialDigitalResponse, status_code=status.HTTP_201_CREATED, summary="Crear nueva credencial digital")
def create_credencial(
    credencial: CredencialDigitalCreate,
    service: CredencialService = Depends(get_credencial_service)
):
    """Crea una nueva credencial digital."""
    try:
        return service.create(credencial)
    except Exception as e:
        error_msg = str(e)
        if "duplicate key" in error_msg.lower() or "unique" in error_msg.lower():
            raise HTTPException(status_code=400, detail="Ya existe una credencial con ese código de verificación")
        if "XOR" in error_msg or "exactamente uno" in error_msg:
            raise HTTPException(status_code=400, detail=error_msg)
        raise HTTPException(status_code=400, detail=f"Error al crear credencial: {error_msg}")


@router.put("/{credencial_id}", response_model=CredencialDigitalResponse, summary="Actualizar credencial")
def update_credencial(
    credencial_id: int,
    credencial_update: CredencialDigitalUpdate,
    service: CredencialService = Depends(get_credencial_service)
):
    """Actualiza una credencial (campos parciales)."""
    try:
        updated = service.update(credencial_id, credencial_update)
        if not updated:
            raise HTTPException(status_code=404, detail="Credencial no encontrada")
        return updated
    except HTTPException:
        raise
    except Exception as e:
        error_msg = str(e)
        if "duplicate key" in error_msg.lower() or "unique" in error_msg.lower():
            raise HTTPException(status_code=400, detail="Ya existe una credencial con ese código de verificación")
        if "XOR" in error_msg or "exactamente uno" in error_msg:
            raise HTTPException(status_code=400, detail=error_msg)
        raise HTTPException(status_code=400, detail=f"Error al actualizar credencial: {error_msg}")


@router.delete("/{credencial_id}", status_code=status.HTTP_204_NO_CONTENT, summary="Desactivar credencial (borrado lógico)")
def delete_credencial(
    credencial_id: int,
    service: CredencialService = Depends(get_credencial_service)
):
    """Marca una credencial como inactiva (borrado lógico, activo = FALSE)."""
    deleted = service.delete(credencial_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Credencial no encontrada")
    return None


@router.post("/canjear", response_model=CredencialCanjeResponse, summary="Canjear credencial")
def canjear_credencial(
    request: CredencialCanjeRequest,
    service: CredencialService = Depends(get_credencial_service)
):
    """
    Canjea una credencial digital.
    Valida que esté en estado 'emitido' y dentro del horario autorizado (trigger BD).
    Asigna automáticamente fecha_hora_canje = NOW().
    """
    try:
        return service.canjear(request.codigo_verificacion)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error interno: {str(e)}")


@router.get("/validar/{codigo_verificacion}", response_model=CredencialValidarResponse, summary="Validar credencial públicamente (QR)")
def validar_credencial_publica(
    codigo_verificacion: str,
    service: CredencialService = Depends(get_credencial_service)
):
    """
    Valida una credencial públicamente (endpoint para escaneo QR).
    No requiere autenticación.
    Retorna información de validez, estado, tipo y detalle.
    """
    try:
        return service.validar_publica(codigo_verificacion)
    except ValueError as e:
        raise HTTPException(status_code=404, detail=str(e))
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Error interno: {str(e)}")

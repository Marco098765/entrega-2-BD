# app/routers/recomendaciones.py
# Endpoints para recomendaciones de rutas.
# Módulo 010 - Valor Agregado (T-04)

from typing import List
from fastapi import APIRouter, Depends, HTTPException, Request
from psycopg2.extensions import connection

from app.schemas.gamificacion import RecomendacionRutaResponse
from app.services.recomendacion_service import RecomendacionService
from app.db import get_db

router = APIRouter(prefix="/api/recomendaciones", tags=["recomendaciones"])


def get_recomendacion_service(db: connection = Depends(get_db)) -> RecomendacionService:
    """Dependency injection del servicio de recomendaciones."""
    return RecomendacionService(db)


@router.get("", response_model=List[RecomendacionRutaResponse], summary="Obtener rutas recomendadas para el visitante autenticado")
def get_recomendaciones(
    request: Request,
    service: RecomendacionService = Depends(get_recomendacion_service)
):
    """
    Obtiene rutas recomendadas para el visitante logueado según:
    - Rutas fijas activas
    - No completadas por el visitante
    - Accesibilidad (ej. silla de ruedas -> sin escalinatas)
    - Sin hitos con incidencia crítica activa
    """
    # Obtener visitante de la sesión
    tipo_documento = request.session.get("visitante_tipo_documento")
    numero_documento = request.session.get("visitante_numero_documento")
    
    if not tipo_documento or not numero_documento:
        raise HTTPException(status_code=401, detail="No autenticado como visitante")
    
    recomendaciones = service.get_recomendaciones(tipo_documento, numero_documento)
    return recomendaciones

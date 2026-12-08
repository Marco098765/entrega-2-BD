# app/routers/gamificacion.py
# Endpoints para gamificación (perfil e insignias).
# Módulo 010 - Valor Agregado (T-04)

from fastapi import APIRouter, Depends, HTTPException, Request
from psycopg2.extensions import connection

from app.schemas.gamificacion import PerfilGamificacionResponse
from app.services.gamificacion_service import GamificacionService
from app.db import get_db

router = APIRouter(prefix="/api/gamificacion", tags=["gamificacion"])


def get_gamificacion_service(db: connection = Depends(get_db)) -> GamificacionService:
    """Dependency injection del servicio de gamificación."""
    return GamificacionService(db)


@router.get("/perfil", response_model=PerfilGamificacionResponse, summary="Obtener perfil de gamificación del visitante autenticado")
def get_perfil_gamificacion(
    request: Request,
    service: GamificacionService = Depends(get_gamificacion_service)
):
    """
    Obtiene el perfil de gamificación del visitante logueado:
    - Puntos totales (XP)
    - Nivel actual
    - Insignias obtenidas con fechas
    - Progreso hacia el siguiente nivel
    """
    # Obtener visitante_id de la sesión
    visitante_id = request.session.get("visitante_id")
    if not visitante_id:
        raise HTTPException(status_code=401, detail="No autenticado")
    
    perfil = service.get_perfil(visitante_id)
    if not perfil:
        raise HTTPException(status_code=404, detail="Perfil de gamificación no encontrado")
    
    return perfil

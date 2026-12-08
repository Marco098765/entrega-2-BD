from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import List, Optional

from app.db import get_db_connection
from app.schemas.evaluacion import EvaluacionCreate, EvaluacionUpdate
from app.services.evaluacion_service import (
    crear_evaluacion,
    listar_evaluaciones,
    obtener_evaluacion,
    actualizar_evaluacion,
    desactivar_evaluacion
)

router = APIRouter(prefix="/api/evaluaciones", tags=["Evaluaciones"])


@router.post("/", response_model=dict, status_code=status.HTTP_201_CREATED)
def crear_evaluacion_endpoint(
    evaluacion: EvaluacionCreate,
    # visitante_id se obtiene de la autenticación/sesión
    visitante_id: int = 1  # Placeholder - se obtendría del token/jwt
):
    """Crear una nueva evaluación."""
    try:
        result = crear_evaluacion(
            codigo_resena=evaluacion.codigo_resena,
            calificacion=evaluacion.calibacion,
            indice_seguridad=evaluacion.indice_seguridad,
            opinion_textual=evaluacion.opinion_textual,
            hito_id=evaluacion.hito_id,
            ruta_id=evaluacion.ruta_id,
            visitante_id=visitante_id
        )
        return result
    except Exception as e:
        raise HTTPException(
            status_code=status.HTTP_422_UNPROCESSABLE_ENTITY,
            detail=str(e)
        )


@router.get("/", response_model=tuple)
def listar_evaluaciones_endpoint(
    pagina: int = 1,
    tamanio: int = 10,
    buscar: Optional[str] = None,
    calificación_minima: Optional[int] = None
):
    """Listar evaluaciones con paginado."""
    total, evaluaciones = listar_evaluaciones(
        pagina=pagina,
        tamanio=tamanio,
        buscar=buscar,
        calificación_minima=calificación_minima
    )
    return {"total": total, "evaluaciones": evaluaciones}


@router.get("/{evaluacion_id}", response_model=dict)
def obtener_evaluacion_endpoint(evaluacion_id: int):
    """Obtener una evaluación por ID."""
    result = obtener_evaluacion(evaluacion_id)
    if result is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Evaluación no encontrada"
        )
    return result


@router.put("/{evaluacion_id}", response_model=dict)
def actualizar_evaluacion_endpoint(
    evaluacion_id: int,
    evaluacion: EvaluacionUpdate
):
    """Actualizar una evaluación."""
    result = actualizar_evaluacion(
        evaluacion_id=evaluacion_id,
        calificacion=evaluacion.calificacion,
        indice_seguridad=evaluacion.indice_seguridad,
        opinion_textual=evaluacion.opinion_textual,
        verificado=evaluacion.verificado,
        activo=evaluacion.activo
    )
    if result is None:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Evaluación no encontrada"
        )
    return result


@router.delete("/{evaluacion_id}", response_model=dict)
def desactivar_evaluacion_endpoint(evaluacion_id: int):
    """Desactivar (borrado lógico) una evaluación."""
    result = desactivar_evaluacion(evaluacion_id)
    if not result:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Evaluación no encontrada"
        )
    return {"mensaje": "Evaluación desactivada correctamente"}
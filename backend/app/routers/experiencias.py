from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session

from backend.app.database import get_db
from backend.app.schemas.experiencia import (
    ExperienciaPromocionalCreate,
    ExperienciaPromocionalUpdate,
    ExperienciaPromocionalResponse,
)
from backend.app.services.experiencia_service import (
    crear_experiencia,
    obtener_experiencias,
    obtener_experiencia_por_id,
    actualizar_experiencia,
    eliminar_experiencia,
)

router = APIRouter(prefix="/experiencias", tags=["experiencias"])


@router.post("/", response_model=ExperienciaPromocionalResponse, status_code=status.HTTP_201_CREATED)
def crear(request: ExperienciaPromocionalCreate, db: Session = Depends(get_db)):
    """Crear una nueva experiencia promocional."""
    return crear_experiencia(db, request)


@router.get("/", response_model=List[ExperienciaPromocionalResponse])
def listar(skip: int = 0, limit: int = 100, db: Session = Depends(get_db)):
    """Listar todas las experiencias promocionales."""
    return obtener_experiencias(db, skip, limit)


@router.get("/{experiencia_id}", response_model=ExperienciaPromocionalResponse)
def obtener(experiencia_id: int, db: Session = Depends(get_db)):
    """Obtener una experiencia por ID."""
    experiencia = obtener_experiencia_por_id(db, experiencia_id)
    if not experiencia:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Experiencia no encontrada"
        )
    return experiencia


@router.put("/{experiencia_id}", response_model=ExperienciaPromocionalResponse)
def actualizar(experiencia_id: int, request: ExperienciaPromocionalUpdate, db: Session = Depends(get_db)):
    """Actualizar una experiencia promocional existente."""
    experiencia = actualizar_experiencia(db, experiencia_id, request)
    if not experiencia:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Experiencia no encontrada"
        )
    return experiencia


@router.delete("/{experiencia_id}", status_code=status.HTTP_204_NO_CONTENT)
def eliminar(experiencia_id: int, db: Session = Depends(get_db)):
    """Eliminar una experiencia promocional."""
    eliminado = eliminar_experiencia(db, experiencia_id)
    if not eliminado:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Experiencia no encontrada"
        )


@router.get("/titulo/{titulo}", response_model=ExperienciaPromocionalResponse)
def por_titulo(titulo: str, db: Session = Depends(get_db)):
    """Obtener experiencia por título."""
    from backend.app.models.experiencia import ExperienciaPromocional
    experiencia = db.query(ExperienciaPromocional).filter(ExperienciaPromocional.titulo == titulo).first()
    if not experiencia:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Experiencia no encontrada"
        )
    return ExperienciaPromocionalResponse(
        id=experiencia.id,
        titulo=experiencia.titulo,
        fecha_activacion=experiencia.fecha_activacion,
        fecha_vencimiento=experiencia.fecha_vencimiento,
        descripcion=experiencia.descripcion,
        precio_total=experiencia.precio_total,
        cupo_maximo=experiencia.cupo_maximo,
        porcentaje_descuento=experiencia.porcentaje_descuento,
        codigo_promocional=experiencia.codigo_promocional,
        rif_comercio=experiencia.rif_comercio,
        nro_rtn_guia=experiencia.nro_rtn_guia,
        codigo_licencia_guia=experiencia.codigo_licencia_guia,
        nombre_ruta=experiencia.nombre_ruta,
        nombre_municipio=experiencia.nombre_municipio,
        nombre_estado=experiencia.nombre_estado,
        activo=experiencia.activo
    )
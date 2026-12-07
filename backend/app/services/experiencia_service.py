from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import date
from fastapi import HTTPException, status

from backend.app.models.experiencia import ExperienciaPromocional
from backend.app.schemas.experiencia import ExperienciaPromocionalCreate, ExperienciaPromocionalUpdate, ExperienciaPromocionalResponse


def crear_experiencia(db: Session, data: ExperienciaPromocionalCreate) -> ExperienciaPromocionalResponse:
    """Crear una nueva experiencia promocional."""
    # Verificar que el codigo_promocional no sea duplicado (cuando no es NULL)
    if data.codigo_promocional:
        existente = db.query(ExperienciaPromocional).filter(
            ExperienciaPromocional.codigo_promocional == data.codigo_promocional
        ).first()
        if existente:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="El código promocional ya existe"
            )
    
    # Verificar FKs existencias
    from backend.app.services.ruta_service import obtener_ruta_por_nombre
    ruta = obtener_ruta_por_nombre(db, data.nombre_ruta, data.nombre_municipio, data.nombre_estado)
    if not ruta:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La ruta especificada no existe"
        )
    
    from backend.app.services.comercio_service import obtener_comercio_por_rif
    comercio = obtener_comercio_por_rif(db, data.rif_comercio)
    if not comercio:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="El comercio especificado no existe"
        )
    
    from backend.app.services.guia_service import obtener_guia_por_rtn
    guia = obtener_guia_por_rtn(db, data.nro_rtn_guia)
    if not guia:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="La guía especificada no existe"
        )
    
    db_experiencia = ExperienciaPromocional(
        titulo=data.titulo,
        fecha_activacion=data.fecha_activacion,
        fecha_vencimiento=data.fecha_vencimiento,
        descripcion=data.descripcion,
        precio_total=data.precio_total,
        cupo_maximo=data.cupo_maximo,
        porcentaje_descuento=data.porcentaje_descuento,
        codigo_promocional=data.codigo_promocional,
        rif_comercio=data.rif_comercio,
        nro_rtn_guia=data.nro_rtn_guia,
        codigo_licencia_guia=data.codigo_licencia_guia,
        nombre_ruta=data.nombre_ruta,
        nombre_municipio=data.nombre_municipio,
        nombre_estado=data.nombre_estado,
        activo=data.activo
    )
    
    db.add(db_experiencia)
    db.commit()
    db.refresh(db_experiencia)
    
    return ExperienciaPromocionalResponse(
        id=db_experiencia.id,
        titulo=db_experiencia.titulo,
        fecha_activacion=db_experiencia.fecha_activacion,
        fecha_vencimiento=db_experiencia.fecha_vencimiento,
        descripcion=db_experiencia.descripcion,
        precio_total=db_experiencia.precio_total,
        cupo_maximo=db_experiencia.cupo_maximo,
        porcentaje_descuento=db_experiencia.porcentaje_descuento,
        codigo_promocional=db_experiencia.codigo_promocional,
        rif_comercio=db_experiencia.rif_comercio,
        nro_rtn_guia=db_experiencia.nro_rtn_guia,
        codigo_licencia_guia=db_experiencia.codigo_licencia_guia,
        nombre_ruta=db_experiencia.nombre_ruta,
        nombre_municipio=db_experiencia.nombre_municipio,
        nombre_estado=db_experiencia.nombre_estado,
        activo=db_experiencia.activo
    )


def obtener_experiencias(db: Session, skip: int = 0, limit: int = 100) -> List[ExperienciaPromocionalResponse]:
    """Obtener lista de experiencias promocionales."""
    resultados = db.query(ExperienciaPromocional).offset(skip).limit(limit).all()
    return [
        ExperienciaPromocionalResponse(
            id=r.id,
            titulo=r.titulo,
            fecha_activacion=r.fecha_activacion,
            fecha_vencimiento=r.fecha_vencimiento,
            descripcion=r.descripcion,
            precio_total=r.precio_total,
            cupo_maximo=r.cupo_maximo,
            porcentaje_descuento=r.porcentaje_descuento,
            codigo_promocional=r.codigo_promocional,
            rif_comercio=r.rif_comercio,
            nro_rtn_guia=r.nro_rtn_guia,
            codigo_licencia_guia=r.codigo_licencia_guia,
            nombre_ruta=r.nombre_ruta,
            nombre_municipio=r.nombre_municipio,
            nombre_estado=r.nombre_estado,
            activo=r.activo
        )
        for r in resultados
    ]


def obtener_experiencia_por_id(db: Session, experiencia_id: int) -> Optional[ExperienciaPromocionalResponse]:
    """Obtener una experiencia por su ID."""
    experiencia = db.query(ExperienciaPromocional).filter(ExperienciaPromocional.id == experiencia_id).first()
    if experiencia:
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
    return None


def actualizar_experiencia(db: Session, experiencia_id: int, data: ExperienciaPromocionalUpdate) -> Optional[ExperienciaPromocionalResponse]:
    """Actualizar una experiencia promocional existente."""
    experiencia = db.query(ExperienciaPromocional).filter(ExperienciaPromocional.id == experiencia_id).first()
    if not experiencia:
        return None
    
    # Validar XOR comercio/guia si se están actualizando
    if data.rif_comercio is not None or data.nro_rtn_guia is not None:
        # Verificar que ambos no sean NULL a la vez (XOR)
        if data.rif_comercio is not None and data.nro_rtn_guia is not None:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Solo puede especificar comercio O guía, no ambos"
            )
    
    # Actualizar campos
    if data.titulo is not None:
        experiencia.titulo = data.titulo
    if data.fecha_activacion is not None:
        experiencia.fecha_activacion = data.fecha_activacion
    if data.fecha_vencimiento is not None:
        # Validar que fecha_vencimiento > fecha_activacion
        if data.fecha_vencimiento <= data.fecha_activacion:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="La fecha de vencimiento debe ser mayor a la fecha de activación"
            )
        experiencia.fecha_vencimiento = data.fecha_vencimiento
    if data.descripcion is not None:
        experiencia.descripcion = data.descripcion
    if data.precio_total is not None:
        experiencia.precio_total = data.precio_total
    if data.cupo_maximo is not None:
        if data.cupo_maximo < 1:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="El cupo máximo debe ser al menos 1"
            )
        experiencia.cupo_maximo = data.cupo_maximo
    if data.porcentaje_descuento is not None:
        if data.porcentaje_descuento < 0 or data.porcentaje_descuento > 100:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="El porcentaje de descuento debe estar entre 0 y 100"
            )
        experiencia.porcentaje_descuento = data.porcentaje_descuento
    if data.codigo_promocional is not None:
        experiencia.codigo_promocional = data.codigo_promocional
    if data.rif_comercio is not None:
        experiencia.rif_comercio = data.rif_comercio
    if data.nro_rtn_guia is not None:
        experiencia.nro_rtn_guia = data.nro_rtn_guia
    if data.codigo_licencia_guia is not None:
        experiencia.codigo_licencia_guia = data.codigo_licencia_guia
    if data.nombre_ruta is not None:
        experiencia.nombre_ruta = data.nombre_ruta
    if data.nombre_municipio is not None:
        experiencia.nombre_municipio = data.nombre_municipio
    if data.nombre_estado is not None:
        experiencia.nombre_estado = data.nombre_estado
    if data.activo is not None:
        experiencia.activo = data.activo
    
    db.commit()
    db.refresh(experiencia)
    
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


def eliminar_experiencia(db: Session, experiencia_id: int) -> bool:
    """Eliminar una experiencia promocional."""
    experiencia = db.query(ExperienciaPromocional).filter(ExperienciaPromocional.id == experiencia_id).first()
    if not experiencia:
        return False
    
    db.delete(experiencia)
    db.commit()
    return True
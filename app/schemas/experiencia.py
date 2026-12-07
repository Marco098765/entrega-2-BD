# backend/app/schemas/experiencia.py
# Esquemas Pydantic para el modelo Experiencia Promocional

from datetime import date
from decimal import Decimal
from typing import Optional
from pydantic import BaseModel, Field, field_validator, model_validator


class ExperienciaPromocionalBase(BaseModel):
    """Campos base comunes para creación y actualización."""
    titulo: str = Field(..., min_length=1, max_length=150, description="Título de la experiencia")
    fecha_activacion: date = Field(..., description="Fecha de activación")
    fecha_vencimiento: date = Field(..., description="Fecha de vencimiento")
    descripcion: Optional[str] = Field(None, description="Descripción de la experiencia")
    precio_total: Decimal = Field(..., ge=0, description="Precio total de la experiencia")
    cupo_maximo: int = Field(..., ge=1, description="Cupo máximo de participantes")
    porcentaje_descuento: Decimal = Field(..., ge=0, le=100, description="Porcentaje de descuento")
    codigo_promocional: Optional[str] = Field(None, max_length=30, description="Código promocional (único cuando no es NULL)")
    # XOR: o comercio O guía, no ambos
    rif_comercio: Optional[str] = Field(None, max_length=12, description="RIF del comercio")
    nro_rtn_guia: Optional[str] = Field(None, max_length=20, description="RTN de la guía")
    codigo_licencia_guia: Optional[str] = Field(None, max_length=30, description="Código de licencia de la guía")
    nombre_ruta: str = Field(..., min_length=1, max_length=150, description="Nombre de la ruta")
    nombre_municipio: str = Field(..., min_length=1, max_length=80, description="Municipio")
    nombre_estado: str = Field(..., min_length=1, max_length=60, description="Estado")

    @field_validator("fecha_vencimiento")
    @classmethod
    def validar_fecha_vencimiento(cls, v: date, info) -> date:
        if "fecha_activacion" in info.data and v <= info.data["fecha_activacion"]:
            raise ValueError("La fecha de vencimiento debe ser mayor a la fecha de activación")
        return v

    @field_validator("porcentaje_descuento")
    @classmethod
    def validar_porcentaje_descuento(cls, v: Decimal) -> Decimal:
        if v < 0 or v > 100:
            raise ValueError("El porcentaje de descuento debe estar entre 0 y 100")
        return v

    @model_validator(mode="after")
    def validar_xor_comercio_guia(self) -> "ExperienciaPromocionalBase":
        """Validar XOR: debe especificar exactamente uno de comercio o guía."""
        tiene_comercio = self.rif_comercio is not None
        tiene_guia = self.nro_rtn_guia is not None or self.codigo_licencia_guia is not None
        
        if tiene_comercio and tiene_guia:
            raise ValueError("Debe especificar comercio O guía, no ambos")
        if not tiene_comercio and not tiene_guia:
            raise ValueError("Debe especificar comercio O guía (al menos uno)")
        
        # Si tiene guía, ambos campos de guía son requeridos
        if tiene_guia and (self.nro_rtn_guia is None or self.codigo_licencia_guia is None):
            raise ValueError("Si especifica guía, debe proporcionar nro_rtn_guia Y codigo_licencia_guia")
        
        return self


class ExperienciaPromocionalCreate(ExperienciaPromocionalBase):
    """Esquema para crear una nueva experiencia promocional."""
    pass


class ExperienciaPromocionalUpdate(BaseModel):
    """Esquema para actualizar una experiencia promocional existente (todos los campos opcionales)."""
    titulo: Optional[str] = Field(None, min_length=1, max_length=150)
    fecha_activacion: Optional[date] = None
    fecha_vencimiento: Optional[date] = None
    descripcion: Optional[str] = None
    precio_total: Optional[Decimal] = Field(None, ge=0)
    cupo_maximo: Optional[int] = Field(None, ge=1)
    porcentaje_descuento: Optional[Decimal] = Field(None, ge=0, le=100)
    codigo_promocional: Optional[str] = Field(None, max_length=30)
    rif_comercio: Optional[str] = Field(None, max_length=12)
    nro_rtn_guia: Optional[str] = Field(None, max_length=20)
    codigo_licencia_guia: Optional[str] = Field(None, max_length=30)
    nombre_ruta: Optional[str] = Field(None, min_length=1, max_length=150)
    nombre_municipio: Optional[str] = Field(None, min_length=1, max_length=80)
    nombre_estado: Optional[str] = Field(None, min_length=1, max_length=60)

    @field_validator("fecha_vencimiento")
    @classmethod
    def validar_fecha_vencimiento(cls, v: Optional[date], info) -> Optional[date]:
        if v is not None and "fecha_activacion" in info.data and info.data["fecha_activacion"] is not None:
            if v <= info.data["fecha_activacion"]:
                raise ValueError("La fecha de vencimiento debe ser mayor a la fecha de activación")
        return v

    @field_validator("porcentaje_descuento")
    @classmethod
    def validar_porcentaje_descuento(cls, v: Optional[Decimal]) -> Optional[Decimal]:
        if v is not None and (v < 0 or v > 100):
            raise ValueError("El porcentaje de descuento debe estar entre 0 y 100")
        return v

    @model_validator(mode="after")
    def validar_xor_comercio_guia(self) -> "ExperienciaPromocionalUpdate":
        """Validar XOR si se están actualizando campos de comercio/guía."""
        tiene_comercio = self.rif_comercio is not None
        tiene_guia = self.nro_rtn_guia is not None or self.codigo_licencia_guia is not None
        
        if tiene_comercio and tiene_guia:
            raise ValueError("Debe especificar comercio O guía, no ambos")
        if tiene_guia and (self.nro_rtn_guia is None or self.codigo_licencia_guia is None):
            raise ValueError("Si especifica guía, debe proporcionar nro_rtn_guia Y codigo_licencia_guia")
        
        return self


class ExperienciaPromocionalResponse(BaseModel):
    """Esquema de respuesta para la experiencia promocional."""
    titulo: str
    fecha_activacion: date
    fecha_vencimiento: date
    descripcion: Optional[str]
    precio_total: Decimal
    cupo_maximo: int
    porcentaje_descuento: Decimal
    codigo_promocional: Optional[str]
    rif_comercio: Optional[str]
    nro_rtn_guia: Optional[str]
    codigo_licencia_guia: Optional[str]
    nombre_ruta: str
    nombre_municipio: str
    nombre_estado: str

    class Config:
        from_attributes = True


# Resolver referencias circulares
ExperienciaPromocionalCreate.model_rebuild()
ExperienciaPromocionalUpdate.model_rebuild()
ExperienciaPromocionalResponse.model_rebuild()
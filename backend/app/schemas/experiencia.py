from pydantic import BaseModel, validator, Field
from typing import Optional
from datetime import date


class ExperienciaPromocionalCreate(BaseModel):
    """Schema para crear una nueva experiencia promocional."""
    titulo: str = Field(..., min_length=1, max_length=150, description="Título de la experiencia")
    fecha_activacion: date = Field(..., description="Fecha de activación")
    fecha_vencimiento: date = Field(..., description="Fecha de vencimiento")
    descripcion: Optional[str] = Field(None, description="Descripción de la experiencia")
    precio_total: float = Field(..., ge=0, description="Precio total de la experiencia")
    cupo_maximo: int = Field(..., ge=1, description="Cupo máximo de participantes")
    porcentaje_descuento: float = Field(..., ge=0, le=100, description="Porcentaje de descuento")
    codigo_promocional: Optional[str] = Field(None, max_length=30, description="Código promocional (único cuando no es NULL)")
    rif_comercio: str = Field(..., max_length=12, description="RIF del comercio")
    nro_rtn_guia: str = Field(..., max_length=20, description="RTN de la guía")
    codigo_licencia_guia: str = Field(..., max_length=30, description="Código de licencia de la guía")
    nombre_ruta: str = Field(..., max_length=150, description="Nombre de la ruta")
    nombre_municipio: str = Field(..., max_length=80, description="Municipio")
    nombre_estado: str = Field(..., max_length=60, description="Estado")
    activo: bool = Field(True, description="Indica si la experiencia está activa")

    @validator('fecha_vencimiento')
    def fecha_vencimiento_mayor_a_activacion(cls, v, values):
        """Validar que fecha_vencimiento > fecha_activacion."""
        if 'fecha_activacion' in values and v <= values['fecha_activacion']:
            raise ValueError('La fecha de vencimiento debe ser mayor a la fecha de activación')
        return v

    @validator('porcentaje_descuento')
    def porcentaje_descuento_rango(cls, v):
        """Validar que porcentaje_descuento está entre 0 y 100."""
        if v < 0 or v > 100:
            raise ValueError('El porcentaje de descuento debe estar entre 0 y 100')
        return v


class ExperienciaPromocionalUpdate(BaseModel):
    """Schema para actualizar una experiencia promocional existente."""
    titulo: Optional[str] = Field(None, min_length=1, max_length=150, description="Título de la experiencia")
    fecha_activacion: Optional[date] = Field(None, description="Fecha de activación")
    fecha_vencimiento: Optional[date] = Field(None, description="Fecha de vencimiento")
    descripcion: Optional[str] = Field(None, description="Descripción de la experiencia")
    precio_total: Optional[float] = Field(None, ge=0, description="Precio total de la experiencia")
    cupo_maximo: Optional[int] = Field(None, ge=1, description="Cupo máximo de participantes")
    porcentaje_descuento: Optional[float] = Field(None, ge=0, le=100, description="Porcentaje de descuento")
    codigo_promocional: Optional[str] = Field(None, max_length=30, description="Código promocional")
    rif_comercio: Optional[str] = Field(None, max_length=12, description="RIF del comercio")
    nro_rtn_guia: Optional[str] = Field(None, max_length=20, description="RTN de la guía")
    codigo_licencia_guia: Optional[str] = Field(None, max_length=30, description="Código de licencia de la guía")
    nombre_ruta: Optional[str] = Field(None, max_length=150, description="Nombre de la ruta")
    nombre_municipio: Optional[str] = Field(None, max_length=80, description="Municipio")
    nombre_estado: Optional[str] = Field(None, max_length=60, description="Estado")
    activo: Optional[bool] = Field(None, description="Indica si la experiencia está activa")


class ExperienciaPromocionalResponse(BaseModel):
    """Schema de respuesta para la experiencia promocional."""
    id: int
    titulo: str
    fecha_activacion: date
    fecha_vencimiento: date
    descripcion: Optional[str]
    precio_total: float
    cupo_maximo: int
    porcentaje_descuento: float
    codigo_promocional: Optional[str]
    rif_comercio: str
    nro_rtn_guia: str
    codigo_licencia_guia: str
    nombre_ruta: str
    nombre_municipio: str
    nombre_estado: str
    activo: bool

    class Config:
        from_attributes = True
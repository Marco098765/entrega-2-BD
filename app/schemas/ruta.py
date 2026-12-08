# backend/app/schemas/ruta.py
# Esquemas Pydantic para el modelo Ruta Turística (Módulo 003)

from datetime import time
from decimal import Decimal
from typing import Optional, List, Union
from pydantic import BaseModel, Field, field_validator


# ============================================================================
# Enumeraciones / constantes de validación
# ============================================================================

TIPO_RUTA = {"fija", "dinamica"}
NIVEL_DIFICULTAD = {"baja", "media", "alta"}


# ============================================================================
# Esquema de Paso (ruta_paso)
# ============================================================================

class PasoBase(BaseModel):
    """Campos base de un paso de ruta."""
    nro_orden: int = Field(..., ge=1, description="Número de orden del paso en la secuencia")
    hito_id: Optional[int] = Field(None, description="ID del hito (si el paso es un hito)")
    parada_id: Optional[int] = Field(None, description="ID de la parada de transporte (si el paso es una parada)")


class PasoCreate(PasoBase):
    """Esquema para crear un paso de ruta."""

    @field_validator("hito_id", "parada_id")
    @classmethod
    def validar_xor_hito_parada(cls, v, info):
        """Debe especificarse exactamente uno de hito_id o parada_id."""
        hito = info.data.get("hito_id")
        parada = info.data.get("parada_id")
        if (hito is None) == (parada is None):
            raise ValueError("Un paso debe ser hito XOR parada (especifique exactamente uno)")
        return v


class PasoResponse(PasoBase):
    """Esquema de respuesta de un paso de ruta."""
    ruta_id: int

    class Config:
        from_attributes = True


# ============================================================================
# Esquema de Ruta
# ============================================================================

class RutaBase(BaseModel):
    """Campos base comunes para creación y actualización de ruta."""
    nombre: str = Field(..., min_length=1, max_length=150, description="Nombre de la ruta")
    # municipio_origen_id puede ser int (esquema tests) o str=nombre_municipio (esquema real)
    municipio_origen_id: Union[int, str] = Field(..., description="ID o nombre del municipio de origen")
    # Campo opcional para nombre_estado (requerido en esquema real si se usa nombre_municipio)
    estado_origen: Optional[str] = Field(None, description="Nombre del estado (requerido si municipio_origen_id es nombre)")
    tipo: str = Field(..., description="Tipo de ruta: 'fija' o 'dinamica'")
    duracion_estimada: int = Field(..., gt=0, description="Duración estimada en minutos")
    mejor_horario: Optional[time] = Field(None, description="Mejor horario de inicio")
    nivel_dificultad: str = Field(..., description="Nivel de dificultad: 'baja', 'media' o 'alta'")

    @field_validator("tipo")
    @classmethod
    def validar_tipo(cls, v: str) -> str:
        if v not in TIPO_RUTA:
            raise ValueError(f"tipo debe ser uno de: {', '.join(sorted(TIPO_RUTA))}")
        return v

    @field_validator("nivel_dificultad")
    @classmethod
    def validar_nivel_dificultad(cls, v: str) -> str:
        if v not in NIVEL_DIFICULTAD:
            raise ValueError(f"nivel_dificultad debe ser uno de: {', '.join(sorted(NIVEL_DIFICULTAD))}")
        return v


class RutaCreate(RutaBase):
    """Esquema para crear una nueva ruta con sus pasos."""
    pasos: List[PasoCreate] = Field(..., min_length=2, description="Secuencia de pasos de la ruta (mínimo 2)")


class RutaUpdate(BaseModel):
    """Esquema para actualizar una ruta (campos parciales)."""
    nombre: Optional[str] = Field(None, min_length=1, max_length=150)
    municipio_origen_id: Optional[Union[int, str]] = Field(None, description="ID o nombre del municipio de origen")
    estado_origen: Optional[str] = Field(None, description="Nombre del estado")
    tipo: Optional[str] = None
    duracion_estimada: Optional[int] = Field(None, gt=0)
    mejor_horario: Optional[time] = None
    nivel_dificultad: Optional[str] = None
    pasos: Optional[List[PasoCreate]] = None

    @field_validator("tipo")
    @classmethod
    def validar_tipo(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in TIPO_RUTA:
            raise ValueError(f"tipo debe ser uno de: {', '.join(sorted(TIPO_RUTA))}")
        return v

    @field_validator("nivel_dificultad")
    @classmethod
    def validar_nivel_dificultad(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in NIVEL_DIFICULTAD:
            raise ValueError(f"nivel_dificultad debe ser uno de: {', '.join(sorted(NIVEL_DIFICULTAD))}")
        return v


class RutaResponse(RutaBase):
    """Esquema de respuesta de una ruta (incluye pasos)."""
    id: int
    activo: bool = True
    pasos: List[PasoResponse] = Field(default_factory=list, description="Pasos de la ruta ordenados")

    class Config:
        from_attributes = True


class RutaListResponse(BaseModel):
    """Esquema de respuesta para listado paginado de rutas (formato DataTables)."""
    data: List[RutaResponse]
    recordsTotal: int
    recordsFiltered: int
    page: int
    page_size: int
    total_pages: int


# Resolver referencias circulares
PasoCreate.model_rebuild()
PasoResponse.model_rebuild()
RutaCreate.model_rebuild()
RutaUpdate.model_rebuild()
RutaResponse.model_rebuild()

# backend/app/schemas/hito.py
# Esquemas Pydantic para el modelo Hito (Punto de Interés)

from datetime import time
from decimal import Decimal
from typing import Optional, List
from pydantic import BaseModel, Field, field_validator


# --- Constantes de validación ---
ESTADOS_OPERATIVOS = {"disponible", "en_restauracion", "clausurado_temporalmente", "cerrado_permanentemente"}
ESTADOS_CONSERVACION = {"excelente", "bueno", "regular", "deficiente", "critico"}
DIAS_SEMANA = {"lunes", "martes", "miercoles", "jueves", "viernes", "sabado", "domingo"}


class HitoBase(BaseModel):
    """Campos base comunes para creación y actualización."""
    nombre_hito: str = Field(..., min_length=1, max_length=150, description="Nombre del hito")
    nombre_parroquia: str = Field(..., min_length=1, max_length=80, description="Parroquia")
    nombre_municipio: str = Field(..., min_length=1, max_length=80, description="Municipio")
    nombre_estado: str = Field(..., min_length=1, max_length=60, description="Estado")
    descripcion: Optional[str] = Field(None, description="Descripción del hito")
    estado_operativo: str = Field(..., description="Estado operativo del hito")
    libre_acceso: bool = Field(..., description="Si el hito es de libre acceso (sin horarios)")
    estado_conservacion: str = Field(..., description="Estado de conservación")
    latitud: Decimal = Field(..., ge=-90, le=90, description="Latitud en grados decimales")
    longitud: Decimal = Field(..., ge=-180, le=180, description="Longitud en grados decimales")
    elevacion: Decimal = Field(..., description="Elevación en metros")

    @field_validator("estado_operativo")
    @classmethod
    def validar_estado_operativo(cls, v: str) -> str:
        if v not in ESTADOS_OPERATIVOS:
            raise ValueError(f"estado_operativo debe ser uno de: {', '.join(sorted(ESTADOS_OPERATIVOS))}")
        return v

    @field_validator("estado_conservacion")
    @classmethod
    def validar_estado_conservacion(cls, v: str) -> str:
        if v not in ESTADOS_CONSERVACION:
            raise ValueError(f"estado_conservacion debe ser uno de: {', '.join(sorted(ESTADOS_CONSERVACION))}")
        return v


class HitoCreate(HitoBase):
    """Esquema para crear un nuevo hito."""
    # Categorías (al menos una requerida por RN-05)
    categorias: List[str] = Field(..., min_length=1, description="Lista de nombres de categorías")

    # Horarios (requeridos si libre_acceso = False por RN-07)
    horarios: Optional[List["HorarioVisitaCreate"]] = Field(None, description="Horarios de visita")


class HitoUpdate(BaseModel):
    """Esquema para actualizar un hito (todos los campos opcionales)."""
    descripcion: Optional[str] = None
    estado_operativo: Optional[str] = None
    libre_acceso: Optional[bool] = None
    estado_conservacion: Optional[str] = None
    latitud: Optional[Decimal] = Field(None, ge=-90, le=90)
    longitud: Optional[Decimal] = Field(None, ge=-180, le=180)
    elevacion: Optional[Decimal] = None
    categorias: Optional[List[str]] = None
    horarios: Optional[List["HorarioVisitaCreate"]] = None

    @field_validator("estado_operativo")
    @classmethod
    def validar_estado_operativo(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in ESTADOS_OPERATIVOS:
            raise ValueError(f"estado_operativo debe ser uno de: {', '.join(sorted(ESTADOS_OPERATIVOS))}")
        return v

    @field_validator("estado_conservacion")
    @classmethod
    def validar_estado_conservacion(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in ESTADOS_CONSERVACION:
            raise ValueError(f"estado_conservacion debe ser uno de: {', '.join(sorted(ESTADOS_CONSERVACION))}")
        return v


class HitoResponse(HitoBase):
    """Esquema de respuesta para un hito (incluye campos de BD)."""
    activo: bool = Field(..., description="Indica si el hito está activo (borrado lógico)")
    categorias: List[str] = Field(default_factory=list, description="Nombres de categorías asociadas")
    horarios: List["HorarioVisitaResponse"] = Field(default_factory=list, description="Horarios de visita")
    anclajes_ra: List["AnclajeRAResponse"] = Field(default_factory=list, description="Puntos de anclaje AR")

    class Config:
        from_attributes = True


class HorarioVisitaBase(BaseModel):
    """Campos base para horario de visita."""
    dia_semana: str = Field(..., description="Día de la semana")
    hora_apertura: time = Field(..., description="Hora de apertura")
    hora_cierre: time = Field(..., description="Hora de cierre")

    @field_validator("dia_semana")
    @classmethod
    def validar_dia_semana(cls, v: str) -> str:
        if v not in DIAS_SEMANA:
            raise ValueError(f"dia_semana debe ser uno de: {', '.join(sorted(DIAS_SEMANA))}")
        return v

    @field_validator("hora_cierre")
    @classmethod
    def validar_horas(cls, v: time, info) -> time:
        if "hora_apertura" in info.data and v <= info.data["hora_apertura"]:
            raise ValueError("hora_cierre debe ser mayor que hora_apertura")
        return v


class HorarioVisitaCreate(HorarioVisitaBase):
    """Esquema para crear un horario de visita."""
    pass


class HorarioVisitaResponse(HorarioVisitaBase):
    """Esquema de respuesta para horario de visita."""
    class Config:
        from_attributes = True


class AnclajeRACreate(BaseModel):
    """Esquema para crear un punto de anclaje AR."""
    nro_anclaje: int = Field(..., ge=1, description="Número de anclaje")
    latitud: Decimal = Field(..., ge=-90, le=90)
    longitud: Decimal = Field(..., ge=-180, le=180)
    altitud: Decimal = Field(..., description="Altitud en metros")
    azimut: Decimal = Field(..., ge=0, lt=360, description="Azimut en grados")
    inclinacion: Decimal = Field(..., ge=-90, le=90, description="Inclinación en grados")
    rotacion: Decimal = Field(..., ge=0, lt=360, description="Rotación en grados")
    id_recurso_3d: str = Field(..., min_length=1, max_length=100, description="ID del recurso 3D")
    radio_activacion_m: Decimal = Field(..., gt=0, description="Radio de activación en metros")
    escala: Decimal = Field(..., gt=0, description="Escala del modelo 3D")


class AnclajeRAResponse(AnclajeRACreate):
    """Esquema de respuesta para punto de anclaje AR."""
    class Config:
        from_attributes = True


class HitoCercanoParams(BaseModel):
    """Parámetros para búsqueda de hitos cercanos (Haversine)."""
    latitud: Decimal = Field(..., ge=-90, le=90, description="Latitud origen")
    longitud: Decimal = Field(..., ge=-180, le=180, description="Longitud origen")
    elevacion: Decimal = Field(..., description="Elevación origen")
    radio: Decimal = Field(..., gt=0, description="Radio de búsqueda en metros")


class HitoCercanoResponse(BaseModel):
    """Respuesta para hito cercano con distancia calculada."""
    nombre_hito: str
    nombre_parroquia: str
    nombre_municipio: str
    nombre_estado: str
    estado_operativo: str
    libre_acceso: bool
    latitud: Decimal
    longitud: Decimal
    elevacion: Decimal
    distancia_metros: Decimal
    categorias: List[str] = Field(default_factory=list)

    class Config:
        from_attributes = True


# Resolver referencias circulares
HitoCreate.model_rebuild()
HitoUpdate.model_rebuild()
HitoResponse.model_rebuild()
HorarioVisitaCreate.model_rebuild()
HorarioVisitaResponse.model_rebuild()
AnclajeRACreate.model_rebuild()
AnclajeRAResponse.model_rebuild()
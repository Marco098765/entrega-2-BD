# backend/app/schemas/incidencia.py
# Esquemas Pydantic para el modelo Incidencia (Punto de Interés)

from datetime import date, datetime
from decimal import Decimal
from typing import Optional, List
from pydantic import BaseModel, Field, validator


# --- Constantes de validación ---
ESTADOS_REPORTE = {"preliminar", "activo", "resuelto", "rechazado"}
NIVELES_SEVERIDAD = {"bajo", "medio", "critico"}


class IncidenciaBase(BaseModel):
    """Campos base comunes para creación y actualización."""
    fecha_deteccion: datetime = Field(..., description="Fecha y hora de detección")
    fecha_estimada_resolucion: date = Field(..., description="Fecha estimada de resolución")
    narrativa: str = Field(..., min_length=1, description="Descripción narrativa de la incidencia")
    severidad: str = Field(..., description="Nivel de severidad")
    hito_id: Optional[int] = Field(None, description="ID del hito asociado (FK)")
    tramo_via_id: Optional[int] = Field(None, description="ID del tramo de vía asociado (FK)")
    usuario_reporta_id: int = Field(..., description="ID del usuario que reporta")
    institucion_cierra_rif: Optional[str] = Field(None, description="RIF de la institución que cierra")
    activo: bool = Field(True, description="Indica si la incidencia está activa")

    @validator("severidad")
    def validar_severidad(cls, v: str) -> str:
        if v not in NIVELES_SEVERIDAD:
            raise ValueError(f"severidad debe ser uno de: {', '.join(sorted(NIVELES_SEVERIDAD))}")
        return v

    @validator("hito_id", "tramo_via_id")
    def validar_exclusiva_hito_o_tramo(cls, v, values):
        """Validar que exactamente uno de hito_id o tramo_via_id esté presente."""
        # La validación compleja se hace en BD trigger, aquí solo verificamos básico
        hito_present = values.kwargs.get('hito_present', False)
        tramo_present = values.kwargs.get('tramo_present', False)
        if hito_present and tramo_present:
            raise ValueError("No se puede especificar tanto hito como tramo a la vez")
        if not hito_present and not tramo_present:
            raise ValueError("Debe especificar exactamente uno de: hito_id o tramo_via_id")
        return v


class IncidenciaCreate(IncidenciaBase):
    """Esquema para crear una nueva incidencia."""
    pass


class IncidenciaUpdate(BaseModel):
    """Esquema para actualizar una incidencia (campos parciales)."""
    fecha_deteccion: Optional[datetime] = None
    fecha_estimada_resolucion: Optional[date] = None
    narrativa: Optional[str] = Field(None, min_length=1)
    severidad: Optional[str] = None
    hito_id: Optional[int] = None
    tramo_via_id: Optional[int] = None
    usuario_reporta_id: Optional[int] = None
    institucion_cierra_rif: Optional[str] = None
    activo: Optional[bool] = None
    estado_reporte: Optional[str] = None

    @validator("severidad")
    def validar_severidad_actualizacion(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in NIVELES_SEVERIDAD:
            raise ValueError(f"severidad debe ser uno de: {', '.join(sorted(NIVELES_SEVERIDAD))}")
        return v

    @validator("estado_reporte")
    def validar_estado_reporte_actualizacion(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in ESTADOS_REPORTE:
            raise ValueError(f"estado_reporte debe ser uno de: {', '.join(sorted(ESTADOS_REPORTE))}")
        return v


class IncidenciaResponse(BaseModel):
    """Esquema de respuesta para una incidencia."""
    numero_reporte: int = Field(..., description="Número de reporte único")
    fecha_deteccion: datetime = Field(..., description="Fecha y hora de detección")
    fecha_estimada_resolucion: date = Field(..., description="Fecha estimada de resolución")
    narrativa: str = Field(..., description="Descripción narrativa de la incidencia")
    estado_reporte: str = Field(..., description="Estado del reporte")
    severidad: str = Field(..., description="Nivel de severidad")
    fecha_cierre: Optional[datetime] = Field(None, description="Fecha y hora de cierre")
    hito_id: Optional[int] = Field(None, description="ID del hito asociado")
    tramo_via_id: Optional[int] = Field(None, description="ID del tramo de vía asociado")
    usuario_reporta_id: int = Field(..., description="ID del usuario que reporta")
    institucion_cierra_rif: Optional[str] = Field(None, description="RIF de la institución que cierra")
    activo: bool = Field(..., description="Indica si la incidencia está activa")
    fecha_registro: datetime = Field(..., description="Fecha y hora de registro")

    class Config:
        from_attributes = True
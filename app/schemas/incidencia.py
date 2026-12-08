# backend/app/schemas/incidencia.py
from datetime import date, datetime
from typing import Optional
from pydantic import BaseModel, Field, ConfigDict

class IncidenciaBase(BaseModel):
    fecha_deteccion: datetime = Field(..., description="Fecha y hora de detección")
    fecha_estimada_resolucion: date = Field(..., description="Fecha estimada de resolución")
    narrativa: str = Field(..., min_length=1, description="Descripción narrativa")
    severidad: str = Field(..., description="Nivel de severidad")
    nombre_hito: Optional[str] = None
    nombre_parroquia_hito: Optional[str] = None
    nombre_municipio_hito: Optional[str] = None
    nombre_estado_hito: Optional[str] = None
    tramo_via_id: Optional[int] = None
    usuario_reporta_id: int
    institucion_cierra_rif: Optional[str] = None
    activo: bool = True

class IncidenciaCreate(IncidenciaBase):
    pass

class IncidenciaUpdate(BaseModel):
    fecha_deteccion: Optional[datetime] = None
    fecha_estimada_resolucion: Optional[date] = None
    narrativa: Optional[str] = None
    severidad: Optional[str] = None
    nombre_hito: Optional[str] = None
    nombre_parroquia_hito: Optional[str] = None
    nombre_municipio_hito: Optional[str] = None
    nombre_estado_hito: Optional[str] = None
    tramo_via_id: Optional[int] = None
    usuario_reporta_id: Optional[int] = None
    institucion_cierra_rif: Optional[str] = None
    activo: Optional[bool] = None
    estado_reporte: Optional[str] = None

class IncidenciaResponse(BaseModel):
    numero_reporte: int
    fecha_deteccion: datetime
    fecha_estimada_resolucion: date
    narrativa: str
    estado_reporte: str
    severidad: str
    fecha_cierre: Optional[datetime] = None
    nombre_hito: Optional[str] = None
    nombre_parroquia_hito: Optional[str] = None
    nombre_municipio_hito: Optional[str] = None
    nombre_estado_hito: Optional[str] = None
    tramo_via_id: Optional[int] = None
    usuario_reporta_id: int
    institucion_cierra_rif: Optional[str] = None
    activo: bool
    fecha_registro: datetime

    model_config = ConfigDict(from_attributes=True)
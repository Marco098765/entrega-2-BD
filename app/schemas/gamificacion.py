# app/schemas/gamificacion.py
# Esquemas Pydantic para gamificación.
# Módulo 010 - Valor Agregado

from typing import List, Optional, Union
from pydantic import BaseModel, field_validator
from datetime import datetime, date, time


class InsigniaResponse(BaseModel):
    """Esquema de respuesta para una insignia."""
    id: int
    nombre: str
    descripcion: Optional[str] = None
    puntos_requeridos: int
    fecha_obtencion: Optional[datetime] = None  # Cuando el usuario la obtuvo

    class Config:
        from_attributes = True


class PerfilGamificacionResponse(BaseModel):
    """Esquema de respuesta para el perfil de gamificación del visitante."""
    visitante_id: int
    puntos_totales: int
    nivel: Optional[str] = None
    insignias: List[InsigniaResponse] = []
    progreso_siguiente_nivel: Optional[dict] = None  # {nombre_siguiente, puntos_requeridos, puntos_faltantes, porcentaje}

    class Config:
        from_attributes = True


class RecomendacionRutaResponse(BaseModel):
    """Esquema de respuesta para una ruta recomendada."""
    nombre_ruta: str
    nombre_municipio: str
    nombre_estado: str
    descripcion: Optional[str] = None
    mejor_horario_inicio: Optional[Union[str, time]] = None
    nivel_dificultad: str

    @field_validator('mejor_horario_inicio', mode='before')
    @classmethod
    def convert_time_to_str(cls, v):
        if isinstance(v, time):
            return v.strftime('%H:%M')
        return v

    class Config:
        from_attributes = True


class CredencialWalletResponse(BaseModel):
    """Esquema de respuesta para una credencial en la wallet."""
    id: int
    codigo_verificacion: str
    fecha_hora_programada: datetime
    monto: float
    beneficiarios: int
    estado: str
    fecha_hora_canje: Optional[datetime] = None
    hito_id: Optional[str] = None
    nombre_parroquia_hito: Optional[str] = None
    nombre_municipio_hito: Optional[str] = None
    nombre_estado_hito: Optional[str] = None
    rif_comercio: Optional[str] = None
    nro_rtn_guia: Optional[str] = None
    codigo_licencia_guia: Optional[str] = None

    class Config:
        from_attributes = True


class ExperienciaPromocionalWalletResponse(BaseModel):
    """Esquema de respuesta para una experiencia promocional en la wallet."""
    titulo: str
    fecha_activacion: Union[str, date]
    descripcion: Optional[str] = None
    precio_total: float
    cupo_maximo: int
    porcentaje_descuento: float
    fecha_vencimiento: Union[str, date]
    codigo_promocional: Optional[str] = None
    rif_comercio: Optional[str] = None
    nro_rtn_guia: Optional[str] = None
    codigo_licencia_guia: Optional[str] = None
    nombre_ruta: str
    nombre_municipio: str
    nombre_estado: str

    @field_validator('fecha_activacion', 'fecha_vencimiento', mode='before')
    @classmethod
    def convert_date_to_str(cls, v):
        if isinstance(v, date):
            return v.isoformat()
        return v

    class Config:
        from_attributes = True


class WalletResponse(BaseModel):
    """Esquema de respuesta unificada para la wallet."""
    credenciales: List[CredencialWalletResponse] = []
    experiencias_promocionales: List[ExperienciaPromocionalWalletResponse] = []

    class Config:
        from_attributes = True

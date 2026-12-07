# backend/app/schemas/parada.py
# Esquemas Pydantic para el modelo Parada de Transporte

from datetime import time
from decimal import Decimal
from typing import Optional, List
from enum import Enum
from pydantic import BaseModel, Field, field_validator


# ============================================================================
# Enumeraciones
# ============================================================================

class ModalidadTransporte(str, Enum):
    """Modalidades de transporte permitidas."""
    METRO = "metro"
    AUTOBUS_URBANO = "autobus_urbano"
    AUTOBUS_INTERURBANO = "autobus_interurbano"
    EMBARCADERO = "embarcader"
    TELEFERICO = "teleferico"


class EstadoOperativoParada(str, Enum):
    """Estados operativos de la parada."""
    ACTIVA = "activa"
    EN_MANTENIMIENTO = "en_mantenimiento"
    FUERA_DE_SERVICIO = "fuera_de_servicio"


class DiaSemana(str, Enum):
    """Días de la semana."""
    LUNES = "lunes"
    MARTES = "martes"
    MIERCOLES = "miercoles"
    JUEVES = "jueves"
    VIERNES = "viernes"
    SABADO = "sabado"
    DOMINGO = "domingo"


# ============================================================================
# Esquemas Base
# ============================================================================

class EquipamientoBase(BaseModel):
    """Campos base para equipamiento de parada."""
    tiene_techo: bool = False
    tiene_iluminacion: bool = False
    tiene_taquilla: bool = False
    tiene_vigilancia: bool = False
    tiene_estacionamiento: bool = False
    tiene_bicicletero: bool = False


class ParadaBase(BaseModel):
    """Campos base comunes para creación y actualización."""
    codigo_oficial: str = Field(..., min_length=1, max_length=20, description="Código oficial único de la parada")
    nombre: str = Field(..., min_length=1, max_length=150, description="Nombre de la parada")
    modalidad: ModalidadTransporte = Field(..., description="Modalidad de transporte")
    tarifa_basica: Decimal = Field(..., ge=0, description="Tarifa básica en moneda local", max_digits=10, decimal_places=2)
    accesible: bool = Field(..., description="Indica si la parada es accesible para discapacitados")
    lat: Decimal = Field(..., ge=-90, le=90, description="Latitud en grados decimales", max_digits=9, decimal_places=6)
    long: Decimal = Field(..., ge=-180, le=180, description="Longitud en grados decimales", max_digits=9, decimal_places=6)
    elev: Decimal = Field(..., description="Elevación en metros", max_digits=8, decimal_places=2)
    hora_apertura: time = Field(..., description="Hora de apertura")
    hora_cierre: time = Field(..., description="Hora de cierre")
    estado_operativo: EstadoOperativoParada = Field(..., description="Estado operativo de la parada")
    frecuencia: int = Field(..., gt=0, description="Frecuencia de paso en minutos")
    aforo_maximo: int = Field(..., gt=0, description="Aforo máximo de personas")
    via_id: int = Field(..., gt=0, description="ID de la vía asociada")

    @field_validator('hora_cierre')
    @classmethod
    def validar_horas(cls, v: time, info) -> time:
        if 'hora_apertura' in info.data and v <= info.data['hora_apertura']:
            raise ValueError('hora_cierre debe ser mayor que hora_apertura')
        return v


class ParadaCreate(ParadaBase):
    """Esquema para crear una nueva parada."""
    equipamiento: Optional[EquipamientoBase] = Field(None, description="Equipamiento de la parada")


class ParadaUpdate(BaseModel):
    """Esquema para actualizar una parada (campos parciales)."""
    codigo_oficial: Optional[str] = Field(None, min_length=1, max_length=20)
    nombre: Optional[str] = Field(None, min_length=1, max_length=150)
    modalidad: Optional[ModalidadTransporte] = None
    tarifa_basica: Optional[Decimal] = Field(None, ge=0, max_digits=10, decimal_places=2)
    accesible: Optional[bool] = None
    lat: Optional[Decimal] = Field(None, ge=-90, le=90, max_digits=9, decimal_places=6)
    long: Optional[Decimal] = Field(None, ge=-180, le=180, max_digits=9, decimal_places=6)
    elev: Optional[Decimal] = Field(None, max_digits=8, decimal_places=2)
    hora_apertura: Optional[time] = None
    hora_cierre: Optional[time] = None
    estado_operativo: Optional[EstadoOperativoParada] = None
    frecuencia: Optional[int] = Field(None, gt=0)
    aforo_maximo: Optional[int] = Field(None, gt=0)
    via_id: Optional[int] = Field(None, gt=0)
    equipamiento: Optional[EquipamientoBase] = None


class EquipamientoCreate(EquipamientoBase):
    """Esquema para crear equipamiento asociado a una parada."""
    pass


class EquipamientoResponse(EquipamientoBase):
    """Esquema de respuesta para equipamiento."""
    parada_id: int

    class Config:
        from_attributes = True


class ParadaResponse(ParadaBase):
    """Esquema de respuesta para una parada (incluye equipamiento)."""
    id: int
    activo: bool = True
    equipamiento: Optional[EquipamientoResponse] = Field(None, description="Equipamiento asociado")
    via: Optional[dict] = Field(None, description="Datos de la vía asociada")

    class Config:
        from_attributes = True
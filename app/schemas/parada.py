# backend/app/schemas/parada.py
# Esquemas Pydantic para el modelo Parada de Transporte

from datetime import time
from decimal import Decimal
from typing import Optional, List
from enum import Enum
from pydantic import BaseModel, Field, field_validator, computed_field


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


class EstadoDisponibilidadParada(str, Enum):
    """Estados de disponibilidad de la parada (según BD: estado_disponibilidad)."""
    ACTIVA = "activa"
    EN_MANTENIMIENTO = "en_mantenimiento"
    FUERA_DE_SERVICIO = "fuera_de_servicio"


class NivelAccesibilidad(str, Enum):
    """Niveles de accesibilidad (según BD: nivel_accesibilidad)."""
    TOTAL = "total"
    PARCIAL = "parcial"
    NINGUNA = "ninguna"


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
    """Campos base comunes para creación y actualización (mapeados a columnas BD)."""
    codigo_oficial: str = Field(..., min_length=1, max_length=20, description="Código oficial único de la parada (cod_terminal)")
    nombre: str = Field(..., min_length=1, max_length=150, description="Nombre de la parada")
    modalidad: ModalidadTransporte = Field(..., description="Modalidad de transporte")
    tarifa_basica: Decimal = Field(..., ge=0, description="Tarifa básica en moneda local", max_digits=10, decimal_places=2)
    nivel_accesibilidad: NivelAccesibilidad = Field(..., description="Nivel de accesibilidad: total, parcial, ninguna")
    latitud: Decimal = Field(..., ge=-90, le=90, description="Latitud en grados decimales", max_digits=9, decimal_places=6)
    longitud: Decimal = Field(..., ge=-180, le=180, description="Longitud en grados decimales", max_digits=9, decimal_places=6)
    elevacion: Decimal = Field(..., description="Elevación en metros", max_digits=8, decimal_places=2)
    hora_apertura: time = Field(..., description="Hora de apertura")
    hora_cierre: time = Field(..., description="Hora de cierre")
    estado_disponibilidad: EstadoDisponibilidadParada = Field(..., description="Estado operativo de la parada")
    frecuencia_paso_min: int = Field(..., gt=0, description="Frecuencia de paso en minutos")
    aforo_maximo: int = Field(..., gt=0, description="Aforo máximo de personas")
    # Vía se maneja por separado a través de parada_via (nombre_via, nombre_municipio, nombre_estado, nro_tramo)

    @field_validator('hora_cierre')
    @classmethod
    def validar_horas(cls, v: time, info) -> time:
        if 'hora_apertura' in info.data and v <= info.data['hora_apertura']:
            raise ValueError('hora_cierre debe ser mayor que hora_apertura')
        return v


class ParadaCreate(ParadaBase):
    """Esquema para crear una nueva parada."""
    # Equipamiento se pasa como campos individuales en la BD
    tiene_techo: bool = False
    tiene_iluminacion: bool = False
    tiene_taquilla: bool = False
    tiene_vigilancia: bool = False
    tiene_estacionamiento: bool = False
    tiene_resguardo_bicicletas: bool = False
    # Vía asociada
    nombre_via: Optional[str] = Field(None, max_length=150, description="Nombre de la vía")
    nombre_municipio_via: Optional[str] = Field(None, max_length=80, description="Municipio de la vía")
    nombre_estado_via: Optional[str] = Field(None, max_length=60, description="Estado de la vía")
    nro_tramo: Optional[int] = Field(None, gt=0, description="Número de tramo de la vía")


class ParadaUpdate(BaseModel):
    """Esquema para actualizar una parada (campos parciales)."""
    codigo_oficial: Optional[str] = Field(None, min_length=1, max_length=20)
    nombre: Optional[str] = Field(None, min_length=1, max_length=150)
    modalidad: Optional[ModalidadTransporte] = None
    tarifa_basica: Optional[Decimal] = Field(None, ge=0, max_digits=10, decimal_places=2)
    nivel_accesibilidad: Optional[NivelAccesibilidad] = None
    latitud: Optional[Decimal] = Field(None, ge=-90, le=90, max_digits=9, decimal_places=6)
    longitud: Optional[Decimal] = Field(None, ge=-180, le=180, max_digits=9, decimal_places=6)
    elevacion: Optional[Decimal] = Field(None, max_digits=8, decimal_places=2)
    hora_apertura: Optional[time] = None
    hora_cierre: Optional[time] = None
    estado_disponibilidad: Optional[EstadoDisponibilidadParada] = None
    frecuencia_paso_min: Optional[int] = Field(None, gt=0)
    aforo_maximo: Optional[int] = Field(None, gt=0)
    tiene_techo: Optional[bool] = None
    tiene_iluminacion: Optional[bool] = None
    tiene_taquilla: Optional[bool] = None
    tiene_vigilancia: Optional[bool] = None
    tiene_estacionamiento: Optional[bool] = None
    tiene_resguardo_bicicletas: Optional[bool] = None
    nombre_via: Optional[str] = Field(None, max_length=150)
    nombre_municipio_via: Optional[str] = Field(None, max_length=80)
    nombre_estado_via: Optional[str] = Field(None, max_length=60)
    nro_tramo: Optional[int] = Field(None, gt=0)


class EquipamientoResponse(BaseModel):
    """Esquema de respuesta para equipamiento (campos de parada_transporte)."""
    tiene_techo: bool
    tiene_iluminacion: bool
    tiene_taquilla: bool
    tiene_vigilancia: bool
    tiene_estacionamiento: bool
    tiene_resguardo_bicicletas: bool

    class Config:
        from_attributes = True


class ViaResponse(BaseModel):
    """Esquema de respuesta para vía (desde parada_via + via + tramo_via)."""
    nombre_via: str
    nombre_municipio: str
    nombre_estado: str
    nro_tramo: Optional[int] = None
    tipo_via: Optional[str] = None
    estado_operativo: Optional[str] = None
    condicion_terreno: Optional[str] = None
    longitud_m: Optional[float] = None

    class Config:
        from_attributes = True


class ParadaResponse(BaseModel):
    """Esquema de respuesta para una parada (incluye equipamiento y vía)."""
    cod_terminal: str
    nombre: str
    modalidad: str
    tarifa_basica: Decimal
    nivel_accesibilidad: str
    latitud: Decimal
    longitud: Decimal
    elevacion: Decimal
    hora_apertura: time
    hora_cierre: time
    estado_disponibilidad: str
    frecuencia_paso_min: int
    aforo_maximo: int
    activo: bool = True
    equipamiento: Optional[EquipamientoResponse] = None
    via: Optional[ViaResponse] = None

    @computed_field
    @property
    def codigo_oficial(self) -> str:
        """Alias para compatibilidad con DataTables (campo esperado por el frontend)."""
        return self.cod_terminal

    class Config:
        from_attributes = True
        populate_by_name = True


# Esquema para lista paginada (DataTables)
class ParadaListResponse(BaseModel):
    data: List[ParadaResponse]
    recordsTotal: int
    recordsFiltered: int
    page: int
    page_size: int
    total_pages: int
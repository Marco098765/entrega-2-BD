# backend/app/schemas/credencial.py
# Esquemas Pydantic para Credenciales Digitales

from datetime import datetime, time
from decimal import Decimal
from typing import Optional, List, Literal
from pydantic import BaseModel, Field, field_validator


# --- Constantes de validación ---
ESTADOS_CREDENCIAL = {"emitido", "canjeado", "cancelado", "vencido"}
TIPOS_DOCUMENTO = {"cedula", "pasaporte"}
CATEGORIAS_COMERCIO = {"gastronomico", "sanitario", "alquiler_equipos", "artesania", "otro"}
ESTADOS_OPERATIVOS = {"operativa", "cierre_parcial", "cierre_total"}


class CredencialDigitalBase(BaseModel):
    """Campos base comunes para creación y actualización."""
    codigo_verificacion: str = Field(..., min_length=1, max_length=30, description="Código único de verificación")
    fecha_hora_programada: datetime = Field(..., description="Fecha y hora programada para la visita/canje")
    monto: Decimal = Field(..., ge=0, description="Monto de la credencial")
    beneficiarios: int = Field(..., ge=1, description="Número de beneficiarios")
    estado: str = Field(default="emitido", description="Estado de la credencial")
    activo: bool = Field(default=True, description="Indica si la credencial está activa")

    # Referencias (XOR: solo uno de hito, comercio, guía)
    hito_id: Optional[str] = Field(None, max_length=150, description="Nombre del hito")
    nombre_parroquia_hito: Optional[str] = Field(None, max_length=80, description="Parroquia del hito")
    nombre_municipio_hito: Optional[str] = Field(None, max_length=80, description="Municipio del hito")
    nombre_estado_hito: Optional[str] = Field(None, max_length=60, description="Estado del hito")
    
    rif_comercio: Optional[str] = Field(None, max_length=12, description="RIF del comercio")
    
    nro_rtn_guia: Optional[str] = Field(None, max_length=20, description="Número RTN del guía")
    codigo_licencia_guia: Optional[str] = Field(None, max_length=30, description="Código de licencia del guía")
    
    visitante_id: Optional[int] = Field(None, description="ID de la cuenta del visitante")

    @field_validator("estado")
    @classmethod
    def validar_estado(cls, v: str) -> str:
        if v not in ESTADOS_CREDENCIAL:
            raise ValueError(f"estado debe ser uno de: {', '.join(sorted(ESTADOS_CREDENCIAL))}")
        return v

    @field_validator("hito_id", "nombre_parroquia_hito", "nombre_municipio_hito", "nombre_estado_hito", "rif_comercio", 
                     "nro_rtn_guia", "codigo_licencia_guia", "visitante_id", mode="after")
    @classmethod
    def validar_xor_tipo(cls, v, info):
        """Valida XOR: solo uno de hito, comercio o guía puede estar presente."""
        # Esta validación se hace en el modelo completo, no campo a campo
        return v


class CredencialDigitalCreate(CredencialDigitalBase):
    """Esquema para crear una nueva credencial digital."""
    
    @field_validator("hito_id", "rif_comercio", "nro_rtn_guia", "codigo_licencia_guia", mode="after")
    @classmethod
    def validar_xor_tipo_create(cls, v, info):
        """Valida XOR en creación."""
        data = info.data
        hito_presente = data.get("hito_id") is not None
        comercio_presente = data.get("rif_comercio") is not None
        guia_presente = data.get("nro_rtn_guia") is not None and data.get("codigo_licencia_guia") is not None
        
        count = sum([hito_presente, comercio_presente, guia_presente])
        if count != 1:
            raise ValueError("Debe especificar exactamente uno de: hito (hito_id + parroquia/municipio/estado), comercio (rif_comercio), o guía (nro_rtn_guia + codigo_licencia_guia)")
        
        # Si es hito, verificar que tenga los campos de ubicación
        if hito_presente:
            if not data.get("nombre_parroquia_hito") or not data.get("nombre_municipio_hito") or not data.get("nombre_estado_hito"):
                raise ValueError("Para credenciales de hito, debe proporcionar nombre_parroquia_hito, nombre_municipio_hito y nombre_estado_hito")
        
        # Si es guía, verificar que tenga ambos campos
        if guia_presente:
            if not data.get("nro_rtn_guia") or not data.get("codigo_licencia_guia"):
                raise ValueError("Para credenciales de guía, debe proporcionar nro_rtn_guia y codigo_licencia_guia")
        
        return v


class CredencialDigitalUpdate(BaseModel):
    """Esquema para actualizar una credencial digital (todos los campos opcionales)."""
    fecha_hora_programada: Optional[datetime] = None
    monto: Optional[Decimal] = Field(None, ge=0)
    beneficiarios: Optional[int] = Field(None, ge=1)
    estado: Optional[str] = None
    activo: Optional[bool] = None
    fecha_hora_canje: Optional[datetime] = None
    
    # Referencias (XOR: solo uno puede estar presente, pero todos son opcionales en update)
    hito_id: Optional[str] = Field(None, max_length=150)
    nombre_parroquia_hito: Optional[str] = Field(None, max_length=80)
    nombre_municipio_hito: Optional[str] = Field(None, max_length=80)
    nombre_estado_hito: Optional[str] = Field(None, max_length=60)
    rif_comercio: Optional[str] = Field(None, max_length=12)
    nro_rtn_guia: Optional[str] = Field(None, max_length=20)
    codigo_licencia_guia: Optional[str] = Field(None, max_length=30)
    visitante_id: Optional[int] = None

    @field_validator("estado")
    @classmethod
    def validar_estado(cls, v: Optional[str]) -> Optional[str]:
        if v is not None and v not in ESTADOS_CREDENCIAL:
            raise ValueError(f"estado debe ser uno de: {', '.join(sorted(ESTADOS_CREDENCIAL))}")
        return v


class CredencialDigitalResponse(CredencialDigitalBase):
    """Esquema de respuesta para una credencial digital."""
    id: int = Field(..., description="ID único de la credencial")
    fecha_hora_canje: Optional[datetime] = Field(None, description="Fecha y hora del canje")
    
    class Config:
        from_attributes = True


class CredencialCanjeRequest(BaseModel):
    """Esquema para solicitud de canje de credencial."""
    codigo_verificacion: str = Field(..., min_length=1, max_length=30, description="Código de verificación de la credencial")


class CredencialCanjeResponse(BaseModel):
    """Esquema de respuesta para canje de credencial."""
    codigo_verificacion: str
    estado: str
    fecha_hora_canje: datetime
    mensaje: str


class CredencialValidarResponse(BaseModel):
    """Esquema de respuesta para validación pública de credencial (validador)."""
    codigo_verificacion: str
    valida: bool
    estado: str
    fecha_hora_programada: datetime
    monto: Decimal
    beneficiarios: int
    tipo: str  # "hito", "comercio", "guia"
    detalle: Optional[str] = None  # Nombre hito, razón social comercio, etc.
    fecha_hora_canje: Optional[datetime] = None
    activo: bool


class CredencialListParams(BaseModel):
    """Parámetros para listado con paginación y filtros (compatible DataTables)."""
    search: Optional[str] = None
    estado: Optional[str] = None
    tipo: Optional[Literal["hito", "comercio", "guia"]] = None
    page: int = Field(default=1, ge=1)
    page_size: int = Field(default=20, ge=1, le=100)
    order_by: str = Field(default="fecha_hora_programada")
    order_dir: str = Field(default="desc", pattern="^(asc|desc)$")


# Resolver referencias circulares
CredencialDigitalCreate.model_rebuild()
CredencialDigitalUpdate.model_rebuild()
CredencialDigitalResponse.model_rebuild()

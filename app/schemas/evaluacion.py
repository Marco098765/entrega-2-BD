from pydantic import BaseModel, validator
from typing import Optional


class EvaluacionCreate(BaseModel):
    """Schema para crear una nueva evaluación."""
    codigo_resena: str
    calificacion: int
    indice_seguridad: int
    opinion_textual: Optional[str] = None
    hito_id: Optional[int] = None
    ruta_id: Optional[int] = None

    @validator('calificacion')
    def validar_calificacion_rango(cls, v):
        if v < 1 or v > 5:
            raise ValueError('La calificación debe estar entre 1 y 5')
        return v

    @validator('indice_seguridad')
    def validar_indice_seguridad_rango(cls, v):
        if v < 1 or v > 5:
            raise ValueError('El índice de seguridad debe estar entre 1 y 5')
        return v

    @validator('hito_id', 'ruta_id')
    def validar_exclusividad_ruta_o_hito(cls, v, values):
        hito_id = values.kwargs.get('hito_id') if hasattr(values, 'kwargs') else None
        ruta_id = values.kwargs.get('ruta_id') if hasattr(values, 'kwargs') else None
        
        # This is a basic validation; the real validation is in the DB trigger
        # but we check at the API level too
        if hito_id is not None and ruta_id is not None:
            raise ValueError('No se pueden enviar hito_id y ruta_id al mismo tiempo')
        if hito_id is None and ruta_id is None:
            raise ValueError('Debe enviar exactamente uno de: hito_id o ruta_id')
        return v


class EvaluacionUpdate(BaseModel):
    """Schema para actualizar una evaluación existente."""
    calificacion: Optional[int] = None
    indice_seguridad: Optional[int] = None
    opinion_textual: Optional[str] = None
    verificado: Optional[bool] = None
    activo: Optional[bool] = None

    @validator('calificacion')
    def validar_calificacion_rango_actualizacion(cls, v):
        if v is not None and (v < 1 or v > 5):
            raise ValueError('La calificación debe estar entre 1 y 5')
        return v

    @validator('indice_seguridad')
    def validar_indice_seguridad_rango_actualizacion(cls, v):
        if v is not None and (v < 1 or v > 5):
            raise ValueError('El índice de seguridad debe estar entre 1 y 5')
        return v
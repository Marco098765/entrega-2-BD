# backend/app/routers/actores.py
# Endpoints CRUD para gestión de actores (visitante, guia, comercio, institucion)

from typing import List, Optional, Tuple
from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field, field_validator
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.db import get_db
from app.services.auth_service import hash_password
from app.services.actor_service import ActorService


router = APIRouter(prefix="/api/actores", tags=["actores"])


# ============================================================
# ESQUEMAS PYDANTIC
# ============================================================

# --- Visitante ---

class VisitanteBase(BaseModel):
    tipo_documento: str = Field(..., pattern="^(cedula|pasaporte)$")
    numero_documento: str = Field(..., min_length=1, max_length=20)
    nombres: str = Field(..., min_length=1, max_length=80)
    apellidos: str = Field(..., min_length=1, max_length=80)
    pais_origen: str = Field(..., min_length=1, max_length=60)
    idioma_nativo: str = Field(..., min_length=1, max_length=40)
    telefono_emergencia: str = Field(..., min_length=1, max_length=20)
    grupo_sanguineo: str = Field(..., pattern="^(A\\+|A-|B\\+|B-|AB\\+|AB-|O\\+|O-)$")
    password: str = Field(..., min_length=8, description="Contraseña en texto plano (se hasheará)")

    @field_validator("grupo_sanguineo")
    @classmethod
    def validar_grupo_sanguineo(cls, v: str) -> str:
        validos = {"A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"}
        if v not in validos:
            raise ValueError(f"Grupo sanguíneo debe ser uno de: {', '.join(sorted(validos))}")
        return v


class VisitanteCreate(VisitanteBase):
    pass


class VisitanteUpdate(BaseModel):
    nombres: Optional[str] = Field(None, min_length=1, max_length=80)
    apellidos: Optional[str] = Field(None, min_length=1, max_length=80)
    pais_origen: Optional[str] = Field(None, min_length=1, max_length=60)
    idioma_nativo: Optional[str] = Field(None, min_length=1, max_length=40)
    telefono_emergencia: Optional[str] = Field(None, min_length=1, max_length=20)
    grupo_sanguineo: Optional[str] = None
    activo: Optional[bool] = None


class VisitanteResponse(VisitanteBase):
    password: str = Field(..., description="Hash de la contraseña (no se muestra en respuestas)")
    puntos_experiencia: int
    activo: bool
    id_cuenta: int

    class Config:
        from_attributes = True


# --- Guía ---

class GuiaBase(BaseModel):
    nro_rtn: str = Field(..., min_length=1, max_length=20)
    codigo_licencia: str = Field(..., min_length=1, max_length=30)
    acreditacion_oficial: str = Field(..., min_length=1, max_length=100)
    anios_trayectoria: int = Field(..., ge=0)
    tarifa_horaria: float = Field(..., ge=0)
    zona_geografica_asignada: str = Field(..., min_length=1, max_length=100)
    password: str = Field(..., min_length=8, description="Contraseña en texto plano (se hasheará)")


class GuiaCreate(GuiaBase):
    pass


class GuiaUpdate(BaseModel):
    acreditacion_oficial: Optional[str] = Field(None, min_length=1, max_length=100)
    anios_trayectoria: Optional[int] = Field(None, ge=0)
    tarifa_horaria: Optional[float] = Field(None, ge=0)
    zona_geografica_asignada: Optional[str] = Field(None, min_length=1, max_length=100)
    activo: Optional[bool] = None


class GuiaResponse(GuiaBase):
    password: str = Field(..., description="Hash de la contraseña")
    activo: bool
    id_cuenta: int
    id_prestador: int

    class Config:
        from_attributes = True


# --- Comercio ---

class ComercioBase(BaseModel):
    rif: str = Field(..., min_length=1, max_length=12)
    razon_social: str = Field(..., min_length=1, max_length=150)
    categoria_comercial: str = Field(..., pattern="^(gastronomico|sanitario|alquiler_equipos|artesania|otro)$")
    aforo: int = Field(..., ge=1)
    nro_permiso_sanitario: str = Field(..., min_length=1, max_length=30)
    cuenta_bancaria: str = Field(..., min_length=1, max_length=30)
    latitud: float = Field(..., ge=-90, le=90)
    longitud: float = Field(..., ge=-180, le=180)
    elevacion: float = Field(...)
    nombre_parroquia: str = Field(..., min_length=1, max_length=80)
    nombre_municipio: str = Field(..., min_length=1, max_length=80)
    nombre_estado: str = Field(..., min_length=1, max_length=60)
    password: str = Field(..., min_length=8, description="Contraseña en texto plano (se hasheará)")


class ComercioCreate(ComercioBase):
    pass


class ComercioUpdate(BaseModel):
    razon_social: Optional[str] = Field(None, min_length=1, max_length=150)
    categoria_comercial: Optional[str] = None
    aforo: Optional[int] = Field(None, ge=1)
    nro_permiso_sanitario: Optional[str] = Field(None, min_length=1, max_length=30)
    cuenta_bancaria: Optional[str] = Field(None, min_length=1, max_length=30)
    latitud: Optional[float] = Field(None, ge=-90, le=90)
    longitud: Optional[float] = Field(None, ge=-180, le=180)
    elevacion: Optional[float] = None
    nombre_parroquia: Optional[str] = Field(None, min_length=1, max_length=80)
    nombre_municipio: Optional[str] = Field(None, min_length=1, max_length=80)
    nombre_estado: Optional[str] = Field(None, min_length=1, max_length=60)
    activo: Optional[bool] = None


class ComercioResponse(ComercioBase):
    password: str = Field(..., description="Hash de la contraseña")
    activo: bool
    id_cuenta: int
    id_prestador: int

    class Config:
        from_attributes = True


# --- Institución ---

class InstitucionBase(BaseModel):
    rif_institucional: str = Field(..., min_length=1, max_length=12)
    denominacion_oficial: str = Field(..., min_length=1, max_length=200)
    nivel_territorial: str = Field(..., pattern="^(nacional|estadal|municipal)$")
    funcionario_enlace: str = Field(..., min_length=1, max_length=100)
    decreto_adscripcion: str = Field(..., min_length=1, max_length=100)
    password: str = Field(..., min_length=8, description="Contraseña en texto plano (se hasheará)")


class InstitucionCreate(InstitucionBase):
    pass


class InstitucionUpdate(BaseModel):
    denominacion_oficial: Optional[str] = Field(None, min_length=1, max_length=200)
    nivel_territorial: Optional[str] = None
    funcionario_enlace: Optional[str] = Field(None, min_length=1, max_length=100)
    decreto_adscripcion: Optional[str] = Field(None, min_length=1, max_length=100)
    activo: Optional[bool] = None


class InstitucionResponse(InstitucionBase):
    password: str = Field(..., description="Hash de la contraseña")
    activo: bool
    id_cuenta: int

    class Config:
        from_attributes = True


# --- Listado paginado genérico ---

class ActoresListResponse(BaseModel):
    items: List[dict]
    total: int
    page: int
    page_size: int


# ============================================================
# ENDPOINTS CRUD VISITANTE
# ============================================================

@router.post("/visitantes", response_model=VisitanteResponse, status_code=201)
def create_visitante(visitante: VisitanteCreate, db: connection = Depends(get_db)):
    """Crea un nuevo visitante."""
    service = ActorService(db)
    # Hashear contraseña
    visitante_data = visitante.model_dump()
    visitante_data["password_hash"] = hash_password(visitante_data.pop("password"))
    return service.create_visitante(visitante_data)


@router.get("/visitantes", response_model=ActoresListResponse)
def list_visitantes(
    search: Optional[str] = Query(None, description="Búsqueda por nombre o documento"),
    activo: Optional[bool] = Query(None, description="Filtrar por estado activo"),
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    order_by: str = Query("nombres"),
    order_dir: str = Query("asc", pattern="^(asc|desc)$"),
    db: connection = Depends(get_db)
):
    """Lista visitantes con paginación, búsqueda y ordenamiento."""
    service = ActorService(db)
    items, total = service.list_visitantes(search, activo, page, page_size, order_by, order_dir)
    return ActoresListResponse(items=items, total=total, page=page, page_size=page_size)


@router.get("/visitantes/{tipo_documento}/{numero_documento}", response_model=VisitanteResponse)
def get_visitante(tipo_documento: str, numero_documento: str, db: connection = Depends(get_db)):
    """Obtiene un visitante por su clave primaria."""
    service = ActorService(db)
    visitante = service.get_visitante(tipo_documento, numero_documento)
    if not visitante:
        raise HTTPException(status_code=404, detail="Visitante no encontrado")
    return visitante


@router.put("/visitantes/{tipo_documento}/{numero_documento}", response_model=VisitanteResponse)
def update_visitante(
    tipo_documento: str, 
    numero_documento: str, 
    visitante_update: VisitanteUpdate, 
    db: connection = Depends(get_db)
):
    """Actualiza un visitante (campos parciales)."""
    service = ActorService(db)
    update_data = visitante_update.model_dump(exclude_unset=True)
    if "password" in update_data:
        update_data["password_hash"] = hash_password(update_data.pop("password"))
    visitante = service.update_visitante(tipo_documento, numero_documento, update_data)
    if not visitante:
        raise HTTPException(status_code=404, detail="Visitante no encontrado")
    return visitante


@router.delete("/visitantes/{tipo_documento}/{numero_documento}", status_code=204)
def delete_visitante(tipo_documento: str, numero_documento: str, db: connection = Depends(get_db)):
    """Borra lógicamente un visitante (activo = FALSE)."""
    service = ActorService(db)
    if not service.delete_visitante(tipo_documento, numero_documento):
        raise HTTPException(status_code=404, detail="Visitante no encontrado")


# ============================================================
# ENDPOINTS CRUD GUÍA
# ============================================================

@router.post("/guias", response_model=GuiaResponse, status_code=201)
def create_guia(guia: GuiaCreate, db: connection = Depends(get_db)):
    """Crea un nuevo guía."""
    service = ActorService(db)
    guia_data = guia.model_dump()
    guia_data["password_hash"] = hash_password(guia_data.pop("password"))
    return service.create_guia(guia_data)


@router.get("/guias", response_model=ActoresListResponse)
def list_guias(
    search: Optional[str] = Query(None),
    activo: Optional[bool] = Query(None),
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    order_by: str = Query("nro_rtn"),
    order_dir: str = Query("asc", pattern="^(asc|desc)$"),
    db: connection = Depends(get_db)
):
    """Lista guías con paginación, búsqueda y ordenamiento."""
    service = ActorService(db)
    items, total = service.list_guias(search, activo, page, page_size, order_by, order_dir)
    return ActoresListResponse(items=items, total=total, page=page, page_size=page_size)


@router.get("/guias/{nro_rtn}/{codigo_licencia}", response_model=GuiaResponse)
def get_guia(nro_rtn: str, codigo_licencia: str, db: connection = Depends(get_db)):
    """Obtiene un guía por su clave primaria."""
    service = ActorService(db)
    guia = service.get_guia(nro_rtn, codigo_licencia)
    if not guia:
        raise HTTPException(status_code=404, detail="Guía no encontrado")
    return guia


@router.put("/guias/{nro_rtn}/{codigo_licencia}", response_model=GuiaResponse)
def update_guia(
    nro_rtn: str, 
    codigo_licencia: str, 
    guia_update: GuiaUpdate, 
    db: connection = Depends(get_db)
):
    """Actualiza un guía (campos parciales)."""
    service = ActorService(db)
    update_data = guia_update.model_dump(exclude_unset=True)
    if "password" in update_data:
        update_data["password_hash"] = hash_password(update_data.pop("password"))
    guia = service.update_guia(nro_rtn, codigo_licencia, update_data)
    if not guia:
        raise HTTPException(status_code=404, detail="Guía no encontrado")
    return guia


@router.delete("/guias/{nro_rtn}/{codigo_licencia}", status_code=204)
def delete_guia(nro_rtn: str, codigo_licencia: str, db: connection = Depends(get_db)):
    """Borra lógicamente un guía (activo = FALSE)."""
    service = ActorService(db)
    if not service.delete_guia(nro_rtn, codigo_licencia):
        raise HTTPException(status_code=404, detail="Guía no encontrado")


# ============================================================
# ENDPOINTS CRUD COMERCIO
# ============================================================

@router.post("/comercios", response_model=ComercioResponse, status_code=201)
def create_comercio(comercio: ComercioCreate, db: connection = Depends(get_db)):
    """Crea un nuevo comercio."""
    service = ActorService(db)
    comercio_data = comercio.model_dump()
    comercio_data["password_hash"] = hash_password(comercio_data.pop("password"))
    return service.create_comercio(comercio_data)


@router.get("/comercios", response_model=ActoresListResponse)
def list_comercios(
    search: Optional[str] = Query(None),
    activo: Optional[bool] = Query(None),
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    order_by: str = Query("razon_social"),
    order_dir: str = Query("asc", pattern="^(asc|desc)$"),
    db: connection = Depends(get_db)
):
    """Lista comercios con paginación, búsqueda y ordenamiento."""
    service = ActorService(db)
    items, total = service.list_comercios(search, activo, page, page_size, order_by, order_dir)
    return ActoresListResponse(items=items, total=total, page=page, page_size=page_size)


@router.get("/comercios/{rif}", response_model=ComercioResponse)
def get_comercio(rif: str, db: connection = Depends(get_db)):
    """Obtiene un comercio por su RIF."""
    service = ActorService(db)
    comercio = service.get_comercio(rif)
    if not comercio:
        raise HTTPException(status_code=404, detail="Comercio no encontrado")
    return comercio


@router.put("/comercios/{rif}", response_model=ComercioResponse)
def update_comercio(rif: str, comercio_update: ComercioUpdate, db: connection = Depends(get_db)):
    """Actualiza un comercio (campos parciales)."""
    service = ActorService(db)
    update_data = comercio_update.model_dump(exclude_unset=True)
    if "password" in update_data:
        update_data["password_hash"] = hash_password(update_data.pop("password"))
    comercio = service.update_comercio(rif, update_data)
    if not comercio:
        raise HTTPException(status_code=404, detail="Comercio no encontrado")
    return comercio


@router.delete("/comercios/{rif}", status_code=204)
def delete_comercio(rif: str, db: connection = Depends(get_db)):
    """Borra lógicamente un comercio (activo = FALSE)."""
    service = ActorService(db)
    if not service.delete_comercio(rif):
        raise HTTPException(status_code=404, detail="Comercio no encontrado")


# ============================================================
# ENDPOINTS CRUD INSTITUCIÓN
# ============================================================

@router.post("/instituciones", response_model=InstitucionResponse, status_code=201)
def create_institucion(institucion: InstitucionCreate, db: connection = Depends(get_db)):
    """Crea una nueva institución."""
    service = ActorService(db)
    inst_data = institucion.model_dump()
    inst_data["password_hash"] = hash_password(inst_data.pop("password"))
    return service.create_institucion(inst_data)


@router.get("/instituciones", response_model=ActoresListResponse)
def list_instituciones(
    search: Optional[str] = Query(None),
    activo: Optional[bool] = Query(None),
    page: int = Query(1, ge=1),
    page_size: int = Query(20, ge=1, le=100),
    order_by: str = Query("denominacion_oficial"),
    order_dir: str = Query("asc", pattern="^(asc|desc)$"),
    db: connection = Depends(get_db)
):
    """Lista instituciones con paginación, búsqueda y ordenamiento."""
    service = ActorService(db)
    items, total = service.list_instituciones(search, activo, page, page_size, order_by, order_dir)
    return ActoresListResponse(items=items, total=total, page=page, page_size=page_size)


@router.get("/instituciones/{rif_institucional}", response_model=InstitucionResponse)
def get_institucion(rif_institucional: str, db: connection = Depends(get_db)):
    """Obtiene una institución por su RIF."""
    service = ActorService(db)
    institucion = service.get_institucion(rif_institucional)
    if not institucion:
        raise HTTPException(status_code=404, detail="Institución no encontrada")
    return institucion


@router.put("/instituciones/{rif_institucional}", response_model=InstitucionResponse)
def update_institucion(
    rif_institucional: str, 
    institucion_update: InstitucionUpdate, 
    db: connection = Depends(get_db)
):
    """Actualiza una institución (campos parciales)."""
    service = ActorService(db)
    update_data = institucion_update.model_dump(exclude_unset=True)
    if "password" in update_data:
        update_data["password_hash"] = hash_password(update_data.pop("password"))
    institucion = service.update_institucion(rif_institucional, update_data)
    if not institucion:
        raise HTTPException(status_code=404, detail="Institución no encontrada")
    return institucion


@router.delete("/instituciones/{rif_institucional}", status_code=204)
def delete_institucion(rif_institucional: str, db: connection = Depends(get_db)):
    """Borra lógicamente una institución (activo = FALSE)."""
    service = ActorService(db)
    if not service.delete_institucion(rif_institucional):
        raise HTTPException(status_code=404, detail="Institución no encontrada")


# ============================================================
# ENDPOINTS UNIFICADOS PARA FRONTEND
# ============================================================

@router.get("/api/list", response_model=List[dict])
def list_all_actores(
    tipo: Optional[str] = Query(None, description="Filtrar por tipo: visitante, guia, comercio, institucion"),
    activo: Optional[bool] = Query(None, description="Filtrar por estado activo"),
    db: connection = Depends(get_db)
):
    """Lista unificada de todos los actores para DataTables frontend."""
    service = ActorService(db)
    items = []
    
    tipos = [tipo] if tipo else ['visitante', 'guia', 'comercio', 'institucion']
    
    for t in tipos:
        if t == 'visitante':
            actores, _ = service.list_visitantes(None, activo, 1, 1000, 'nombres', 'asc')
            for a in actores:
                a['tipo'] = 'visitante'
                a['identificador'] = f"{a['tipo_documento']}:{a['numero_documento']}"
                a['nombre'] = f"{a['nombres']} {a['apellidos']}"
                items.append(a)
        elif t == 'guia':
            actores, _ = service.list_guias(None, activo, 1, 1000, 'nro_rtn', 'asc')
            for a in actores:
                a['tipo'] = 'guia'
                a['identificador'] = f"{a['nro_rtn']}:{a['codigo_licencia']}"
                a['nombre'] = a['acreditacion_oficial']
                items.append(a)
        elif t == 'comercio':
            actores, _ = service.list_comercios(None, activo, 1, 1000, 'razon_social', 'asc')
            for a in actores:
                a['tipo'] = 'comercio'
                a['identificador'] = a['rif']
                a['nombre'] = a['razon_social']
                items.append(a)
        elif t == 'institucion':
            actores, _ = service.list_instituciones(None, activo, 1, 1000, 'denominacion_oficial', 'asc')
            for a in actores:
                a['tipo'] = 'institucion'
                a['identificador'] = a['rif_institucional']
                a['nombre'] = a['denominacion_oficial']
                items.append(a)
    
    return items


@router.get("/api/{tipo}/{identificador}")
def get_actor_by_identificador(tipo: str, identificador: str, db: connection = Depends(get_db)):
    """Obtiene un actor por tipo e identificador compuesto."""
    service = ActorService(db)
    
    if tipo == 'visitante':
        parts = identificador.split(':', 1)
        if len(parts) != 2:
            raise HTTPException(status_code=400, detail="Identificador visitante debe ser tipo_documento:numero_documento")
        actor = service.get_visitante(parts[0], parts[1])
    elif tipo == 'guia':
        parts = identificador.split(':', 1)
        if len(parts) != 2:
            raise HTTPException(status_code=400, detail="Identificador guía debe ser nro_rtn:codigo_licencia")
        actor = service.get_guia(parts[0], parts[1])
    elif tipo == 'comercio':
        actor = service.get_comercio(identificador)
    elif tipo == 'institucion':
        actor = service.get_institucion(identificador)
    else:
        raise HTTPException(status_code=400, detail="Tipo de actor no válido")
    
    if not actor:
        raise HTTPException(status_code=404, detail="Actor no encontrado")
    
    # Añadir campos unificados
    actor['tipo'] = tipo
    if tipo == 'visitante':
        actor['identificador'] = f"{actor['tipo_documento']}:{actor['numero_documento']}"
    elif tipo == 'guia':
        actor['identificador'] = f"{actor['nro_rtn']}:{actor['codigo_licencia']}"
    elif tipo == 'comercio':
        actor['identificador'] = actor['rif']
    elif tipo == 'institucion':
        actor['identificador'] = actor['rif_institucional']
    
    return actor


@router.patch("/api/{tipo}/{identificador}/estado")
def update_actor_estado(tipo: str, identificador: str, estado: dict, db: connection = Depends(get_db)):
    """Actualiza el estado activo/inactivo de un actor."""
    service = ActorService(db)
    nuevo_estado = estado.get('activo')
    
    if nuevo_estado is None:
        raise HTTPException(status_code=400, detail="Campo 'activo' requerido")
    
    success = False
    if tipo == 'visitante':
        parts = identificador.split(':', 1)
        if len(parts) != 2:
            raise HTTPException(status_code=400, detail="Identificador visitante debe ser tipo_documento:numero_documento")
        success = service.update_visitante(parts[0], parts[1], {'activo': nuevo_estado}) is not None
    elif tipo == 'guia':
        parts = identificador.split(':', 1)
        if len(parts) != 2:
            raise HTTPException(status_code=400, detail="Identificador guía debe ser nro_rtn:codigo_licencia")
        success = service.update_guia(parts[0], parts[1], {'activo': nuevo_estado}) is not None
    elif tipo == 'comercio':
        success = service.update_comercio(identificador, {'activo': nuevo_estado}) is not None
    elif tipo == 'institucion':
        success = service.update_institucion(identificador, {'activo': nuevo_estado}) is not None
    else:
        raise HTTPException(status_code=400, detail="Tipo de actor no válido")
    
    if not success:
        raise HTTPException(status_code=404, detail="Actor no encontrado")
    
    return {"success": True, "message": f"Actor {'activado' if nuevo_estado else 'desactivado'} correctamente"}
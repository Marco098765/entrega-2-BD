# backend/app/routers/auth.py
# Endpoints de autenticación (login, logout, cambio de contraseña)

from fastapi import APIRouter, Depends, HTTPException, Request, Form
from fastapi.responses import RedirectResponse, HTMLResponse
from pydantic import BaseModel, Field
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.db import get_db
from app.services.auth_service import hash_password, verify_password


router = APIRouter(prefix="/api/auth", tags=["auth"])


class LoginRequest(BaseModel):
    """Esquema para petición de login."""
    identificador: str = Field(..., min_length=1, description="Identificador único (Cédula, RTN:Licencia, RIF)")
    password: str = Field(..., min_length=1, description="Contraseña")


class ChangePasswordRequest(BaseModel):
    """Esquema para petición de cambio de contraseña."""
    current_password: str = Field(..., min_length=1, description="Contraseña actual")
    new_password: str = Field(..., min_length=8, description="Nueva contraseña (mínimo 8 caracteres)")


class LoginResponse(BaseModel):
    """Esquema de respuesta de login exitoso."""
    success: bool
    rol: str
    identificador: str
    message: str


class RegisterResponse(BaseModel):
    """Esquema de respuesta de registro exitoso."""
    success: bool
    message: str
    redirect_url: str = "/login"


@router.post("/register", response_model=RegisterResponse)
async def register(
    request: Request,
    db: connection = Depends(get_db)
):
    """
    Registra un nuevo usuario (visitante, guia, comercio o institucion).
    Recibe los datos del formulario, hashea la contraseña e inserta en la tabla correspondiente.
    """
    # Obtener datos JSON del body
    try:
        data = await request.json()
    except Exception:
        raise HTTPException(status_code=400, detail="Datos de solicitud inválidos")
    
    tipo = data.get("tipo")
    password = data.get("password")
    password_confirm = data.get("password_confirm")
    
    # Validaciones básicas
    if not tipo:
        raise HTTPException(status_code=400, detail="Tipo de cuenta requerido")
    
    if tipo not in ["visitante", "guia", "comercio", "institucion"]:
        raise HTTPException(status_code=400, detail="Tipo de cuenta no válido")
    
    if not password:
        raise HTTPException(status_code=400, detail="Contraseña requerida")
    
    if len(password) < 8:
        raise HTTPException(status_code=400, detail="La contraseña debe tener al menos 8 caracteres")
    
    if password != password_confirm:
        raise HTTPException(status_code=400, detail="Las contraseñas no coinciden")
    
    # Hashear contraseña
    password_hash = hash_password(password)
    
    with db.cursor(cursor_factory=RealDictCursor) as cur:
        try:
            if tipo == "visitante":
                # Validar campos requeridos
                required = ["tipo_documento", "numero_documento", "nombres", "apellidos", 
                           "pais_origen", "idioma_nativo", "telefono_emergencia", "grupo_sanguineo"]
                for field in required:
                    if not data.get(field):
                        raise HTTPException(status_code=400, detail=f"Campo requerido: {field}")
                
                # Verificar si ya existe
                cur.execute("""
                    SELECT 1 FROM visitante 
                    WHERE tipo_documento = %s AND numero_documento = %s
                """, (data["tipo_documento"], data["numero_documento"]))
                if cur.fetchone():
                    raise HTTPException(status_code=409, detail="Ya existe un visitante con ese documento")
                
                # Insertar en cuenta
                cur.execute("""
                    INSERT INTO cuenta (contrasena, tipo_miembro)
                    VALUES (%s, 'VISITANTE')
                    RETURNING id_cuenta
                """, (password_hash,))
                cuenta = cur.fetchone()
                id_cuenta = cuenta["id_cuenta"]
                
                # Insertar en visitante
                cur.execute("""
                    INSERT INTO visitante (
                        tipo_documento, numero_documento, nombres, apellidos,
                        pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo,
                        password_hash, activo, id_cuenta
                    ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, TRUE, %s)
                """, (
                    data["tipo_documento"], data["numero_documento"], data["nombres"], data["apellidos"],
                    data["pais_origen"], data["idioma_nativo"], data["telefono_emergencia"], data["grupo_sanguineo"],
                    password_hash, id_cuenta
                ))
                
            elif tipo == "guia":
                # Validar campos requeridos
                required = ["nro_rtn", "codigo_licencia", "acreditacion_oficial", 
                           "anios_trayectoria", "tarifa_horaria", "zona_geografica_asignada"]
                for field in required:
                    if not data.get(field) and data.get(field) != 0:
                        raise HTTPException(status_code=400, detail=f"Campo requerido: {field}")
                
                # Verificar si ya existe
                cur.execute("""
                    SELECT 1 FROM guia 
                    WHERE nro_rtn = %s AND codigo_licencia = %s
                """, (data["nro_rtn"], data["codigo_licencia"]))
                if cur.fetchone():
                    raise HTTPException(status_code=409, detail="Ya existe un guía con ese RTN y licencia")
                
                # Insertar en cuenta
                cur.execute("""
                    INSERT INTO cuenta (contrasena, tipo_miembro)
                    VALUES (%s, 'GUIA')
                    RETURNING id_cuenta
                """, (password_hash,))
                cuenta = cur.fetchone()
                id_cuenta = cuenta["id_cuenta"]
                
                # Insertar en prestador
                cur.execute("""
                    INSERT INTO prestador (tipo_miembro) VALUES ('GUIA')
                    RETURNING id_prestador
                """)
                prestador = cur.fetchone()
                id_prestador = prestador["id_prestador"]
                
                # Insertar en guia
                cur.execute("""
                    INSERT INTO guia (
                        nro_rtn, codigo_licencia, acreditacion_oficial,
                        anios_trayectoria, tarifa_horaria, zona_geografica_asignada,
                        password_hash, activo, id_cuenta, id_prestador
                    ) VALUES (%s, %s, %s, %s, %s, %s, %s, TRUE, %s, %s)
                """, (
                    data["nro_rtn"], data["codigo_licencia"], data["acreditacion_oficial"],
                    data["anios_trayectoria"], data["tarifa_horaria"], data["zona_geografica_asignada"],
                    password_hash, id_cuenta, id_prestador
                ))
                
            elif tipo == "comercio":
                # Validar campos requeridos
                required = ["rif", "razon_social", "categoria_comercial", "aforo",
                           "nro_permiso_sanitario", "cuenta_bancaria", "latitud", "longitud",
                           "elevacion", "nombre_parroquia", "nombre_municipio", "nombre_estado"]
                for field in required:
                    if not data.get(field) and data.get(field) != 0:
                        raise HTTPException(status_code=400, detail=f"Campo requerido: {field}")
                
                # Verificar si ya existe
                cur.execute("""
                    SELECT 1 FROM comercio WHERE rif = %s
                """, (data["rif"],))
                if cur.fetchone():
                    raise HTTPException(status_code=409, detail="Ya existe un comercio con ese RIF")
                
                # Verificar que la parroquia existe
                cur.execute("""
                    SELECT 1 FROM parroquia 
                    WHERE nombre_parroquia = %s AND nombre_municipio = %s AND nombre_estado = %s
                """, (data["nombre_parroquia"], data["nombre_municipio"], data["nombre_estado"]))
                if not cur.fetchone():
                    raise HTTPException(status_code=400, detail="La parroquia, municipio y estado no existen")
                
                # Insertar en cuenta
                cur.execute("""
                    INSERT INTO cuenta (contrasena, tipo_miembro)
                    VALUES (%s, 'COMERCIO')
                    RETURNING id_cuenta
                """, (password_hash,))
                cuenta = cur.fetchone()
                id_cuenta = cuenta["id_cuenta"]
                
                # Insertar en prestador
                cur.execute("""
                    INSERT INTO prestador (tipo_miembro) VALUES ('COMERCIO')
                    RETURNING id_prestador
                """)
                prestador = cur.fetchone()
                id_prestador = prestador["id_prestador"]
                
                # Insertar en comercio
                cur.execute("""
                    INSERT INTO comercio (
                        rif, razon_social, categoria_comercial, aforo,
                        nro_permiso_sanitario, cuenta_bancaria,
                        latitud, longitud, elevacion,
                        nombre_parroquia, nombre_municipio, nombre_estado,
                        password_hash, activo, id_cuenta, id_prestador
                    ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, TRUE, %s, %s)
                """, (
                    data["rif"], data["razon_social"], data["categoria_comercial"], data["aforo"],
                    data["nro_permiso_sanitario"], data["cuenta_bancaria"],
                    data["latitud"], data["longitud"], data["elevacion"],
                    data["nombre_parroquia"], data["nombre_municipio"], data["nombre_estado"],
                    password_hash, id_cuenta, id_prestador
                ))
                
            elif tipo == "institucion":
                # Validar campos requeridos
                required = ["rif_institucional", "denominacion_oficial", "nivel_territorial",
                           "funcionario_enlace", "decreto_adscripcion"]
                for field in required:
                    if not data.get(field):
                        raise HTTPException(status_code=400, detail=f"Campo requerido: {field}")
                
                # Verificar si ya existe
                cur.execute("""
                    SELECT 1 FROM institucion WHERE rif_institucional = %s
                """, (data["rif_institucional"],))
                if cur.fetchone():
                    raise HTTPException(status_code=409, detail="Ya existe una institución con ese RIF")
                
                # Insertar en cuenta
                cur.execute("""
                    INSERT INTO cuenta (contrasena, tipo_miembro)
                    VALUES (%s, 'INSTITUCION')
                    RETURNING id_cuenta
                """, (password_hash,))
                cuenta = cur.fetchone()
                id_cuenta = cuenta["id_cuenta"]
                
                # Insertar en institucion
                cur.execute("""
                    INSERT INTO institucion (
                        rif_institucional, denominacion_oficial, nivel_territorial,
                        funcionario_enlace, decreto_adscripcion, password_hash, activo, id_cuenta
                    ) VALUES (%s, %s, %s, %s, %s, %s, TRUE, %s)
                """, (
                    data["rif_institucional"], data["denominacion_oficial"], data["nivel_territorial"],
                    data["funcionario_enlace"], data["decreto_adscripcion"],
                    password_hash, id_cuenta
                ))
            
            db.commit()
            
            return RegisterResponse(
                success=True,
                message="Cuenta creada exitosamente",
                redirect_url="/login"
            )
            
        except HTTPException:
            db.rollback()
            raise
        except Exception as e:
            db.rollback()
            # Detectar errores de restricción única
            error_msg = str(e)
            if "duplicate key" in error_msg.lower() or "unique constraint" in error_msg.lower():
                raise HTTPException(status_code=409, detail="Ya existe un registro con esos datos")
            raise HTTPException(status_code=500, detail=f"Error al crear la cuenta: {error_msg}")


@router.post("/login", response_model=LoginResponse)
async def login(
    request: Request,
    identificador: str = Form(...),
    password: str = Form(...),
    db: connection = Depends(get_db)
):
    """
    Inicia sesión validando credenciales contra la vista unificada vista_actores_login.
    Crea una sesión con el identificador, rol y datos específicos del actor.
    """
    with db.cursor(cursor_factory=RealDictCursor) as cur:
        # Buscar actor en la vista unificada
        cur.execute("""
            SELECT identificador, password_hash, rol, activo
            FROM vista_actores_login
            WHERE identificador = %s
        """, (identificador,))
        actor = cur.fetchone()
        
        if not actor:
            raise HTTPException(status_code=401, detail="Credenciales inválidas")
        
        if not actor["activo"]:
            raise HTTPException(status_code=401, detail="Usuario inactivo")
        
        # Verificar contraseña
        if not verify_password(password, actor["password_hash"]):
            raise HTTPException(status_code=401, detail="Credenciales inválidas")
        
        # Guardar en sesión
        request.session["identificador"] = actor["identificador"]
        request.session["rol"] = actor["rol"]
        
        # Para visitantes, también guardar visitante_id (id_cuenta) y tipo/numero documento
        if actor["rol"] == "visitante":
            # identificador = "tipo_documento:numero_documento"
            tipo_doc, num_doc = actor["identificador"].split(":", 1)
            request.session["visitante_tipo_documento"] = tipo_doc
            request.session["visitante_numero_documento"] = num_doc
            
            # Obtener id_cuenta del visitante (es el visitante_id para gamificación)
            cur.execute("""
                SELECT id_cuenta FROM visitante
                WHERE tipo_documento = %s AND numero_documento = %s
            """, (tipo_doc, num_doc))
            visitante_row = cur.fetchone()
            if visitante_row:
                request.session["visitante_id"] = visitante_row["id_cuenta"]
        
        return LoginResponse(
            success=True,
            rol=actor["rol"],
            identificador=actor["identificador"],
            message="Login exitoso"
        )


@router.post("/logout")
async def logout(request: Request):
    """
    Cierra la sesión actual.
    """
    request.session.clear()
    return {"success": True, "message": "Sesión cerrada"}


@router.post("/cambiar-password")
async def cambiar_password(
    request: Request,
    current_password: str = Form(...),
    new_password: str = Form(...),
    db: connection = Depends(get_db)
):
    """
    Cambia la contraseña del actor autenticado.
    Valida la contraseña actual y actualiza el hash en la tabla correspondiente.
    """
    # Verificar sesión
    identificador = request.session.get("identificador")
    rol = request.session.get("rol")
    
    if not identificador or not rol:
        raise HTTPException(status_code=401, detail="No autenticado")
    
    with db.cursor(cursor_factory=RealDictCursor) as cur:
        # Verificar contraseña actual
        cur.execute("""
            SELECT password_hash FROM vista_actores_login
            WHERE identificador = %s AND rol = %s
        """, (identificador, rol))
        actor = cur.fetchone()
        
        if not actor:
            raise HTTPException(status_code=404, detail="Actor no encontrado")
        
        if not verify_password(current_password, actor["password_hash"]):
            raise HTTPException(status_code=401, detail="Contraseña actual incorrecta")
        
        # Actualizar hash en la tabla correspondiente
        new_hash = hash_password(new_password)
        
        if rol == "visitante":
            # identificador = tipo_documento:numero_documento
            tipo_doc, num_doc = identificador.split(":", 1)
            cur.execute("""
                UPDATE visitante SET password_hash = %s
                WHERE tipo_documento = %s AND numero_documento = %s
            """, (new_hash, tipo_doc, num_doc))
        elif rol == "guia":
            # identificador = nro_rtn:codigo_licencia
            rtn, licencia = identificador.split(":", 1)
            cur.execute("""
                UPDATE guia SET password_hash = %s
                WHERE nro_rtn = %s AND codigo_licencia = %s
            """, (new_hash, rtn, licencia))
        elif rol == "comercio":
            # identificador = rif
            cur.execute("""
                UPDATE comercio SET password_hash = %s
                WHERE rif = %s
            """, (new_hash, identificador))
        elif rol == "institucion":
            # identificador = rif_institucional
            cur.execute("""
                UPDATE institucion SET password_hash = %s
                WHERE rif_institucional = %s
            """, (new_hash, identificador))
        else:
            raise HTTPException(status_code=400, detail="Rol no válido")
        
        db.commit()
        
        return {"success": True, "message": "Contraseña actualizada correctamente"}


@router.get("/me")
async def get_current_user(request: Request):
    """
    Obtiene información del usuario autenticado actual.
    """
    identificador = request.session.get("identificador")
    rol = request.session.get("rol")
    
    if not identificador or not rol:
        raise HTTPException(status_code=401, detail="No autenticado")
    
    return {
        "identificador": identificador,
        "rol": rol,
        "authenticated": True
    }
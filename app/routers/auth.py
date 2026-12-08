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
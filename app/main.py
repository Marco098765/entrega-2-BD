# backend/app/main.py
# Aplicación principal FastAPI

from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates
from starlette.middleware.sessions import SessionMiddleware

from app.db import init_db_pool, close_db_pool
from app.routers import hitos, paradas, rutas, incidencias, evaluaciones, experiencias, credenciales, auth, actores, reportes, gamificacion, recomendaciones, wallet
from app.config import SECRET_KEY


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Eventos de inicio y apagado de la aplicación."""
    # Startup
    init_db_pool()
    yield
    # Shutdown
    close_db_pool()


app = FastAPI(
    title="RutasVenezuela API",
    description="API para gestión de hitos, rutas y turismo en Venezuela",
    version="0.1.0",
    lifespan=lifespan
)

# CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # En producción: restringir a dominios específicos
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Session Middleware (para autenticación por cookies)
app.add_middleware(
    SessionMiddleware,
    secret_key=SECRET_KEY,
    max_age=3600,  # 1 hora
    same_site="lax",
    https_only=False,  # True en producción con HTTPS
)

# Routers
app.include_router(hitos.router)
app.include_router(paradas.router)
app.include_router(rutas.router)
app.include_router(incidencias.router)
app.include_router(evaluaciones.router)
app.include_router(experiencias.router)
app.include_router(credenciales.router)
app.include_router(auth.router)
app.include_router(actores.router)
app.include_router(reportes.router)
app.include_router(gamificacion.router)
app.include_router(recomendaciones.router)
app.include_router(wallet.router)

# Templates (para servir frontend Jinja2)
templates = Jinja2Templates(directory="frontend/templates")

# Static files
app.mount("/static", StaticFiles(directory="frontend/static"), name="static")


# ============================================================
# RUTAS FRONTEND (Jinja2)
# ============================================================

@app.get("/", response_class=HTMLResponse, tags=["frontend"])
def frontend_root(request: Request):
    """Página principal - redirige a listado de hitos."""
    from fastapi.responses import RedirectResponse
    return RedirectResponse(url="/hitos")


@app.get("/hitos", response_class=HTMLResponse, tags=["frontend"])
def hitos_list(request: Request):
    """Listado de hitos con DataTables."""
    return templates.TemplateResponse("hitos/list.html", {"request": request})


@app.get("/hitos/crear", response_class=HTMLResponse, tags=["frontend"])
def hito_create(request: Request):
    """Formulario para crear nuevo hito."""
    return templates.TemplateResponse("hitos/form.html", {"request": request, "hito": None, "modo": "crear"})


@app.get("/hitos/editar/{nombre_hito}/{nombre_parroquia}/{nombre_municipio}/{nombre_estado}", response_class=HTMLResponse, tags=["frontend"])
def hito_edit(request: Request, nombre_hito: str, nombre_parroquia: str, nombre_municipio: str, nombre_estado: str):
    """Formulario para editar hito existente."""
    return templates.TemplateResponse("hitos/form.html", {
        "request": request,
        "hito": {
            "nombre_hito": nombre_hito,
            "nombre_parroquia": nombre_parroquia,
            "nombre_municipio": nombre_municipio,
            "nombre_estado": nombre_estado
        },
        "modo": "editar"
    })


# ============================================================
# ENDPOINTS AUXILIARES PARA FRONTEND
# ============================================================

@app.get("/api/estados", tags=["frontend-api"])
def api_estados():
    """Lista de estados para filtros."""
    import psycopg2
    from app.db import get_db_connection
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT nombre_estado FROM estado ORDER BY nombre_estado")
            return [{"nombre_estado": row[0]} for row in cur.fetchall()]


@app.get("/api/municipios", tags=["frontend-api"])
def api_municipios(estado: str):
    """Lista de municipios por estado."""
    import psycopg2
    from app.db import get_db_connection
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("SELECT nombre_municipio FROM municipio WHERE nombre_estado = %s ORDER BY nombre_municipio", (estado,))
            return [{"nombre_municipio": row[0]} for row in cur.fetchall()]


@app.get("/api/parroquias", tags=["frontend-api"])
def api_parroquias(estado: str, municipio: str):
    """Lista de parroquias por estado y municipio."""
    import psycopg2
    from app.db import get_db_connection
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT nombre_parroquia FROM parroquia 
                WHERE nombre_estado = %s AND nombre_municipio = %s 
                ORDER BY nombre_parroquia
            """, (estado, municipio))
            return [{"nombre_parroquia": row[0]} for row in cur.fetchall()]


@app.get("/health", tags=["health"])
def health_check():
    """Endpoint de salud para monitoring."""
    return {"status": "ok"}


# ============================================================
# RUTAS FRONTEND (Jinja2) - Rutas Turísticas (Módulo 003)
# ============================================================

@app.get("/rutas", response_class=HTMLResponse, tags=["frontend"])
def rutas_list(request: Request):
    """Listado de rutas con DataTables."""
    return templates.TemplateResponse("rutas/list.html", {"request": request})


@app.get("/rutas/crear", response_class=HTMLResponse, tags=["frontend"])
def ruta_create(request: Request):
    """Formulario para crear nueva ruta."""
    return templates.TemplateResponse("rutas/form.html", {"request": request, "ruta": None, "modo": "crear"})


@app.get("/rutas/editar/{ruta_id}", response_class=HTMLResponse, tags=["frontend"])
def ruta_edit(request: Request, ruta_id: int):
    """Formulario para editar ruta existente."""
    return templates.TemplateResponse("rutas/form.html", {
        "request": request,
        "ruta": {"id": ruta_id},
        "modo": "editar"
    })


@app.get("/rutas/{ruta_id}", response_class=HTMLResponse, tags=["frontend"])
def ruta_detalle(request: Request, ruta_id: int):
    """Ficha de detalle de una ruta."""
    return templates.TemplateResponse("rutas/detalle.html", {
        "request": request,
        "ruta": {"id": ruta_id}
    })


# ============================================================
# RUTAS FRONTEND (Jinja2) - Incidencias (Módulo 004)
# ============================================================

@app.get("/incidencias", response_class=HTMLResponse, tags=["frontend"])
def incidencias_list(request: Request):
    """Listado de incidencias con DataTables."""
    return templates.TemplateResponse("incidencias/list.html", {"request": request})


@app.get("/incidencias/nueva", response_class=HTMLResponse, tags=["frontend"])
def incidencia_create(request: Request):
    """Formulario para crear nueva incidencia."""
    import psycopg2
    from app.db import get_db_connection
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            # Obtener hitos
            cur.execute("""
                SELECT id, nombre_hito, nombre_parroquia, nombre_municipio 
                FROM hito WHERE activo = TRUE ORDER BY nombre_hito
            """)
            hitos = [{"id": r[0], "nombre_hito": r[1], "nombre_parroquia": r[2], "nombre_municipio": r[3]} for r in cur.fetchall()]
            
            # Obtener tramos de vía
            cur.execute("""
                SELECT id, nombre_via, nro_tramo 
                FROM tramo_via WHERE estado = 'activo' ORDER BY nombre_via, nro_tramo
            """)
            tramos = [{"id": r[0], "nombre_via": r[1], "nro_tramo": r[2]} for r in cur.fetchall()]
    
    return templates.TemplateResponse("incidencias/form.html", {
        "request": request, 
        "incidencia": None, 
        "modo": "crear",
        "hitos": hitos,
        "tramos": tramos
    })


@app.get("/incidencias/{numero_reporte}", response_class=HTMLResponse, tags=["frontend"])
def incidencia_detalle(request: Request, numero_reporte: int):
    """Ficha de detalle de una incidencia."""
    return templates.TemplateResponse("incidencias/form.html", {
        "request": request,
        "incidencia": {"numero_reporte": numero_reporte},
        "modo": "ver"
    })


@app.get("/incidencias/panel", response_class=HTMLResponse, tags=["frontend"])
def incidencias_panel(request: Request):
    """Panel institucional de gestión de incidencias."""
    return templates.TemplateResponse("incidencias/panel.html", {"request": request})


# ============================================================
# RUTAS FRONTEND (Jinja2) - Experiencias Promocionales (Módulo 006)
# ============================================================

@app.get("/experiencias", response_class=HTMLResponse, tags=["frontend"])
def experiencias_list(request: Request):
    """Listado de experiencias promocionales con DataTables."""
    return templates.TemplateResponse("experiencias/list.html", {"request": request})


@app.get("/experiencias/crear", response_class=HTMLResponse, tags=["frontend"])
def experiencia_create(request: Request):
    """Formulario para crear nueva experiencia promocional."""
    return templates.TemplateResponse("experiencias/form.html", {"request": request, "experiencia": None, "modo": "crear"})


@app.get("/experiencias/editar/{titulo}/{fecha_activacion}", response_class=HTMLResponse, tags=["frontend"])
def experiencia_edit(request: Request, titulo: str, fecha_activacion: str):
    """Formulario para editar experiencia existente."""
    return templates.TemplateResponse("experiencias/form.html", {
        "request": request,
        "experiencia": {
            "titulo": titulo,
            "fecha_activacion": fecha_activacion
        },
        "modo": "editar"
    })


# ============================================================
# RUTAS FRONTEND (Jinja2) - Credenciales Digitales (Módulo 007)
# ============================================================

@app.get("/credenciales", response_class=HTMLResponse, tags=["frontend"])
def credenciales_list(request: Request):
    """Listado de credenciales digitales con DataTables."""
    return templates.TemplateResponse("credenciales/list.html", {"request": request})


@app.get("/credenciales/crear", response_class=HTMLResponse, tags=["frontend"])
def credencial_create(request: Request):
    """Formulario para crear nueva credencial digital."""
    return templates.TemplateResponse("credenciales/form.html", {"request": request, "credencial": None, "modo": "crear"})


@app.get("/credenciales/editar/{credencial_id}", response_class=HTMLResponse, tags=["frontend"])
def credencial_edit(request: Request, credencial_id: int):
    """Formulario para editar credencial existente."""
    return templates.TemplateResponse("credenciales/form.html", {
        "request": request,
        "credencial": {"id": credencial_id},
        "modo": "editar"
    })


@app.get("/credenciales/validador", response_class=HTMLResponse, tags=["frontend"])
def credencial_validador(request: Request):
    """Validador público de credenciales (escaneo QR)."""
    return templates.TemplateResponse("credenciales/validador.html", {"request": request})


# ============================================================
# RUTAS FRONTEND (Jinja2) - Autenticación (Módulo 007/008)
# ============================================================

@app.get("/login", response_class=HTMLResponse, tags=["frontend"])
def login_page(request: Request):
    """Página de inicio de sesión."""
    return templates.TemplateResponse("auth/login.html", {"request": request})


# ============================================================
# RUTAS FRONTEND (Jinja2) - Actores (Módulo 007/008)
# ============================================================

@app.get("/actores", response_class=HTMLResponse, tags=["frontend"])
def actores_list(request: Request):
    """Listado de actores con DataTables."""
    return templates.TemplateResponse("actores/list.html", {"request": request})


@app.get("/actores/crear/{tipo}", response_class=HTMLResponse, tags=["frontend"])
def actor_create(request: Request, tipo: str):
    """Formulario para crear nuevo actor."""
    if tipo not in ['visitante', 'guia', 'comercio', 'institucion']:
        from fastapi.responses import RedirectResponse
        return RedirectResponse(url="/actores")
    return templates.TemplateResponse("actores/form.html", {"request": request, "actor": None, "modo": "crear", "tipo": tipo})


@app.get("/actores/editar/{tipo}/{identificador}", response_class=HTMLResponse, tags=["frontend"])
def actor_edit(request: Request, tipo: str, identificador: str):
    """Formulario para editar actor existente."""
    if tipo not in ['visitante', 'guia', 'comercio', 'institucion']:
        from fastapi.responses import RedirectResponse
        return RedirectResponse(url="/actores")
    return templates.TemplateResponse("actores/form.html", {
        "request": request,
        "actor": {"identificador": identificador},
        "modo": "editar",
        "tipo": tipo
    })


# ============================================================
# RUTAS FRONTEND (Jinja2) - Reportes Estratégicos (Módulo 009)
# ============================================================

@app.get("/reportes/afluencia", response_class=HTMLResponse, tags=["frontend"])
def reporte_afluencia(request: Request):
    """Vista del reporte de afluencia y demanda."""
    return templates.TemplateResponse("reportes/afluencia.html", {"request": request})


@app.get("/reportes/incidencias", response_class=HTMLResponse, tags=["frontend"])
def reporte_incidencias(request: Request):
    """Vista del reporte de incidencias y tiempos de respuesta."""
    return templates.TemplateResponse("reportes/incidencias.html", {"request": request})


@app.get("/reportes/calidad", response_class=HTMLResponse, tags=["frontend"])
def reporte_calidad(request: Request):
    """Vista del reporte de calidad turística."""
    return templates.TemplateResponse("reportes/calidad.html", {"request": request})


# ============================================================
# RUTAS FRONTEND (Jinja2) - Valor Agregado (Módulo 010)
# ============================================================

@app.get("/perfil", response_class=HTMLResponse, tags=["frontend"])
def gamificacion_perfil(request: Request):
    """Vista del perfil de gamificación del visitante."""
    return templates.TemplateResponse("gamificacion/perfil.html", {"request": request})


@app.get("/mis-recomendaciones", response_class=HTMLResponse, tags=["frontend"])
def recomendaciones_list(request: Request):
    """Vista de rutas recomendadas para el visitante."""
    return templates.TemplateResponse("recomendaciones/list.html", {"request": request})


@app.get("/mi-wallet", response_class=HTMLResponse, tags=["frontend"])
def wallet_list(request: Request):
    """Vista de la wallet digital del visitante."""
    return templates.TemplateResponse("wallet/list.html", {"request": request})
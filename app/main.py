# backend/app/main.py
# Aplicación principal FastAPI

from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from fastapi.templating import Jinja2Templates

from app.db import init_db_pool, close_db_pool
from app.routers import hitos, paradas, rutas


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

# Routers
app.include_router(hitos.router)
app.include_router(paradas.router)
app.include_router(rutas.router)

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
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
    return templates.TemplateResponse(request=request, name="hitos/list.html")


@app.get("/hitos/crear", response_class=HTMLResponse, tags=["frontend"])
def hito_create(request: Request):
    """Formulario para crear nuevo hito."""
    return templates.TemplateResponse(request=request, name="hitos/form.html", context={"hito": None, "modo": "crear"})


@app.get("/hitos/editar/{nombre_hito}/{nombre_parroquia}/{nombre_municipio}/{nombre_estado}", response_class=HTMLResponse, tags=["frontend"])
def hito_edit(request: Request, nombre_hito: str, nombre_parroquia: str, nombre_municipio: str, nombre_estado: str):
    """Formulario para editar hito existente."""
    return templates.TemplateResponse(request=request, name="hitos/form.html", context={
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
def api_parroquias(estado: str = None, municipio: str = None):
    """Lista de parroquias por estado y municipio (filtros opcionales)."""
    import psycopg2
    from app.db import get_db_connection
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            if estado and municipio:
                cur.execute("""
                    SELECT nombre_parroquia, nombre_municipio, nombre_estado FROM parroquia 
                    WHERE nombre_estado = %s AND nombre_municipio = %s 
                    ORDER BY nombre_parroquia
                """, (estado, municipio))
            elif estado:
                cur.execute("""
                    SELECT nombre_parroquia, nombre_municipio, nombre_estado FROM parroquia 
                    WHERE nombre_estado = %s 
                    ORDER BY nombre_municipio, nombre_parroquia
                """, (estado,))
            else:
                cur.execute("""
                    SELECT nombre_parroquia, nombre_municipio, nombre_estado FROM parroquia 
                    ORDER BY nombre_estado, nombre_municipio, nombre_parroquia
                """)
            return [
                {"nombre_parroquia": row[0], "nombre_municipio": row[1], "nombre_estado": row[2]}
                for row in cur.fetchall()
            ]


@app.get("/api/vias", tags=["frontend-api"])
def api_vias(estado: str = None, municipio: str = None, solo_activas: bool = True):
    """
    Lista de tramos de vía para selección en formulario de paradas.
    Retorna tramos con ID sintético, nombre de vía y número de tramo.
    """
    import psycopg2
    from app.db import get_db_connection
    with get_db_connection() as conn:
        with conn.cursor() as cur:
            # Construir query con filtros opcionales
            where_clauses = []
            params = []
            
            if solo_activas:
                where_clauses.append("v.estado_operativo = 'operativa'")
            
            if estado:
                where_clauses.append("v.nombre_estado = %s")
                params.append(estado)
            
            if municipio:
                where_clauses.append("v.nombre_municipio = %s")
                params.append(municipio)
            
            where_sql = " AND ".join(where_clauses) if where_clauses else "1=1"
            
            # Generar ID sintético usando ROW_NUMBER()
            cur.execute(f"""
                SELECT 
                    ROW_NUMBER() OVER (ORDER BY v.nombre_via, tv.nro_tramo) as id,
                    v.nombre_via,
                    tv.nro_tramo,
                    tv.nombre_municipio_via as municipio,
                    v.nombre_estado as estado,
                    tv.condicion_terreno,
                    tv.longitud_m
                FROM tramo_via tv
                JOIN via v ON v.nombre_via = tv.nombre_via 
                    AND v.nombre_municipio = tv.nombre_municipio_via 
                    AND v.nombre_estado = tv.nombre_estado_via
                WHERE {where_sql}
                ORDER BY v.nombre_via, tv.nro_tramo
            """, params)
            
            rows = cur.fetchall()
            return [
                {
                    "id": row[0],
                    "nombre_via": row[1],
                    "nro_tramo": row[2],
                    "municipio": row[3],
                    "estado": row[4],
                    "condicion_terreno": row[5],
                    "longitud_m": float(row[6]) if row[6] else 0
                }
                for row in rows
            ]


@app.get("/health", tags=["health"])
def health_check():
    """Endpoint de salud para monitoring."""
    return {"status": "ok"}


# ============================================================
# RUTAS FRONTEND (Jinja2) - Paradas de Transporte (Módulo 002)
# ============================================================

@app.get("/paradas", response_class=HTMLResponse, tags=["frontend"])
def paradas_list(request: Request):
    """Listado de paradas con DataTables."""
    return templates.TemplateResponse(request=request, name="paradas/list.html")


@app.get("/paradas/crear", response_class=HTMLResponse, tags=["frontend"])
def parada_create(request: Request):
    """Formulario para crear nueva parada."""
    return templates.TemplateResponse(request=request, name="paradas/form.html", context={"parada": None, "modo": "crear"})


@app.get("/paradas/editar/{parada_id}", response_class=HTMLResponse, tags=["frontend"])
def parada_edit(request: Request, parada_id: int):
    """Formulario para editar parada existente."""
    return templates.TemplateResponse(request=request, name="paradas/form.html", context={
        "parada": {"id": parada_id},
        "modo": "editar"
    })


# ============================================================
# RUTAS FRONTEND (Jinja2) - Rutas Turísticas (Módulo 003)
# ============================================================

@app.get("/rutas", response_class=HTMLResponse, tags=["frontend"])
def rutas_list(request: Request):
    """Listado de rutas con DataTables."""
    return templates.TemplateResponse(request=request, name="rutas/list.html")


@app.get("/rutas/crear", response_class=HTMLResponse, tags=["frontend"])
def ruta_create(request: Request):
    """Formulario para crear nueva ruta."""
    return templates.TemplateResponse(request=request, name="rutas/form.html", context={"ruta": None, "modo": "crear"})


@app.get("/rutas/editar/{ruta_id}", response_class=HTMLResponse, tags=["frontend"])
def ruta_edit(request: Request, ruta_id: int):
    """Formulario para editar ruta existente."""
    return templates.TemplateResponse(request=request, name="rutas/form.html", context={
        "ruta": {"id": ruta_id},
        "modo": "editar"
    })


@app.get("/rutas/{ruta_id}", response_class=HTMLResponse, tags=["frontend"])
def ruta_detalle(request: Request, ruta_id: int):
    """Ficha de detalle de una ruta."""
    return templates.TemplateResponse(request=request, name="rutas/detalle.html", context={
        "ruta": {"id": ruta_id}
    })


# ============================================================
# RUTAS FRONTEND (Jinja2) - Incidencias (Módulo 004)
# ============================================================

@app.get("/incidencias", response_class=HTMLResponse, tags=["frontend"])
def incidencias_list(request: Request):
    """Listado de incidencias con DataTables."""
    return templates.TemplateResponse(request=request, name="incidencias/list.html")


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
    
    return templates.TemplateResponse(request=request, name="incidencias/form.html", context={
        "incidencia": None, 
        "modo": "crear",
        "hitos": hitos,
        "tramos": tramos
    })


@app.get("/incidencias/{numero_reporte}", response_class=HTMLResponse, tags=["frontend"])
def incidencia_detalle(request: Request, numero_reporte: int):
    """Ficha de detalle de una incidencia."""
    return templates.TemplateResponse(request=request, name="incidencias/form.html", context={
        "incidencia": {"numero_reporte": numero_reporte},
        "modo": "ver"
    })


@app.get("/incidencias/panel", response_class=HTMLResponse, tags=["frontend"])
def incidencias_panel(request: Request):
    """Panel institucional de gestión de incidencias."""
    return templates.TemplateResponse(request=request, name="incidencias/panel.html")


# ============================================================
# RUTAS FRONTEND (Jinja2) - Evaluaciones (Módulo 005)
# ============================================================

@app.get("/evaluaciones", response_class=HTMLResponse, tags=["frontend"])
def evaluaciones_list(request: Request):
    """Listado de evaluaciones con DataTables."""
    return templates.TemplateResponse(request=request, name="evaluaciones/list.html")


@app.get("/evaluaciones/crear", response_class=HTMLResponse, tags=["frontend"])
def evaluacion_create(request: Request):
    """Formulario para crear nueva evaluación."""
    return templates.TemplateResponse(request=request, name="evaluaciones/form.html", context={"evaluacion": None, "modo": "crear"})


# ============================================================
# RUTAS FRONTEND (Jinja2) - Experiencias Promocionales (Módulo 006)
# ============================================================

@app.get("/experiencias", response_class=HTMLResponse, tags=["frontend"])
def experiencias_list(request: Request):
    """Listado de experiencias promocionales con DataTables."""
    return templates.TemplateResponse(request=request, name="experiencias/list.html")


@app.get("/experiencias/crear", response_class=HTMLResponse, tags=["frontend"])
def experiencia_create(request: Request):
    """Formulario para crear nueva experiencia promocional."""
    return templates.TemplateResponse(request=request, name="experiencias/form.html", context={"experiencia": None, "modo": "crear"})


@app.get("/experiencias/editar/{titulo}/{fecha_activacion}", response_class=HTMLResponse, tags=["frontend"])
def experiencia_edit(request: Request, titulo: str, fecha_activacion: str):
    """Formulario para editar experiencia existente."""
    return templates.TemplateResponse(request=request, name="experiencias/form.html", context={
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
    return templates.TemplateResponse(request=request, name="credenciales/list.html")


@app.get("/credenciales/crear", response_class=HTMLResponse, tags=["frontend"])
def credencial_create(request: Request):
    """Formulario para crear nueva credencial digital."""
    return templates.TemplateResponse(request=request, name="credenciales/form.html", context={"credencial": None, "modo": "crear"})


@app.get("/credenciales/editar/{credencial_id}", response_class=HTMLResponse, tags=["frontend"])
def credencial_edit(request: Request, credencial_id: int):
    """Formulario para editar credencial existente."""
    return templates.TemplateResponse(request=request, name="credenciales/form.html", context={
        "credencial": {"id": credencial_id},
        "modo": "editar"
    })


@app.get("/credenciales/validador", response_class=HTMLResponse, tags=["frontend"])
def credencial_validador(request: Request):
    """Validador público de credenciales (escaneo QR)."""
    return templates.TemplateResponse(request=request, name="credenciales/validador.html")


# ============================================================
# RUTAS FRONTEND (Jinja2) - Autenticación (Módulo 007/008)
# ============================================================

@app.get("/login", response_class=HTMLResponse, tags=["frontend"])
def login_page(request: Request):
    """Página de inicio de sesión."""
    return templates.TemplateResponse(request=request, name="auth/login.html")


@app.get("/register", response_class=HTMLResponse, tags=["frontend"])
def register_page(request: Request):
    """Página de registro de nuevos usuarios."""
    return templates.TemplateResponse(request=request, name="auth/register.html")


# ============================================================
# RUTAS FRONTEND (Jinja2) - Actores (Módulo 007/008)
# ============================================================

@app.get("/actores", response_class=HTMLResponse, tags=["frontend"])
def actores_list(request: Request):
    """Listado de actores con DataTables."""
    return templates.TemplateResponse(request=request, name="actores/list.html")


@app.get("/actores/crear/{tipo}", response_class=HTMLResponse, tags=["frontend"])
def actor_create(request: Request, tipo: str):
    """Formulario para crear nuevo actor."""
    if tipo not in ['visitante', 'guia', 'comercio', 'institucion']:
        from fastapi.responses import RedirectResponse
        return RedirectResponse(url="/actores")
    return templates.TemplateResponse(request=request, name="actores/form.html", context={"actor": None, "modo": "crear", "tipo": tipo})


@app.get("/actores/editar/{tipo}/{identificador}", response_class=HTMLResponse, tags=["frontend"])
def actor_edit(request: Request, tipo: str, identificador: str):
    """Formulario para editar actor existente."""
    if tipo not in ['visitante', 'guia', 'comercio', 'institucion']:
        from fastapi.responses import RedirectResponse
        return RedirectResponse(url="/actores")
    return templates.TemplateResponse(request=request, name="actores/form.html", context={
        "actor": {"identificador": identificador},
        "modo": "editar",
        "tipo": tipo
    })


# ============================================================
# RUTAS FRONTEND (Jinja2) - Reportes Estratégicos (Módulo 009)
# ============================================================

@app.get("/reportes/afluencia", response_class=HTMLResponse, tags=["frontend"])
def reporte_afluencia(request: Request, fecha_inicio: str = None, fecha_fin: str = None):
    """Vista del reporte de afluencia y demanda."""
    from datetime import date
    from psycopg2.extensions import connection
    from app.services.reporte_service import ReporteService
    from app.db import get_db_connection
    
    # Valores por defecto: año actual
    if fecha_inicio is None:
        fecha_inicio = date(date.today().year, 1, 1)
    else:
        fecha_inicio = date.fromisoformat(fecha_inicio)
    if fecha_fin is None:
        fecha_fin = date(date.today().year, 12, 31)
    else:
        fecha_fin = date.fromisoformat(fecha_fin)
    
    # Validar rango
    if fecha_inicio > fecha_fin:
        fecha_inicio, fecha_fin = fecha_fin, fecha_inicio
    
    # Obtener datos del servicio
    with get_db_connection() as db:
        service = ReporteService(db)
        try:
            datos = service.get_afluencia(fecha_inicio, fecha_fin)
        except ValueError:
            datos = []
    
    return templates.TemplateResponse(request=request, name="reportes/afluencia.html", context={
        "datos": datos,
        "fecha_inicio": fecha_inicio,
        "fecha_fin": fecha_fin,
        "titulo": "Reporte de Afluencia y Demanda"
    })


@app.get("/reportes/incidencias", response_class=HTMLResponse, tags=["frontend"])
def reporte_incidencias(request: Request, fecha_inicio: str = None, fecha_fin: str = None):
    """Vista del reporte de incidencias y tiempos de respuesta."""
    from datetime import date
    from psycopg2.extensions import connection
    from app.services.reporte_service import ReporteService
    from app.db import get_db_connection
    
    if fecha_inicio is None:
        fecha_inicio = date(date.today().year, 1, 1)
    else:
        fecha_inicio = date.fromisoformat(fecha_inicio)
    if fecha_fin is None:
        fecha_fin = date(date.today().year, 12, 31)
    else:
        fecha_fin = date.fromisoformat(fecha_fin)
    
    if fecha_inicio > fecha_fin:
        fecha_inicio, fecha_fin = fecha_fin, fecha_inicio
    
    with get_db_connection() as db:
        service = ReporteService(db)
        try:
            datos = service.get_incidencias(fecha_inicio, fecha_fin)
        except ValueError:
            datos = []
    
    return templates.TemplateResponse(request=request, name="reportes/incidencias.html", context={
        "datos": datos,
        "fecha_inicio": fecha_inicio,
        "fecha_fin": fecha_fin,
        "titulo": "Reporte de Incidencias y Tiempos de Respuesta"
    })


@app.get("/reportes/calidad", response_class=HTMLResponse, tags=["frontend"])
def reporte_calidad(request: Request, prestador_id: str = None):
    """Vista del reporte de calidad turística."""
    from psycopg2.extensions import connection
    from app.services.reporte_service import ReporteService
    from app.db import get_db_connection
    
    with get_db_connection() as db:
        service = ReporteService(db)
        try:
            datos = service.get_calidad(prestador_id)
        except ValueError:
            datos = []
    
    return templates.TemplateResponse(request=request, name="reportes/calidad.html", context={
        "datos": datos,
        "prestador_id": prestador_id,
        "titulo": "Reporte de Calidad Turística"
    })


# ============================================================
# RUTAS FRONTEND (Jinja2) - Valor Agregado (Módulo 010)
# ============================================================

@app.get("/perfil", response_class=HTMLResponse, tags=["frontend"])
def gamificacion_perfil(request: Request):
    """Vista del perfil de gamificación del visitante."""
    return templates.TemplateResponse(request=request, name="gamificacion/perfil.html")


@app.get("/mis-recomendaciones", response_class=HTMLResponse, tags=["frontend"])
def recomendaciones_list(request: Request):
    """Vista de rutas recomendadas para el visitante."""
    return templates.TemplateResponse(request=request, name="recomendaciones/list.html")


@app.get("/mi-wallet", response_class=HTMLResponse, tags=["frontend"])
def wallet_list(request: Request):
    """Vista de la wallet digital del visitante."""
    return templates.TemplateResponse(request=request, name="wallet/list.html")
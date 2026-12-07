# app/routers/reportes.py
# Endpoints para reportes estratégicos (HTML y PDF)

from datetime import date
from typing import Optional
from fastapi import APIRouter, Depends, Query, Request, HTTPException
from fastapi.responses import HTMLResponse
from fastapi.templating import Jinja2Templates
from psycopg2.extensions import connection

from app.services.reporte_service import ReporteService
from app.utils.pdf import generar_pdf
from app.db import get_db

router = APIRouter(prefix="/reportes", tags=["reportes"])

# Templates para vistas HTML
templates = Jinja2Templates(directory="frontend/templates")


def get_reporte_service(db: connection = Depends(get_db)) -> ReporteService:
    """Dependency injection del servicio de reportes."""
    return ReporteService(db)


# ============================================================
# REPORTE 1: AFLUENCIA Y DEMANDA
# ============================================================

@router.get("/afluencia", response_class=HTMLResponse, summary="Vista HTML Reporte de Afluencia")
def reporte_afluencia_html(
    request: Request,
    fecha_inicio: Optional[date] = Query(None, description="Fecha inicio (YYYY-MM-DD)"),
    fecha_fin: Optional[date] = Query(None, description="Fecha fin (YYYY-MM-DD)"),
    service: ReporteService = Depends(get_reporte_service)
):
    """
    Muestra el reporte de afluencia y demanda por parroquia.
    Incluye filtros de fecha y tabla con nivel de demanda.
    """
    # Valores por defecto: año actual
    if fecha_inicio is None:
        fecha_inicio = date(date.today().year, 1, 1)
    if fecha_fin is None:
        fecha_fin = date(date.today().year, 12, 31)
    
    # Validar rango
    if fecha_inicio > fecha_fin:
        raise HTTPException(status_code=400, detail="La fecha de inicio no puede ser mayor a la fecha de fin")
    
    try:
        datos = service.get_afluencia(fecha_inicio, fecha_fin)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    
    return templates.TemplateResponse("reportes/afluencia.html", {
        "request": request,
        "datos": datos,
        "fecha_inicio": fecha_inicio,
        "fecha_fin": fecha_fin,
        "titulo": "Reporte de Afluencia y Demanda"
    })


@router.get("/afluencia/pdf", summary="Descargar Reporte de Afluencia en PDF")
def reporte_afluencia_pdf(
    fecha_inicio: Optional[date] = Query(None, description="Fecha inicio (YYYY-MM-DD)"),
    fecha_fin: Optional[date] = Query(None, description="Fecha fin (YYYY-MM-DD)"),
    service: ReporteService = Depends(get_reporte_service)
):
    """
    Genera y descarga el reporte de afluencia en PDF.
    """
    if fecha_inicio is None:
        fecha_inicio = date(date.today().year, 1, 1)
    if fecha_fin is None:
        fecha_fin = date(date.today().year, 12, 31)
    
    if fecha_inicio > fecha_fin:
        raise HTTPException(status_code=400, detail="La fecha de inicio no puede ser mayor a la fecha de fin")
    
    try:
        datos = service.get_afluencia(fecha_inicio, fecha_fin)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    
    context = {
        "datos": datos,
        "fecha_inicio": fecha_inicio,
        "fecha_fin": fecha_fin,
        "titulo": "Reporte de Afluencia y Demanda",
        "fecha_generacion": date.today()
    }
    
    filename = f"reporte_afluencia_{date.today().strftime('%Y%m%d')}.pdf"
    return generar_pdf("reportes/pdf_afluencia.html", context, filename)


# ============================================================
# REPORTE 2: INCIDENCIAS Y TIEMPOS DE RESPUESTA
# ============================================================

@router.get("/incidencias", response_class=HTMLResponse, summary="Vista HTML Reporte de Incidencias")
def reporte_incidencias_html(
    request: Request,
    fecha_inicio: Optional[date] = Query(None, description="Fecha inicio (YYYY-MM-DD)"),
    fecha_fin: Optional[date] = Query(None, description="Fecha fin (YYYY-MM-DD)"),
    service: ReporteService = Depends(get_reporte_service)
):
    """
    Muestra el reporte de incidencias agrupadas por severidad con tiempo promedio de resolución.
    """
    if fecha_inicio is None:
        fecha_inicio = date(date.today().year, 1, 1)
    if fecha_fin is None:
        fecha_fin = date(date.today().year, 12, 31)
    
    if fecha_inicio > fecha_fin:
        raise HTTPException(status_code=400, detail="La fecha de inicio no puede ser mayor a la fecha de fin")
    
    try:
        datos = service.get_incidencias(fecha_inicio, fecha_fin)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    
    return templates.TemplateResponse("reportes/incidencias.html", {
        "request": request,
        "datos": datos,
        "fecha_inicio": fecha_inicio,
        "fecha_fin": fecha_fin,
        "titulo": "Reporte de Incidencias y Tiempos de Respuesta"
    })


@router.get("/incidencias/pdf", summary="Descargar Reporte de Incidencias en PDF")
def reporte_incidencias_pdf(
    fecha_inicio: Optional[date] = Query(None, description="Fecha inicio (YYYY-MM-DD)"),
    fecha_fin: Optional[date] = Query(None, description="Fecha fin (YYYY-MM-DD)"),
    service: ReporteService = Depends(get_reporte_service)
):
    """
    Genera y descarga el reporte de incidencias en PDF.
    """
    if fecha_inicio is None:
        fecha_inicio = date(date.today().year, 1, 1)
    if fecha_fin is None:
        fecha_fin = date(date.today().year, 12, 31)
    
    if fecha_inicio > fecha_fin:
        raise HTTPException(status_code=400, detail="La fecha de inicio no puede ser mayor a la fecha de fin")
    
    try:
        datos = service.get_incidencias(fecha_inicio, fecha_fin)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    
    context = {
        "datos": datos,
        "fecha_inicio": fecha_inicio,
        "fecha_fin": fecha_fin,
        "titulo": "Reporte de Incidencias y Tiempos de Respuesta",
        "fecha_generacion": date.today()
    }
    
    filename = f"reporte_incidencias_{date.today().strftime('%Y%m%d')}.pdf"
    return generar_pdf("reportes/pdf_incidencias.html", context, filename)


# ============================================================
# REPORTE 3: CALIDAD TURÍSTICA
# ============================================================

@router.get("/calidad", response_class=HTMLResponse, summary="Vista HTML Reporte de Calidad")
def reporte_calidad_html(
    request: Request,
    prestador_id: Optional[str] = Query(None, description="ID del prestador (opcional)"),
    service: ReporteService = Depends(get_reporte_service)
):
    """
    Muestra el reporte de calidad turística con promedios y reseñas.
    """
    try:
        datos = service.get_calidad(prestador_id)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    
    return templates.TemplateResponse("reportes/calidad.html", {
        "request": request,
        "datos": datos,
        "prestador_id": prestador_id,
        "titulo": "Reporte de Calidad Turística"
    })


@router.get("/calidad/pdf", summary="Descargar Reporte de Calidad en PDF")
def reporte_calidad_pdf(
    prestador_id: Optional[str] = Query(None, description="ID del prestador (opcional)"),
    service: ReporteService = Depends(get_reporte_service)
):
    """
    Genera y descarga el reporte de calidad en PDF.
    """
    try:
        datos = service.get_calidad(prestador_id)
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))
    
    context = {
        "datos": datos,
        "prestador_id": prestador_id,
        "titulo": "Reporte de Calidad Turística",
        "fecha_generacion": date.today()
    }
    
    filename = f"reporte_calidad_{date.today().strftime('%Y%m%d')}.pdf"
    return generar_pdf("reportes/pdf_calidad.html", context, filename)

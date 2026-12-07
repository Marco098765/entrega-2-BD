# tests/test_reportes_api.py
# Tests de integración para endpoints de reportes (HTML y PDF)

import pytest
from datetime import date
from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


class TestReporteAfluenciaEndpoints:
    """Tests para endpoints del reporte de afluencia."""

    def test_afluencia_html_status_200(self):
        """GET /reportes/afluencia debe retornar 200 y text/html."""
        response = client.get("/reportes/afluencia")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]
        assert "Reporte de Afluencia" in response.text

    def test_afluencia_html_con_filtros(self):
        """GET /reportes/afluencia con parámetros de fecha."""
        response = client.get("/reportes/afluencia?fecha_inicio=2026-01-01&fecha_fin=2026-12-31")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]

    def test_afluencia_pdf_status_200(self):
        """GET /reportes/afluencia/pdf debe retornar 200 y application/pdf."""
        response = client.get("/reportes/afluencia/pdf")
        assert response.status_code == 200
        assert response.headers["content-type"] == "application/pdf"
        assert "attachment" in response.headers["content-disposition"]
        assert "reporte_afluencia" in response.headers["content-disposition"]

    def test_afluencia_pdf_con_filtros(self):
        """GET /reportes/afluencia/pdf con parámetros de fecha."""
        response = client.get("/reportes/afluencia/pdf?fecha_inicio=2026-01-01&fecha_fin=2026-12-31")
        assert response.status_code == 200
        assert response.headers["content-type"] == "application/pdf"

    def test_afluencia_fecha_invalida(self):
        """Fecha inicio > fecha fin debe retornar 400."""
        response = client.get("/reportes/afluencia?fecha_inicio=2026-12-31&fecha_fin=2026-01-01")
        assert response.status_code == 400


class TestReporteIncidenciasEndpoints:
    """Tests para endpoints del reporte de incidencias."""

    def test_incidencias_html_status_200(self):
        """GET /reportes/incidencias debe retornar 200 y text/html."""
        response = client.get("/reportes/incidencias")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]
        assert "Reporte de Incidencias" in response.text

    def test_incidencias_html_con_filtros(self):
        """GET /reportes/incidencias con parámetros de fecha."""
        response = client.get("/reportes/incidencias?fecha_inicio=2026-01-01&fecha_fin=2026-12-31")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]

    def test_incidencias_pdf_status_200(self):
        """GET /reportes/incidencias/pdf debe retornar 200 y application/pdf."""
        response = client.get("/reportes/incidencias/pdf")
        assert response.status_code == 200
        assert response.headers["content-type"] == "application/pdf"
        assert "attachment" in response.headers["content-disposition"]
        assert "reporte_incidencias" in response.headers["content-disposition"]

    def test_incidencias_pdf_con_filtros(self):
        """GET /reportes/incidencias/pdf con parámetros de fecha."""
        response = client.get("/reportes/incidencias/pdf?fecha_inicio=2026-01-01&fecha_fin=2026-12-31")
        assert response.status_code == 200
        assert response.headers["content-type"] == "application/pdf"

    def test_incidencias_fecha_invalida(self):
        """Fecha inicio > fecha fin debe retornar 400."""
        response = client.get("/reportes/incidencias?fecha_inicio=2026-12-31&fecha_fin=2026-01-01")
        assert response.status_code == 400


class TestReporteCalidadEndpoints:
    """Tests para endpoints del reporte de calidad."""

    def test_calidad_html_status_200(self):
        """GET /reportes/calidad debe retornar 200 y text/html."""
        response = client.get("/reportes/calidad")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]
        assert "Reporte de Calidad" in response.text

    def test_calidad_html_con_prestador(self):
        """GET /reportes/calidad con filtro de prestador."""
        response = client.get("/reportes/calidad?prestador_id=V-12345678")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]

    def test_calidad_pdf_status_200(self):
        """GET /reportes/calidad/pdf debe retornar 200 y application/pdf."""
        response = client.get("/reportes/calidad/pdf")
        assert response.status_code == 200
        assert response.headers["content-type"] == "application/pdf"
        assert "attachment" in response.headers["content-disposition"]
        assert "reporte_calidad" in response.headers["content-disposition"]

    def test_calidad_pdf_con_prestador(self):
        """GET /reportes/calidad/pdf con filtro de prestador."""
        response = client.get("/reportes/calidad/pdf?prestador_id=V-12345678")
        assert response.status_code == 200
        assert response.headers["content-type"] == "application/pdf"


class TestFrontendReportesRoutes:
    """Tests para las rutas frontend de reportes."""

    def test_frontend_afluencia(self):
        """GET /reportes/afluencia (frontend) debe retornar 200."""
        response = client.get("/reportes/afluencia")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]

    def test_frontend_incidencias(self):
        """GET /reportes/incidencias (frontend) debe retornar 200."""
        response = client.get("/reportes/incidencias")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]

    def test_frontend_calidad(self):
        """GET /reportes/calidad (frontend) debe retornar 200."""
        response = client.get("/reportes/calidad")
        assert response.status_code == 200
        assert "text/html" in response.headers["content-type"]


if __name__ == "__main__":
    pytest.main([__file__, "-v"])

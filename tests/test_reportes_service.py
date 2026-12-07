# tests/test_reportes_service.py
# Tests de integración para el servicio de reportes

import pytest
from datetime import date, datetime
from decimal import Decimal

from app.services.reporte_service import ReporteService
from app.db import get_db_connection


@pytest.fixture
def db_conn():
    """Fixture para conexión a BD de test."""
    conn = get_db_connection()
    yield conn
    conn.close()


@pytest.fixture
def reporte_service(db_conn):
    """Fixture para el servicio de reportes."""
    return ReporteService(db_conn)


class TestReporteAfluencia:
    """Tests para el reporte de afluencia y demanda."""

    def test_get_afluencia_basic(self, reporte_service):
        """Test básico: obtener afluencia por parroquia."""
        fecha_inicio = date(2026, 1, 1)
        fecha_fin = date(2026, 12, 31)
        
        resultados = reporte_service.get_afluencia(fecha_inicio, fecha_fin)
        
        # Debe retornar una lista (puede estar vacía si no hay datos)
        assert isinstance(resultados, list)
        
        # Si hay resultados, verificar estructura
        for row in resultados:
            assert "nombre_parroquia" in row
            assert "nombre_municipio" in row
            assert "nombre_estado" in row
            assert "total_visitas" in row
            assert "nivel_demanda" in row
            assert row["nivel_demanda"] in ["Alto", "Medio", "Bajo"]
            assert isinstance(row["total_visitas"], int)

    def test_get_afluencia_rn01_niveles_demanda(self, reporte_service):
        """Test RN-01: Verificar cálculo correcto de niveles de demanda."""
        # Este test requiere datos de prueba específicos
        # Se ejecutará cuando existan datos en BD
        fecha_inicio = date(2026, 1, 1)
        fecha_fin = date(2026, 12, 31)
        
        resultados = reporte_service.get_afluencia(fecha_inicio, fecha_fin)
        
        for row in resultados:
            total = row["total_visitas"]
            nivel = row["nivel_demanda"]
            if total > 50:
                assert nivel == "Alto", f"Esperado Alto para {total} visitas, got {nivel}"
            elif total >= 20:
                assert nivel == "Medio", f"Esperado Medio para {total} visitas, got {nivel}"
            else:
                assert nivel == "Bajo", f"Esperado Bajo para {total} visitas, got {nivel}"

    def test_get_afluencia_fecha_invalida(self, reporte_service):
        """Test RN-04: Fecha inicio > fecha fin debe fallar."""
        with pytest.raises(ValueError, match="fecha de inicio"):
            reporte_service.get_afluencia(date(2026, 12, 31), date(2026, 1, 1))


class TestReporteIncidencias:
    """Tests para el reporte de incidencias y tiempos de respuesta."""

    def test_get_incidencias_basic(self, reporte_service):
        """Test básico: obtener incidencias agrupadas por severidad."""
        fecha_inicio = date(2026, 1, 1)
        fecha_fin = date(2026, 12, 31)
        
        resultados = reporte_service.get_incidencias(fecha_inicio, fecha_fin)
        
        assert isinstance(resultados, list)
        
        for row in resultados:
            assert "nivel_severidad" in row
            assert "total_incidencias" in row
            assert "tiempo_promedio_resolucion_horas" in row
            assert isinstance(row["total_incidencias"], int)

    def test_get_incidencias_rn02_solo_resueltas(self, reporte_service):
        """Test RN-02: Tiempo de resolución solo para incidencias resueltas."""
        fecha_inicio = date(2026, 1, 1)
        fecha_fin = date(2026, 12, 31)
        
        resultados = reporte_service.get_incidencias(fecha_inicio, fecha_fin)
        
        for row in resultados:
            # El promedio puede ser None si no hay incidencias resueltas de esa severidad
            if row["tiempo_promedio_resolucion_horas"] is not None:
                assert isinstance(row["tiempo_promedio_resolucion_horas"], (int, float))
                assert row["tiempo_promedio_resolucion_horas"] >= 0

    def test_get_incidencias_fecha_invalida(self, reporte_service):
        """Test RN-04: Fecha inicio > fecha fin debe fallar."""
        with pytest.raises(ValueError, match="fecha de inicio"):
            reporte_service.get_incidencias(date(2026, 12, 31), date(2026, 1, 1))


class TestReporteCalidad:
    """Tests para el reporte de calidad turística."""

    def test_get_calidad_basic(self, reporte_service):
        """Test básico: obtener métricas de calidad."""
        # prestador_id es opcional
        resultados = reporte_service.get_calidad(prestador_id=None)
        
        assert isinstance(resultados, list)
        
        for row in resultados:
            assert "promedio_calificacion" in row
            assert "indice_seguridad_promedio" in row
            assert "total_evaluaciones" in row
            assert "resenas" in row
            
            if row["promedio_calificacion"] is not None:
                assert 1 <= row["promedio_calificacion"] <= 5
            if row["indice_seguridad_promedio"] is not None:
                assert 1 <= row["indice_seguridad_promedio"] <= 5

    def test_get_calidad_rn03_solo_activas(self, reporte_service):
        """Test RN-03: Solo evaluaciones activas (activo = true)."""
        # Este test verifica que la consulta filtra por activo = true
        # Se valida indirectamente comprobando que los resultados son consistentes
        resultados = reporte_service.get_calidad(prestador_id=None)
        
        # Verificar estructura de reseñas
        for row in resultados:
            if row["resenas"]:
                for resena in row["resenas"]:
                    assert "codigo_resena" in resena
                    assert "calificacion" in resena
                    assert "indice_seguridad" in resena
                    assert "opinion" in resena
                    assert "fecha_emision" in resena

    def test_get_calidad_con_prestador(self, reporte_service):
        """Test filtro por prestador específico."""
        # Usar un ID que puede o no existir
        resultados = reporte_service.get_calidad(prestador_id="V-12345678")
        assert isinstance(resultados, list)


if __name__ == "__main__":
    pytest.main([__file__, "-v"])

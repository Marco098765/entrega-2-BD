# tests/test_paradas_api.py
# Tests de integración para los endpoints de Paradas de Transporte

import pytest
from decimal import Decimal
from datetime import time
from fastapi.testclient import TestClient
from psycopg2.extensions import connection

from app.main import app
from app.db import get_db
from app.services.parada_service import ParadaService


# Cliente de prueba
client = TestClient(app)


# Override de la dependencia de BD para tests
def override_get_db():
    """Usa la BD de pruebas para los tests de API."""
    import os
    import psycopg2
    TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@localhost/rutas_venezuela_test")
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    try:
        yield conn
    finally:
        conn.close()


app.dependency_overrides[get_db] = override_get_db


@pytest.fixture(scope="function")
def setup_db():
    """Configura la BD de pruebas antes de cada test."""
    import os
    import psycopg2
    TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@localhost/rutas_venezuela_test")
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    cur = conn.cursor()
    
    # Dropar tablas del Módulo 002 si existen (evitar conflicto con ddl.sql base)
    cur.execute("DROP TABLE IF EXISTS equipamiento_parada CASCADE;")
    cur.execute("DROP TABLE IF EXISTS parada_transporte CASCADE;")
    cur.execute("DROP TABLE IF EXISTS via CASCADE;")
    
    # Ejecutar scripts de BD del Módulo 002 (esquema propio, no el ddl base)
    with open("database/05_schema_paradas.sql", "r", encoding="utf-8") as f:
        cur.execute(f.read())
    with open("database/06_integrity_paradas.sql", "r", encoding="utf-8") as f:
        cur.execute(f.read())
    
    # Datos base para tests
    cur.execute("INSERT INTO via (nombre, nombre_municipio, nombre_estado, tipo_via, estado_operativo) VALUES ('Av. Bolívar', 'Libertador', 'Distrito Capital', 'avenida', 'operativa') ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO via (nombre, nombre_municipio, nombre_estado, tipo_via, estado_operativo) VALUES ('Via Cerrada', 'Sucre', 'Miranda', 'calle', 'cierre_total') ON CONFLICT DO NOTHING;")
    
    cur.close()
    conn.close()
    yield
    # Cleanup opcional


class TestParadasAPI:
    """Tests para endpoints CRUD de Paradas de Transporte."""

    def test_create_parada_valida(self, setup_db):
        """POST /paradas - Crear parada válida retorna 201."""
        payload = {
            "codigo_oficial": "P-METRO-001",
            "nombre": "Estación Metro Test",
            "modalidad": "metro",
            "tarifa_basica": "0.50",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "05:00",
            "hora_cierre": "23:00",
            "estado_operativo": "activa",
            "frecuencia": 4,
            "aforo_maximo": 500,
            "via_id": 1
        }
        response = client.post("/paradas", json=payload)
        assert response.status_code == 201, f"Error: {response.text}"
        data = response.json()
        assert data["codigo_oficial"] == "P-METRO-001"
        assert data["activo"] is True

    def test_create_parada_tarifa_negativa_falla(self, setup_db):
        """POST /paradas - Tarifa negativa debe fallar 422."""
        payload = {
            "codigo_oficial": "P-NEG-TARIFA",
            "nombre": "Test Negativa",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "-0.50",  # Tarifa negativa
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1
        }
        response = client.post("/paradas", json=payload)
        assert response.status_code == 422

    def test_create_parada_aforo_cero_falla(self, setup_db):
        """POST /paradas - Aforo cero debe fallar 422."""
        payload = {
            "codigo_oficial": "P-AFORO-CERO",
            "nombre": "Test Aforo",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 0,  # Aforo cero
            "via_id": 1
        }
        response = client.post("/paradas", json=payload)
        assert response.status_code == 422

    def test_create_parada_frecuencia_cero_falla(self, setup_db):
        """POST /paradas - Frecuencia cero debe fallar 422."""
        payload = {
            "codigo_oficial": "P-FREC-CERO",
            "nombre": "Test Frecuencia",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 0,  # Frecuencia cero
            "aforo_maximo": 40,
            "via_id": 1
        }
        response = client.post("/paradas", json=payload)
        assert response.status_code == 422

    def test_create_parada_sin_via_id_falla(self, setup_db):
        """POST /paradas - Sin via_id debe fallar 422."""
        payload = {
            "codigo_oficial": "P-SIN-VIA",
            "nombre": "Test Sin Via",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40
            # via_id faltante
        }
        response = client.post("/paradas", json=payload)
        assert response.status_code == 422

    def test_create_parada_via_cerrada_falla(self, setup_db):
        """POST /paradas - Via con cierre_total debe fallar."""
        payload = {
            "codigo_oficial": "P-VIA-CERRADA",
            "nombre": "Test Via Cerrada",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 2  # Via cerrada insertada por el fixture ('Via Cerrada')
        }
        response = client.post("/paradas", json=payload)
        # El trigger impide que se pueda asignar a vía con cierre_total
        assert response.status_code == 422, f"Esperado 422 por vía cerrada, se obtuvo {response.status_code}"

    def test_get_parada_existente(self, setup_db):
        """GET /paradas/{id} - Obtener parada existente retorna 200."""
        # Crear parada primero
        create_payload = {
            "codigo_oficial": "P-GET-TEST",
            "nombre": "Parada GET Test",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1
        }
        create_response = client.post("/paradas", json=create_payload)
        assert create_response.status_code == 201
        parada_id = create_response.json()["id"]
        
        # Obtener
        response = client.get(f"/paradas/{parada_id}")
        assert response.status_code == 200
        data = response.json()
        assert data["codigo_oficial"] == "P-GET-TEST"

    def test_get_parada_inexistente_404(self, setup_db):
        """GET /paradas/{id} - Parada inexistente retorna 404."""
        response = client.get("/paradas/99999")
        assert response.status_code == 404

    def test_list_paradas_paginado(self, setup_db):
        """GET /paradas - Listado paginado funciona."""
        # Crear varias paradas
        for i in range(5):
            payload = {
                "codigo_oficial": f"P-PAGINADO-{i:03d}",
                "nombre": f"Parada Paginado {i}",
                "modalidad": "autobus_urbano",
                "tarifa_basica": "0.30",
                "accesible": True,
                "lat": "10.500000",
                "long": "-66.900000",
                "elev": "850.00",
                "hora_apertura": "06:00",
                "hora_cierre": "21:00",
                "estado_operativo": "activa",
                "frecuencia": 10,
                "aforo_maximo": 40,
                "via_id": 1
            }
            client.post("/paradas", json=payload)
        
        # Listar página 1
        response = client.get("/paradas?page=1&page_size=3")
        assert response.status_code == 200
        data = response.json()
        assert len(data["data"]) == 3
        assert data["recordsTotal"] >= 5
        assert data["page"] == 1
        assert data["page_size"] == 3

    def test_list_paradas_busqueda(self, setup_db):
        """GET /paradas - Búsqueda por nombre/código funciona."""
        payload = {
            "codigo_oficial": "P-BUSqueda",
            "nombre": "Parada Especial Busqueda",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1
        }
        client.post("/paradas", json=payload)
        
        response = client.get("/paradas?search=Especial")
        assert response.status_code == 200
        data = response.json()
        assert len(data["data"]) >= 1
        assert any("Especial" in p["nombre"] for p in data["data"])

    def test_list_paradas_orden(self, setup_db):
        """GET /paradas - Ordenamiento funciona."""
        response = client.get("/paradas?order_by=nombre&order_dir=asc")
        assert response.status_code == 200
        data = response.json()
        nombres = [p["nombre"] for p in data["data"]]
        assert nombres == sorted(nombres)

    def test_update_parada_parcial(self, setup_db):
        """PUT /paradas/{id} - Actualización parcial funciona."""
        # Crear
        payload = {
            "codigo_oficial": "P-UPDATE-TEST",
            "nombre": "Parada Update Test",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1
        }
        create_response = client.post("/paradas", json=payload)
        parada_id = create_response.json()["id"]
        
        # Actualizar solo tarifa
        update_payload = {"tarifa_basica": "0.60"}
        response = client.put(f"/paradas/{parada_id}", json=update_payload)
        assert response.status_code == 200
        assert response.json()["tarifa_basica"] == "0.60"

    def test_update_parada_duplicado_codigo_falla(self, setup_db):
        """PUT /paradas/{id} - Código duplicado falla."""
        # Crear primera parada
        payload1 = {
            "codigo_oficial": "P-DUPLICADO-1",
            "nombre": "Parada 1",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1
        }
        client.post("/paradas", json=payload1)
        
        # Crear segunda parada
        payload2 = {
            "codigo_oficial": "P-DUPLICADO-2",
            "nombre": "Parada 2",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1
        }
        create_response2 = client.post("/paradas", json=payload2)
        parada_id_2 = create_response2.json()["id"]
        
        # Intentar cambiar código a uno duplicado
        update_payload = {"codigo_oficial": "P-DUPLICADO-1"}
        response = client.put(f"/paradas/{parada_id_2}", json=update_payload)
        assert response.status_code == 400

    def test_delete_parada_borrado_logico(self, setup_db):
        """DELETE /paradas/{id} - Borrado lógico (activo = FALSE)."""
        payload = {
            "codigo_oficial": "P-DELETE-TEST",
            "nombre": "Parada Delete Test",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1
        }
        create_response = client.post("/paradas", json=payload)
        parada_id = create_response.json()["id"]
        
        # Eliminar
        response = client.delete(f"/paradas/{parada_id}")
        assert response.status_code == 204
        
        # Verificar que ya no aparece en listado (activo = FALSE)
        response = client.get(f"/paradas/{parada_id}")
        assert response.status_code == 404

    def test_delete_parada_inexistente_404(self, setup_db):
        """DELETE /paradas/{id} - Parada inexistente retorna 404."""
        response = client.delete("/paradas/99999")
        assert response.status_code == 404

    def test_parada_incluye_via_asociada(self, setup_db):
        """GET /paradas/{id} - La parada incluye datos de vía asociada."""
        payload = {
            "codigo_oficial": "P-VIA-ASOC",
            "nombre": "Parada Via Asociada",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1
        }
        create_response = client.post("/paradas", json=payload)
        parada_id = create_response.json()["id"]
        
        response = client.get(f"/paradas/{parada_id}")
        data = response.json()
        assert "via" in data
        assert data["via"]["nombre"] == "Av. Bolívar"


class TestParadasEquipamientoAPI:
    """Tests para equipamiento de paradas."""

    def test_create_parada_con_equipamiento(self, setup_db):
        """POST /paradas - Crear parada con equipamiento."""
        payload = {
            "codigo_oficial": "P-EQUIPAMIENTO",
            "nombre": "Parada Equipamiento",
            "modalidad": "autobus_urbano",
            "tarifa_basica": "0.30",
            "accesible": True,
            "lat": "10.500000",
            "long": "-66.900000",
            "elev": "850.00",
            "hora_apertura": "06:00",
            "hora_cierre": "21:00",
            "estado_operativo": "activa",
            "frecuencia": 10,
            "aforo_maximo": 40,
            "via_id": 1,
            "equipamiento": {
                "tiene_techo": True,
                "tiene_iluminacion": True,
                "tiene_taquilla": False,
                "tiene_vigilancia": True,
                "tiene_estacionamiento": False,
                "tiene_bicicletero": True
            }
        }
        response = client.post("/paradas", json=payload)
        assert response.status_code == 201
        data = response.json()
        assert "equipamiento" in data
        assert data["equipamiento"]["tiene_techo"] is True
        assert data["equipamiento"]["tiene_bicicletero"] is True
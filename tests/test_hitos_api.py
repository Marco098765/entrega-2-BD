# backend/tests/test_hitos_api.py
# Tests de integración para los endpoints de la API de Hitos

import pytest
from decimal import Decimal
from datetime import time
from fastapi.testclient import TestClient
from psycopg2.extensions import connection

from app.main import app
from app.db import get_db
from app.services.hito_service import HitoService


# Cliente de prueba
client = TestClient(app)


# Override de la dependencia de BD para tests
def override_get_db():
    """Usa la BD de pruebas para los tests de API."""
    import os
    import psycopg2
    TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@127.0.0.1:5433/rutas_venezuela_test")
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
    TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@127.0.0.1:5433/rutas_venezuela_test")
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    cur = conn.cursor()
    
    # Ejecutar scripts de BD
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cur.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cur.execute(sql)
    with open("database/02_integrity.sql", "r", encoding="utf-8") as f:
        cur.execute(f.read())
    with open("database/03_security.sql", "r", encoding="utf-8") as f:
        cur.execute(f.read())
    
    # Datos base para tests
    cur.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO categoria_hito (nombre_categoria) VALUES ('Natural') ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO categoria_hito (nombre_categoria) VALUES ('Cultural') ON CONFLICT DO NOTHING;")
    
    cur.close()
    conn.close()
    yield
    # Cleanup opcional


class TestHitosAPI:
    """Tests para endpoints CRUD de Hitos."""

    def test_create_hito_valido(self, setup_db):
        """POST /hitos - Crear hito válido retorna 201."""
        payload = {
            "nombre_hito": "Parque Test",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "descripcion": "Parque de prueba",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Natural"],
            "horarios": None
        }
        response = client.post("/hitos", json=payload)
        assert response.status_code == 201, f"Error: {response.text}"
        data = response.json()
        assert data["nombre_hito"] == "Parque Test"
        assert data["activo"] is True
        assert "Natural" in data["categorias"]

    def test_create_hito_sin_categorias_falla(self, setup_db):
        """POST /hitos - Sin categorías debe fallar 422 (RN-05)."""
        payload = {
            "nombre_hito": "Parque Sin Cat",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": [],  # Vacío - Pydantic rechaza por min_length=1
        }
        response = client.post("/hitos", json=payload)
        assert response.status_code == 422
        assert "categoría" in response.json()["detail"].lower() or "rn-05" in str(response.status_code)

    def test_create_hito_duplicado_falla(self, setup_db):
        """POST /hitos - Nombre duplicado en misma delimitación falla 400."""
        payload = {
            "nombre_hito": "Parque Duplicado",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Natural"],
        }
        # Primera creación
        response1 = client.post("/hitos", json=payload)
        assert response1.status_code == 201
        
        # Segunda creación (duplicado)
        response2 = client.post("/hitos", json=payload)
        assert response2.status_code == 400
        assert "duplicado" in response2.json()["detail"].lower() or "ya existe" in response2.json()["detail"].lower()

    def test_get_hito_existente(self, setup_db):
        """GET /hitos/{id} - Obtener hito existente retorna 200."""
        # Crear hito primero
        payload = {
            "nombre_hito": "Parque GET",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Natural"],
        }
        client.post("/hitos", json=payload)
        
        # Obtener
        response = client.get("/hitos/Parque GET/Petare/Sucre/Miranda")
        assert response.status_code == 200
        data = response.json()
        assert data["nombre_hito"] == "Parque GET"
        assert data["activo"] is True

    def test_get_hito_inexistente_404(self, setup_db):
        """GET /hitos/{id} - Hito inexistente retorna 404."""
        response = client.get("/hitos/NoExiste/Petare/Sucre/Miranda")
        assert response.status_code == 404

    def test_list_hitos_paginado(self, setup_db):
        """GET /hitos - Listado paginado funciona."""
        # Crear varios hitos
        for i in range(5):
            payload = {
                "nombre_hito": f"Parque {i}",
                "nombre_parroquia": "Petare",
                "nombre_municipio": "Sucre",
                "nombre_estado": "Miranda",
                "estado_operativo": "disponible",
                "libre_acceso": True,
                "estado_conservacion": "bueno",
                "latitud": "10.4806",
                "longitud": "-66.9036",
                "elevacion": "100.0",
                "categorias": ["Natural"],
            }
            client.post("/hitos", json=payload)
        
        # Listar página 1
        response = client.get("/hitos?page=1&page_size=3")
        assert response.status_code == 200
        data = response.json()
        assert len(data["data"]) == 3
        assert data["recordsTotal"] >= 5
        assert data["page"] == 1
        assert data["page_size"] == 3

    def test_list_hitos_busqueda(self, setup_db):
        """GET /hitos - Búsqueda por nombre funciona."""
        payload = {
            "nombre_hito": "Parque Especial Busqueda",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Natural"],
        }
        client.post("/hitos", json=payload)
        
        response = client.get("/hitos?search=Especial")
        assert response.status_code == 200
        data = response.json()
        assert len(data["data"]) >= 1
        assert any("Especial" in h["nombre_hito"] for h in data["data"])

    def test_list_hitos_orden(self, setup_db):
        """GET /hitos - Ordenamiento funciona."""
        response = client.get("/hitos?order_by=nombre_hito&order_dir=asc")
        assert response.status_code == 200
        data = response.json()
        nombres = [h["nombre_hito"] for h in data["data"]]
        assert nombres == sorted(nombres)

    def test_update_hito_parcial(self, setup_db):
        """PUT /hitos/{id} - Actualización parcial funciona."""
        # Crear
        payload = {
            "nombre_hito": "Parque Update",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Natural"],
        }
        client.post("/hitos", json=payload)
        
        # Actualizar solo descripción
        update_payload = {"descripcion": "Nueva descripción actualizada"}
        response = client.put("/hitos/Parque Update/Petare/Sucre/Miranda", json=update_payload)
        assert response.status_code == 200
        assert response.json()["descripcion"] == "Nueva descripción actualizada"

    def test_update_hito_cambio_estado_operativo(self, setup_db):
        """PUT /hitos/{id} - Cambio de estado operativo."""
        payload = {
            "nombre_hito": "Parque Estado",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Natural"],
        }
        client.post("/hitos", json=payload)
        
        update_payload = {"estado_operativo": "en_restauracion"}
        response = client.put("/hitos/Parque Estado/Petare/Sucre/Miranda", json=update_payload)
        assert response.status_code == 200
        assert response.json()["estado_operativo"] == "en_restauracion"

    def test_delete_hito_borrado_logico(self, setup_db):
        """DELETE /hitos/{id} - Borrado lógico (activo = FALSE)."""
        payload = {
            "nombre_hito": "Parque Delete",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Natural"],
        }
        client.post("/hitos", json=payload)
        
        # Eliminar
        response = client.delete("/hitos/Parque Delete/Petare/Sucre/Miranda")
        assert response.status_code == 204
        
        # Verificar que ya no aparece en listado (activo = FALSE)
        response = client.get("/hitos?search=Parque Delete")
        assert response.status_code == 200
        data = response.json()
        assert len(data["data"]) == 0

    def test_delete_hito_inexistente_404(self, setup_db):
        """DELETE /hitos/{id} - Hito inexistente retorna 404."""
        response = client.delete("/hitos/NoExiste/Petare/Sucre/Miranda")
        assert response.status_code == 404


class TestHitosHaversineAPI:
    """Tests para endpoint de hitos cercanos (Haversine)."""

    def test_cercanos_valido(self, setup_db):
        """GET /hitos/cercanos - Búsqueda válida retorna hitos ordenados por distancia."""
        # Crear hito en Caracas
        payload1 = {
            "nombre_hito": "Plaza Bolivar Caracas",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Cultural"],
        }
        client.post("/hitos", json=payload1)
        
        # Buscar desde Caracas (mismo punto, radio 1km)
        response = client.get("/hitos/cercanos?latitud=10.4806&longitud=-66.9036&elevacion=100&radio=1000")
        assert response.status_code == 200
        data = response.json()
        assert len(data) >= 1
        # Verificar que incluye distancia
        assert "distancia_metros" in data[0]
        # Verificar orden ascendente
        distancias = [h["distancia_metros"] for h in data]
        assert distancias == sorted(distancias)

    def test_cercanos_radio_cero_falla(self, setup_db):
        """GET /hitos/cercanos - Radio <= 0 falla 422."""
        response = client.get("/hitos/cercanos?latitud=10.4806&longitud=-66.9036&elevacion=100&radio=0")
        assert response.status_code == 422

    def test_cercanos_coordenadas_invalidas_falla(self, setup_db):
        """GET /hitos/cercanos - Coordenadas fuera de rango falla 422."""
        response = client.get("/hitos/cercanos?latitud=100&longitud=-66.9036&elevacion=100&radio=1000")
        assert response.status_code == 422

    def test_cercanos_sin_resultados(self, setup_db):
        """GET /hitos/cercanos - Radio muy pequeño sin hitos retorna lista vacía."""
        response = client.get("/hitos/cercanos?latitud=0&longitud=0&elevacion=0&radio=1")
        assert response.status_code == 200
        data = response.json()
        assert data == []


class TestHitosLibreAccesoHorarios:
    """Tests para validación RN-07 (libre_acceso vs horarios)."""

    def test_crear_hito_libre_acceso_con_horarios_falla(self, setup_db):
        """Crear hito con libre_acceso=TRUE y horarios debe fallar."""
        payload = {
            "nombre_hito": "Parque Libre Con Horario",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": True,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Natural"],
            "horarios": [{"dia_semana": "lunes", "hora_apertura": "08:00", "hora_cierre": "18:00"}]
        }
        response = client.post("/hitos", json=payload)
        assert response.status_code == 400
        assert "libre_acceso" in response.json()["detail"].lower() or "rn-07" in response.json()["detail"].lower()

    def test_actualizar_hito_a_libre_acceso_con_horarios_falla(self, setup_db):
        """Actualizar hito con horarios a libre_acceso=TRUE debe fallar."""
        # Crear hito con horarios (libre_acceso=FALSE)
        payload = {
            "nombre_hito": "Museo Con Horario",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": False,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Cultural"],
            "horarios": [{"dia_semana": "lunes", "hora_apertura": "08:00", "hora_cierre": "18:00"}]
        }
        post_response = client.post("/hitos", json=payload)
        hito_id = post_response.json()["id"]
        
        # Intentar cambiar a libre_acceso=TRUE
        update_payload = {"libre_acceso": True}
        response = client.put(f"/hitos/{hito_id}", json=update_payload)
        assert response.status_code == 400
        assert "libre_acceso" in response.json()["detail"].lower() or "rn-07" in response.json()["detail"].lower()

    def test_crear_hito_sin_libre_acceso_sin_horarios_falla(self, setup_db):
        """Crear hito con libre_acceso=FALSE sin horarios debe fallar (trigger deferred)."""
        payload = {
            "nombre_hito": "Museo Sin Horario",
            "nombre_parroquia": "Petare",
            "nombre_municipio": "Sucre",
            "nombre_estado": "Miranda",
            "estado_operativo": "disponible",
            "libre_acceso": False,
            "estado_conservacion": "bueno",
            "latitud": "10.4806",
            "longitud": "-66.9036",
            "elevacion": "100.0",
            "categorias": ["Cultural"],
            "horarios": None  # Sin horarios
        }
        response = client.post("/hitos", json=payload)
        assert response.status_code == 400
        assert "horario" in response.json()["detail"].lower() or "rn-07" in response.json()["detail"].lower()
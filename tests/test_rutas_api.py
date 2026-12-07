# tests/test_rutas_api.py
# Tests de integración para los endpoints de Rutas Turísticas (Módulo 003)

import pytest
from decimal import Decimal
from datetime import time
from fastapi.testclient import TestClient
from psycopg2.extensions import connection

from app.main import app
from app.db import get_db
from app.services.ruta_service import RutaService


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

    # Dropar tablas del Módulo 003 si existen
    cur.execute("DROP TABLE IF EXISTS historial_recorrido CASCADE;")
    cur.execute("DROP TABLE IF EXISTS guia_ruta CASCADE;")
    cur.execute("DROP TABLE IF EXISTS ruta_paso CASCADE;")
    cur.execute("DROP TABLE IF EXISTS ruta CASCADE;")

    # Tablas mínimas temporales (FKs) - usar esquema completo con password_hash y activo
    cur.execute("DROP TABLE IF EXISTS visitante CASCADE;")
    cur.execute("DROP TABLE IF EXISTS guia CASCADE;")
    cur.execute("DROP TABLE IF EXISTS hito CASCADE;")
    cur.execute("DROP TABLE IF EXISTS municipio CASCADE;")
    cur.execute("DROP TABLE IF EXISTS parada_transporte CASCADE;")

    # Ejecutar scripts de BD del Módulo 003
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cur.execute(f.read())
    with open("database/10_integrity_rutas.sql", "r", encoding="utf-8") as f:
        cur.execute(f.read())

    # Datos base para tests - usar hash de prueba para password_hash
    test_hash = '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S'
    cur.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion, estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion) VALUES ('Hito A', 'Parroquia A', 'Libertador', 'Distrito Capital', 'Desc A', 'disponible', TRUE, 'bueno', 10.0, -66.0, 100.0) ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion, estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion) VALUES ('Hito B', 'Parroquia A', 'Libertador', 'Distrito Capital', 'Desc B', 'disponible', TRUE, 'bueno', 10.1, -66.1, 100.0) ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO parada_transporte (cod_terminal, nombre, modalidad, tarifa_basica, nivel_accesibilidad, estado_disponibilidad, frecuencia_paso_min, aforo_maximo, latitud, longitud, elevacion, hora_apertura, hora_cierre, tiene_techo, tiene_iluminacion, tiene_taquilla, tiene_vigilancia, tiene_estacionamiento, tiene_resguardo_bicicletas) VALUES ('PARADA_X', 'Parada X', 'autobus_urbano', 1.0, 'total', 'activa', 10, 50, 10.0, -66.0, 100.0, '06:00', '22:00', TRUE, TRUE, TRUE, TRUE, TRUE, TRUE) ON CONFLICT DO NOTHING;")
    cur.execute("INSERT INTO guia (nro_rtn, codigo_licencia, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_geografica_asignada, password_hash, activo, id_cuenta, id_prestador) VALUES ('GU-TEST', 'LIC-TEST', 'Test', 1, 100.0, 'Test', %s, TRUE, 1, 1) ON CONFLICT DO NOTHING;", (test_hash,))
    cur.execute("INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, activo, id_cuenta) VALUES ('cedula', 'V-12345678', 'Test', 'User', 'Venezuela', 'español', '0412-3456789', 'O+', %s, TRUE, 1) ON CONFLICT DO NOTHING;", (test_hash,))

    cur.close()
    conn.close()
    yield
    # Cleanup opcional


class TestRutasAPI:
    """Tests para endpoints CRUD de Rutas Turísticas."""

    def test_create_ruta_valida(self, setup_db):
        """POST /rutas - Crear ruta válida retorna 201."""
        payload = {
            "nombre": "Ruta del Cacao",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 180,
            "mejor_horario": "08:00",
            "nivel_dificultad": "media",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        response = client.post("/rutas", json=payload)
        assert response.status_code == 201, f"Error: {response.text}"
        data = response.json()
        assert data["nombre"] == "Ruta del Cacao"
        assert data["tipo"] == "fija"
        assert data["activo"] is True
        assert len(data["pasos"]) == 2

    def test_create_ruta_un_paso_falla(self, setup_db):
        """POST /rutas - Ruta con 1 solo paso debe fallar (RN-02)."""
        payload = {
            "nombre": "Ruta Un Paso",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 180,
            "mejor_horario": "08:00",
            "nivel_dificultad": "media",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
            ]
        }
        response = client.post("/rutas", json=payload)
        assert response.status_code == 422, f"Esperado 422 por 1 paso, se obtuvo {response.status_code}"

    def test_create_ruta_sin_pasos_falla(self, setup_db):
        """POST /rutas - Ruta sin pasos debe fallar."""
        payload = {
            "nombre": "Ruta Sin Pasos",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 180,
            "mejor_horario": "08:00",
            "nivel_dificultad": "media",
            "pasos": []
        }
        response = client.post("/rutas", json=payload)
        assert response.status_code == 422

    def test_create_ruta_duracion_cero_falla(self, setup_db):
        """POST /rutas - Duración <= 0 debe fallar."""
        payload = {
            "nombre": "Ruta Duracion Cero",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 0,
            "mejor_horario": "08:00",
            "nivel_dificultad": "media",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        response = client.post("/rutas", json=payload)
        assert response.status_code == 422

    def test_create_ruta_tipo_invalido_falla(self, setup_db):
        """POST /rutas - Tipo inválido debe fallar."""
        payload = {
            "nombre": "Ruta Tipo Invalido",
            "municipio_origen_id": 1,
            "tipo": "invalida",
            "duracion_estimada": 180,
            "mejor_horario": "08:00",
            "nivel_dificultad": "media",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        response = client.post("/rutas", json=payload)
        assert response.status_code == 422

    def test_create_ruta_saltos_orden_falla(self, setup_db):
        """POST /rutas - Saltos en nro_orden deben fallar (RN-03)."""
        payload = {
            "nombre": "Ruta Saltos",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 180,
            "mejor_horario": "08:00",
            "nivel_dificultad": "media",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 3, "hito_id": 2, "parada_id": None},  # salta el 2
            ]
        }
        response = client.post("/rutas", json=payload)
        assert response.status_code == 400, f"Esperado 400 por saltos, se obtuvo {response.status_code}"

    def test_get_ruta_existente(self, setup_db):
        """GET /rutas/{id} - Obtener ruta existente retorna 200."""
        create_payload = {
            "nombre": "Ruta GET Test",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        create_response = client.post("/rutas", json=create_payload)
        assert create_response.status_code == 201
        ruta_id = create_response.json()["id"]

        response = client.get(f"/rutas/{ruta_id}")
        assert response.status_code == 200
        data = response.json()
        assert data["nombre"] == "Ruta GET Test"
        assert len(data["pasos"]) == 2

    def test_get_ruta_inexistente_404(self, setup_db):
        """GET /rutas/{id} - Ruta inexistente retorna 404."""
        response = client.get("/rutas/99999")
        assert response.status_code == 404

    def test_list_rutas_paginado(self, setup_db):
        """GET /rutas - Listado paginado funciona."""
        for i in range(5):
            payload = {
                "nombre": f"Ruta Paginado {i}",
                "municipio_origen_id": 1,
                "tipo": "fija",
                "duracion_estimada": 120,
                "mejor_horario": "08:00",
                "nivel_dificultad": "baja",
                "pasos": [
                    {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                    {"nro_orden": 2, "hito_id": 2, "parada_id": None},
                ]
            }
            client.post("/rutas", json=payload)

        response = client.get("/rutas?page=1&page_size=3")
        assert response.status_code == 200
        data = response.json()
        assert len(data["data"]) == 3
        assert data["recordsTotal"] >= 5
        assert data["page"] == 1
        assert data["page_size"] == 3

    def test_list_rutas_busqueda(self, setup_db):
        """GET /rutas - Búsqueda por nombre funciona."""
        payload = {
            "nombre": "Ruta Especial Busqueda",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        client.post("/rutas", json=payload)

        response = client.get("/rutas?search=Especial")
        assert response.status_code == 200
        data = response.json()
        assert len(data["data"]) >= 1
        assert any("Especial" in p["nombre"] for p in data["data"])

    def test_update_ruta_parcial(self, setup_db):
        """PUT /rutas/{id} - Actualización parcial funciona."""
        payload = {
            "nombre": "Ruta Update Test",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        create_response = client.post("/rutas", json=payload)
        ruta_id = create_response.json()["id"]

        update_payload = {"duracion_estimada": 240}
        response = client.put(f"/rutas/{ruta_id}", json=update_payload)
        assert response.status_code == 200
        assert response.json()["duracion_estimada"] == 240

    def test_update_ruta_reordenar_pasos(self, setup_db):
        """PUT /rutas/{id} - Reordenar pasos funciona."""
        payload = {
            "nombre": "Ruta Reorden Test",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        create_response = client.post("/rutas", json=payload)
        ruta_id = create_response.json()["id"]

        update_payload = {
            "pasos": [
                {"nro_orden": 1, "hito_id": 2, "parada_id": None},
                {"nro_orden": 2, "hito_id": 1, "parada_id": None},
            ]
        }
        response = client.put(f"/rutas/{ruta_id}", json=update_payload)
        assert response.status_code == 200
        data = response.json()
        assert len(data["pasos"]) == 2
        assert data["pasos"][0]["hito_id"] == 2
        assert data["pasos"][1]["hito_id"] == 1

    def test_delete_ruta_borrado_logico(self, setup_db):
        """DELETE /rutas/{id} - Borrado lógico (activo = FALSE)."""
        payload = {
            "nombre": "Ruta Delete Test",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        create_response = client.post("/rutas", json=payload)
        ruta_id = create_response.json()["id"]

        response = client.delete(f"/rutas/{ruta_id}")
        assert response.status_code == 204

        response = client.get(f"/rutas/{ruta_id}")
        assert response.status_code == 404

    def test_adscribir_guia_a_ruta(self, setup_db):
        """POST /rutas/{id}/guias/{guia_id} - Adscribir guía funciona."""
        payload = {
            "nombre": "Ruta Guia Test",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        create_response = client.post("/rutas", json=payload)
        ruta_id = create_response.json()["id"]

        response = client.post(f"/rutas/{ruta_id}/guias/1")
        assert response.status_code == 201

        # Listar guías
        response = client.get(f"/rutas/{ruta_id}/guias")
        assert response.status_code == 200
        data = response.json()
        assert len(data) == 1
        assert data[0]["nombre"] == "Guía Test"

    def test_adscribir_guia_duplicado_falla(self, setup_db):
        """POST /rutas/{id}/guias/{guia_id} - Guía ya adscrito falla (RN-05)."""
        payload = {
            "nombre": "Ruta Guia Dup Test",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        create_response = client.post("/rutas", json=payload)
        ruta_id = create_response.json()["id"]

        client.post(f"/rutas/{ruta_id}/guias/1")
        response = client.post(f"/rutas/{ruta_id}/guias/1")
        assert response.status_code == 400, f"Esperado 400 por duplicado, se obtuvo {response.status_code}"

    def test_registrar_historial_recorrido(self, setup_db):
        """POST /rutas/{id}/historial - Registrar recorrido funciona."""
        payload = {
            "nombre": "Ruta Historial Test",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        create_response = client.post("/rutas", json=payload)
        ruta_id = create_response.json()["id"]

        response = client.post(f"/rutas/{ruta_id}/historial?visitante_id=1&completado=true")
        assert response.status_code == 201

        # Consultar historial
        response = client.get(f"/rutas/{ruta_id}/historial")
        assert response.status_code == 200
        data = response.json()
        assert len(data) == 1
        assert data[0]["visitante_id"] == 1
        assert data[0]["completado"] is True

    def test_historial_ruta_inactiva_falla(self, setup_db):
        """POST /rutas/{id}/historial - Ruta inactiva falla (RN-06)."""
        payload = {
            "nombre": "Ruta Inactiva Historial",
            "municipio_origen_id": 1,
            "tipo": "fija",
            "duracion_estimada": 120,
            "mejor_horario": "08:00",
            "nivel_dificultad": "baja",
            "pasos": [
                {"nro_orden": 1, "hito_id": 1, "parada_id": None},
                {"nro_orden": 2, "hito_id": 2, "parada_id": None},
            ]
        }
        create_response = client.post("/rutas", json=payload)
        ruta_id = create_response.json()["id"]

        # Desactivar ruta
        client.delete(f"/rutas/{ruta_id}")

        response = client.post(f"/rutas/{ruta_id}/historial?visitante_id=1&completado=true")
        assert response.status_code == 422, f"Esperado 422 por ruta inactiva, se obtuvo {response.status_code}"

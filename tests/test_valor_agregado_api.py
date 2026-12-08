import os
import psycopg2
import pytest
import pytest_asyncio
from httpx import AsyncClient, ASGITransport

TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@127.0.0.1:5433/rutas_venezuela_test")


@pytest.fixture(scope="module")
def db_conn():
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    yield conn
    conn.close()


@pytest_asyncio.fixture(scope="function")
async def async_client():
    """Async client fixture for API tests."""
    from app.main import app
    async with AsyncClient(transport=ASGITransport(app=app), base_url="http://test") as ac:
        yield ac


def setup_full_test_data(cursor):
    """Insertar datos completos para tests de API."""
    # Limpiar en orden correcto (respetando FKs)
    cursor.execute("DELETE FROM credencial_digital WHERE codigo_verificacion LIKE 'CRED-API-%';")
    cursor.execute("DELETE FROM experiencia_promocional WHERE titulo LIKE 'Exp %';")
    cursor.execute("DELETE FROM usuario_insignia WHERE visitante_id IN (SELECT id_cuenta FROM cuenta WHERE id_cuenta > 200);")
    cursor.execute("DELETE FROM perfil_gamificacion WHERE visitante_id IN (SELECT id_cuenta FROM cuenta WHERE id_cuenta > 200);")
    cursor.execute("DELETE FROM recorrido WHERE tipo_documento = 'cedula' AND numero_documento IN ('99999999', '88888888');")
    cursor.execute("DELETE FROM visita_hito WHERE tipo_documento = 'cedula' AND numero_documento IN ('99999999', '88888888');")
    cursor.execute("DELETE FROM visitante_accesibilidad WHERE tipo_documento = 'cedula' AND numero_documento IN ('99999999', '88888888');")
    cursor.execute("DELETE FROM visitante WHERE numero_documento IN ('99999999', '88888888');")
    cursor.execute("DELETE FROM cuenta WHERE id_cuenta > 200;")
    cursor.execute("DELETE FROM hito WHERE nombre_hito LIKE 'Hito %';")
    cursor.execute("DELETE FROM ruta WHERE nombre_ruta LIKE 'Ruta %';")
    cursor.execute("DELETE FROM paso_ruta WHERE nombre_ruta LIKE 'Ruta %';")
    cursor.execute("DELETE FROM paso_ruta_tramo WHERE nombre_ruta LIKE 'Ruta %';")
    cursor.execute("DELETE FROM tramo_via WHERE nombre_via LIKE 'Via %';")
    cursor.execute("DELETE FROM via WHERE nombre_via LIKE 'Via %';")
    cursor.execute("DELETE FROM parroquia WHERE nombre_parroquia LIKE 'Parroquia %';")
    cursor.execute("DELETE FROM municipio WHERE nombre_municipio LIKE 'Municipio %';")
    cursor.execute("DELETE FROM estado WHERE nombre_estado LIKE 'Estado %';")
    cursor.execute("DELETE FROM institucion WHERE rif_institucional LIKE 'J-%';")
    cursor.execute("DELETE FROM comercio WHERE rif LIKE 'J-%';")
    cursor.execute("DELETE FROM prestador WHERE id_prestador > 100;")
    cursor.execute("DELETE FROM ruta_fija WHERE nombre_ruta LIKE 'Ruta %';")
    
    # Estados, municipios, parroquias
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Estado API') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Municipio API', 'Estado API') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Parroquia API', 'Municipio API', 'Estado API') ON CONFLICT DO NOTHING;")
    
    # Vías y tramos
    cursor.execute("""
        INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
        VALUES ('Via API Sin Escalinata', 'Municipio API', 'Estado API', 'calle', 'operativa')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, longitud_m,
                               condicion_terreno, tiene_escalinata, origen_latitud, origen_longitud, origen_elevacion,
                               destino_latitud, destino_longitud, destino_elevacion,
                               nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia)
        VALUES ('Via API Sin Escalinata', 'Municipio API', 'Estado API', 1, 1000, 'asfalto', FALSE,
                10.0, -66.0, 100, 10.01, -66.01, 105,
                'Parroquia API', 'Municipio API', 'Estado API')
        ON CONFLICT DO NOTHING;
    """)
    
    cursor.execute("""
        INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
        VALUES ('Via API Con Escalinata', 'Municipio API', 'Estado API', 'calle', 'operativa')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, longitud_m,
                               condicion_terreno, tiene_escalinata, origen_latitud, origen_longitud, origen_elevacion,
                               destino_latitud, destino_longitud, destino_elevacion,
                               nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia)
        VALUES ('Via API Con Escalinata', 'Municipio API', 'Estado API', 1, 1000, 'asfalto', TRUE,
                10.0, -66.0, 100, 10.01, -66.01, 105,
                'Parroquia API', 'Municipio API', 'Estado API')
        ON CONFLICT DO NOTHING;
    """)
    
    # Rutas
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta API Accesible', 'Municipio API', 'Estado API', 'Desc', '08:00', 'facil')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta API Con Escalinata', 'Municipio API', 'Estado API', 'Desc', '08:00', 'moderado')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta API Sin Completar', 'Municipio API', 'Estado API', 'Desc', '08:00', 'facil')
        ON CONFLICT DO NOTHING;
    """)
    
    # Hitos
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito API Normal', 'Parroquia API', 'Municipio API', 'Estado API', 'Desc',
                'disponible', TRUE, 'bueno', 10.0, -66.0, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    
    # Pasos de ruta
    cursor.execute("""
        INSERT INTO paso_ruta (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, modo_traslado, tiempo_estimado_min,
                               nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        VALUES ('Ruta API Accesible', 'Municipio API', 'Estado API', 1, 'a_pie', 30,
                'Hito API Normal', 'Parroquia API', 'Municipio API', 'Estado API')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO paso_ruta_tramo (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, orden_tramo)
        VALUES ('Ruta API Accesible', 'Municipio API', 'Estado API', 1, 'Via API Sin Escalinata', 'Municipio API', 'Estado API', 1, 1)
        ON CONFLICT DO NOTHING;
    """)
    
    cursor.execute("""
        INSERT INTO paso_ruta (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, modo_traslado, tiempo_estimado_min,
                               nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        VALUES ('Ruta API Con Escalinata', 'Municipio API', 'Estado API', 1, 'a_pie', 30,
                'Hito API Normal', 'Parroquia API', 'Municipio API', 'Estado API')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO paso_ruta_tramo (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, orden_tramo)
        VALUES ('Ruta API Con Escalinata', 'Municipio API', 'Estado API', 1, 'Via API Con Escalinata', 'Municipio API', 'Estado API', 1, 1)
        ON CONFLICT DO NOTHING;
    """)
    
    cursor.execute("""
        INSERT INTO paso_ruta (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, modo_traslado, tiempo_estimado_min,
                               nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        VALUES ('Ruta API Sin Completar', 'Municipio API', 'Estado API', 1, 'a_pie', 30,
                'Hito API Normal', 'Parroquia API', 'Municipio API', 'Estado API')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO paso_ruta_tramo (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, orden_tramo)
        VALUES ('Ruta API Sin Completar', 'Municipio API', 'Estado API', 1, 'Via API Sin Escalinata', 'Municipio API', 'Estado API', 1, 1)
        ON CONFLICT DO NOTHING;
    """)
    
    # Institución y comercio
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('$2b$12$izSRGPAmIGRl08eatkreYOVk1lP//JACi8mfacI.aSr5EEEa2zwUq', 'INSTITUCION') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id_cuenta FROM cuenta WHERE tipo_miembro = 'INSTITUCION' LIMIT 1;")
    inst_cid = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO institucion (rif_institucional, denominacion_oficial, nivel_territorial, funcionario_enlace, decreto_adscripcion, password_hash, activo, id_cuenta)
        VALUES ('J-33333333-3', 'Inst API', 'estadal', 'Juan', 'Dec 1', '$2b$12$izSRGPAmIGRl08eatkreYOVk1lP//JACi8mfacI.aSr5EEEa2zwUq', TRUE, %s)
        ON CONFLICT DO NOTHING;
    """, (inst_cid,))
    
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('$2b$12$izSRGPAmIGRl08eatkreYOVk1lP//JACi8mfacI.aSr5EEEa2zwUq', 'COMERCIO') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id_cuenta FROM cuenta WHERE tipo_miembro = 'COMERCIO' LIMIT 1;")
    com_cid = cursor.fetchone()[0]
    cursor.execute("INSERT INTO prestador (tipo_miembro) VALUES ('COMERCIO') RETURNING id_prestador;")
    prestador_id = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO comercio (rif, razon_social, categoria_comercial, aforo, nro_permiso_sanitario, cuenta_bancaria,
                              latitud, longitud, elevacion, nombre_parroquia, nombre_municipio, nombre_estado,
                              password_hash, activo, id_cuenta, id_prestador)
        VALUES ('J-44444444-4', 'Comercio API', 'gastronomico', 50, 'PERM-1', 'CUENTA-1',
                10.0, -66.0, 100, 'Parroquia API', 'Municipio API', 'Estado API',
                '$2b$12$izSRGPAmIGRl08eatkreYOVk1lP//JACi8mfacI.aSr5EEEa2zwUq', TRUE, %s, %s)
        ON CONFLICT DO NOTHING;
    """, (com_cid, prestador_id))
    
    # Ruta fija
    cursor.execute("""
        INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora)
        VALUES ('Ruta API Accesible', 'Municipio API', 'Estado API', 'J-33333333-3')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora)
        VALUES ('Ruta API Con Escalinata', 'Municipio API', 'Estado API', 'J-33333333-3')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora)
        VALUES ('Ruta API Sin Completar', 'Municipio API', 'Estado API', 'J-33333333-3')
        ON CONFLICT DO NOTHING;
    """)
    
    # Visitantes con sesión - obtener id_cuenta reales
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('$2b$12$izSRGPAmIGRl08eatkreYOVk1lP//JACi8mfacI.aSr5EEEa2zwUq', 'VISITANTE') RETURNING id_cuenta;")
    vid_999 = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen,
                              idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, id_cuenta)
        VALUES ('cedula', '99999999', 'Visitor Gamificado', 'Test', 'Venezuela', 'español', '0412-0000000', 'O+', '$2b$12$izSRGPAmIGRl08eatkreYOVk1lP//JACi8mfacI.aSr5EEEa2zwUq', %s)
        ON CONFLICT DO NOTHING;
    """, (vid_999,))
    
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('$2b$12$izSRGPAmIGRl08eatkreYOVk1lP//JACi8mfacI.aSr5EEEa2zwUq', 'VISITANTE') RETURNING id_cuenta;")
    vid_888 = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen,
                              idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, id_cuenta)
        VALUES ('cedula', '88888888', 'Visitor Recomendaciones', 'Test', 'Venezuela', 'español', '0412-0000000', 'O+', '$2b$12$izSRGPAmIGRl08eatkreYOVk1lP//JACi8mfacI.aSr5EEEa2zwUq', %s)
        ON CONFLICT DO NOTHING;
    """, (vid_888,))
    
    # Datos de gamificación para visitante 99999999 (usando id_cuenta real)
    cursor.execute("INSERT INTO perfil_gamificacion (visitante_id, puntos_totales, nivel) VALUES (%s, 150, 'Viajero Experto') ON CONFLICT (visitante_id) DO UPDATE SET puntos_totales = 150, nivel = 'Viajero Experto';", (vid_999,))
    cursor.execute("INSERT INTO insignia (id, nombre, descripcion, puntos_requeridos) VALUES (99, 'Test Badge', 'Test', 100) ON CONFLICT (id) DO NOTHING;")
    cursor.execute("INSERT INTO usuario_insignia (visitante_id, insignia_id, fecha_obtencion) VALUES (%s, 99, NOW()) ON CONFLICT DO NOTHING;", (vid_999,))
    
    # Recorrido completado para visitante 99999999 (gana 50 XP)
    cursor.execute("""
        INSERT INTO recorrido (tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
                               fecha_hora_inicio, fecha_hora_fin, completado)
        VALUES ('cedula', '99999999', 'Ruta API Accesible', 'Municipio API', 'Estado API', NOW() - INTERVAL '2 hours', NOW(), TRUE)
        ON CONFLICT DO NOTHING;
    """)
    
    # Accesibilidad para visitante 88888888 (silla de ruedas)
    cursor.execute("""
        INSERT INTO visitante_accesibilidad (tipo_documento, numero_documento, necesidad_accesibilidad)
        VALUES ('cedula', '88888888', 'silla_de_ruedas')
        ON CONFLICT DO NOTHING;
    """)
    
    # Credenciales para visitante 99999999 (usando id_cuenta real)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, fecha_hora_canje,
                                         visitante_id, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
                                         rif_comercio, activo)
        VALUES ('CRED-API-EMITIDA', NOW() + INTERVAL '1 day', 100.00, 1, 'emitido', NULL,
                %s, 'Hito API Normal', 'Parroquia API', 'Municipio API', 'Estado API', NULL, TRUE)
        ON CONFLICT DO NOTHING;
    """, (vid_999,))
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, fecha_hora_canje,
                                         visitante_id, rif_comercio, activo)
        VALUES ('CRED-API-CANJEADA', NOW() - INTERVAL '1 day', 50.00, 1, 'canjeado', NOW(),
                %s, 'J-44444444-4', TRUE)
        ON CONFLICT DO NOTHING;
    """, (vid_999,))
    
    # Experiencias promocionales
    cursor.execute("""
        INSERT INTO experiencia_promocional (titulo, fecha_activacion, descripcion, precio_total, cupo_maximo, porcentaje_descuento,
                                             fecha_vencimiento, codigo_promocional, rif_comercio, nombre_ruta, nombre_municipio, nombre_estado)
        VALUES ('Exp API Vigente', CURRENT_DATE - INTERVAL '1 day', 'Desc', 200.00, 10, 20.0,
                CURRENT_DATE + INTERVAL '10 day', 'PROMO-API-1', 'J-44444444-4', 'Ruta API Accesible', 'Municipio API', 'Estado API')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO experiencia_promocional (titulo, fecha_activacion, descripcion, precio_total, cupo_maximo, porcentaje_descuento,
                                             fecha_vencimiento, codigo_promocional, rif_comercio, nombre_ruta, nombre_municipio, nombre_estado)
        VALUES ('Exp API Vencida', CURRENT_DATE - INTERVAL '20 day', 'Desc', 150.00, 5, 10.0,
                CURRENT_DATE - INTERVAL '5 day', 'PROMO-API-2', 'J-44444444-4', 'Ruta API Accesible', 'Municipio API', 'Estado API')
        ON CONFLICT DO NOTHING;
    """)


@pytest.mark.asyncio
async def test_gamificacion_perfil_endpoint(async_client, db_conn):
    """Test GET /gamificacion/perfil retorna perfil con puntos e insignias."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/31_schema_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/32_integrity_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/33_inserts_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    
    setup_full_test_data(cursor)
    cursor.close()
    
    # Login como visitante 99999999
    login_resp = await async_client.post("/auth/login", data={
        "identificador": "cedula:99999999",
        "password": "hash"
    })
    assert login_resp.status_code == 200
    
    # Obtener perfil de gamificación
    resp = await async_client.get("/gamificacion/perfil")
    assert resp.status_code == 200
    data = resp.json()
    
    assert "puntos_totales" in data
    assert "nivel" in data
    assert "insignias" in data
    assert isinstance(data["insignias"], list)
    assert "progreso_siguiente_nivel" in data


@pytest.mark.asyncio
async def test_recomendaciones_endpoint(async_client, db_conn):
    """Test GET /recomendaciones filtra por accesibilidad e incidencias."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/31_schema_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/32_integrity_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/33_inserts_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    
    setup_full_test_data(cursor)
    cursor.close()
    
    # Login como visitante 88888888 (silla de ruedas)
    login_resp = await async_client.post("/auth/login", data={
        "identificador": "cedula:88888888",
        "password": "hash"
    })
    assert login_resp.status_code == 200
    
    # Obtener recomendaciones
    resp = await async_client.get("/recomendaciones")
    assert resp.status_code == 200
    data = resp.json()
    
    # Debe ser lista
    assert isinstance(data, list)
    # No debe incluir 'Ruta API Con Escalinata' por accesibilidad
    nombres = [r["nombre_ruta"] for r in data]
    assert "Ruta API Con Escalinata" not in nombres
    # No debe incluir 'Ruta API Accesible' porque ya la completó el otro visitante (pero este visitante no)
    # Visitante 88888888 no ha completado ninguna, así que debería ver 'Ruta API Accesible' y 'Ruta API Sin Completar'


@pytest.mark.asyncio
async def test_wallet_endpoint(async_client, db_conn):
    """Test GET /wallet retorna credenciales emitidas y experiencias vigentes."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/31_schema_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/32_integrity_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/33_inserts_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    
    setup_full_test_data(cursor)
    cursor.close()
    
    # Login como visitante 99999999
    login_resp = await async_client.post("/auth/login", data={
        "identificador": "cedula:99999999",
        "password": "hash"
    })
    assert login_resp.status_code == 200
    
    # Obtener wallet
    resp = await async_client.get("/wallet")
    assert resp.status_code == 200
    data = resp.json()
    
    assert "credenciales" in data
    assert "experiencias_promocionales" in data
    assert isinstance(data["credenciales"], list)
    assert isinstance(data["experiencias_promocionales"], list)
    
    # Solo credenciales en estado 'emitido'
    for cred in data["credenciales"]:
        assert cred["estado"] == "emitido"
    
    # Solo experiencias vigentes
    from datetime import date
    for exp in data["experiencias_promocionales"]:
        assert exp["fecha_vencimiento"] >= str(date.today())


@pytest.mark.asyncio
async def test_endpoints_require_auth(async_client):
    """Test que los endpoints requieren autenticación."""
    resp = await async_client.get("/gamificacion/perfil")
    assert resp.status_code == 401
    
    resp = await async_client.get("/recomendaciones")
    assert resp.status_code == 401
    
    resp = await async_client.get("/wallet")
    assert resp.status_code == 401

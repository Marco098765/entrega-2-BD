"""
Tests for credencial_digital module (Module 007).
Tests database schema, constraints, and triggers for credenciales digital.
"""
import os

import pytest
import psycopg2

TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@127.0.0.1:5433/rutas_venezuela_test")

# Hash de prueba para contraseña "test123" usando bcrypt
TEST_PASSWORD_HASH = "$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S"


@pytest.fixture(scope="module")
def db_conn():
    """Create a database connection for the test module."""
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    yield conn
    conn.close()


@pytest.fixture(scope="module")
def setup_reference_data(db_conn):
    """Set up reference data needed for credencial_digital tests."""
    cursor = db_conn.cursor()
    
    # Insert estado, municipio, parroquia
    cursor.execute("""
        INSERT INTO estado (nombre_estado) VALUES 
        ('TestEstado'), ('Miranda'), ('Distrito Capital')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES 
        ('TestMunicipio', 'TestEstado'), ('Sucre', 'Miranda'), ('Libertador', 'Distrito Capital')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES 
        ('TestParroquia', 'TestMunicipio', 'TestEstado'), ('Petare', 'Sucre', 'Miranda'), ('El Recreo', 'Libertador', 'Distrito Capital')
        ON CONFLICT DO NOTHING;
    """)
    
    # Insert hito with horario_visita (lunes 08:00-18:00)
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion, estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', 'Hito test', 'disponible', FALSE, 'bueno', 10.0, -66.0, 50.0)
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO horario_visita (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, dia_semana, hora_apertura, hora_cierre)
        VALUES ('TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', 'lunes', '08:00', '18:00')
        ON CONFLICT DO NOTHING;
    """)
    
    # Insert another hito for FK tests
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion, estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('TestHitoFK', 'TestParroquia', 'TestMunicipio', 'TestEstado', 'Hito de prueba', 'disponible', FALSE, 'bueno', 10.0, -66.0, 50.0)
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO horario_visita (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, dia_semana, hora_apertura, hora_cierre)
        VALUES ('TestHitoFK', 'TestParroquia', 'TestMunicipio', 'TestEstado', 'lunes', '08:00', '18:00')
        ON CONFLICT DO NOTHING;
    """)
    
    # Insert cuenta, prestador, comercio with horario_comercial
    cursor.execute("""
        WITH c AS (
            INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'COMERCIO') RETURNING id_cuenta
        ), p AS (
            INSERT INTO prestador (tipo_miembro) VALUES ('COMERCIO') RETURNING id_prestador
        ), com AS (
            INSERT INTO comercio (rif, razon_social, categoria_comercial, aforo, nro_permiso_sanitario, cuenta_bancaria, latitud, longitud, elevacion, nombre_parroquia, nombre_municipio, nombre_estado, password_hash, activo, id_cuenta, id_prestador)
            SELECT 'J-12345678', 'Comercio Test', 'gastronomico', 50, 'PERMISO123', 'CUENTA123', 10.0, -66.0, 50.0, 'TestParroquia', 'TestMunicipio', 'TestEstado', %s, TRUE, c.id_cuenta, p.id_prestador
            FROM c, p
        )
        INSERT INTO comercio_horario (rif, dia_semana, hora_apertura, hora_cierre)
        VALUES ('J-12345678', 'lunes', '08:00', '18:00')
        ON CONFLICT DO NOTHING;
    """, (TEST_PASSWORD_HASH,))
    
    # Insert another comercio for FK tests
    cursor.execute("""
        WITH c AS (
            INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash2', 'COMERCIO') RETURNING id_cuenta
        ), p AS (
            INSERT INTO prestador (tipo_miembro) VALUES ('COMERCIO') RETURNING id_prestador
        ), com AS (
            INSERT INTO comercio (rif, razon_social, categoria_comercial, aforo, nro_permiso_sanitario, cuenta_bancaria, latitud, longitud, elevacion, nombre_parroquia, nombre_municipio, nombre_estado, password_hash, activo, id_cuenta, id_prestador)
            SELECT 'J-99999999', 'Comercio FK', 'gastronomico', 50, 'PERMISO999', 'CUENTA999', 10.0, -66.0, 50.0, 'TestParroquia', 'TestMunicipio', 'TestEstado', %s, TRUE, c.id_cuenta, p.id_prestador
            FROM c, p
        )
        INSERT INTO comercio_horario (rif, dia_semana, hora_apertura, hora_cierre)
        VALUES ('J-99999999', 'lunes', '09:00', '18:00')
        ON CONFLICT DO NOTHING;
    """, (TEST_PASSWORD_HASH,))
    
    # Insert guia for XOR tests (need cuenta and prestador)
    cursor.execute("""
        WITH c AS (
            INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash_guia', 'GUIA') RETURNING id_cuenta
        ), p AS (
            INSERT INTO prestador (tipo_miembro) VALUES ('GUIA') RETURNING id_prestador
        ), g AS (
            INSERT INTO guia (nro_rtn, codigo_licencia, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_geografica_asignada, password_hash, activo, id_cuenta, id_prestador)
            SELECT 'GU-001', 'LIC-001', 'Certificado', 5, 100.0, 'TestEstado', %s, TRUE, c.id_cuenta, p.id_prestador
            FROM c, p
        )
        SELECT 1;
    """, (TEST_PASSWORD_HASH,))
    
    # Insert visitante for FK tests
    cursor.execute("""
        WITH c AS (
            INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash_visitante', 'VISITANTE') RETURNING id_cuenta
        )
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, activo, id_cuenta)
        SELECT 'cedula', 'V-12345678', 'Test', 'User', 'Venezuela', 'español', '0412-3456789', 'O+', %s, TRUE, c.id_cuenta
        FROM c
        ON CONFLICT DO NOTHING;
    """, (TEST_PASSWORD_HASH,))
    
    cursor.close()
    yield
    # Cleanup reference data after all tests
    cursor = db_conn.cursor()
    cursor.execute("DELETE FROM credencial_digital")
    cursor.execute("DELETE FROM guia")
    cursor.execute("DELETE FROM comercio")
    cursor.execute("DELETE FROM comercio_horario")
    cursor.execute("DELETE FROM prestador WHERE tipo_miembro IN ('COMERCIO', 'GUIA')")
    cursor.execute("DELETE FROM cuenta WHERE tipo_miembro IN ('COMERCIO', 'GUIA', 'VISITANTE')")
    cursor.execute("DELETE FROM hito WHERE nombre_hito IN ('TestHito', 'TestHitoFK', 'TestHitoLibre')")
    cursor.execute("DELETE FROM horario_visita WHERE nombre_hito IN ('TestHito', 'TestHitoFK', 'TestHitoLibre')")
    cursor.execute("DELETE FROM visitante WHERE numero_documento = 'V-12345678'")
    cursor.execute("DELETE FROM parroquia WHERE nombre_parroquia IN ('TestParroquia', 'Petare', 'El Recreo')")
    cursor.execute("DELETE FROM municipio WHERE nombre_municipio IN ('TestMunicipio', 'Sucre', 'Libertador')")
    cursor.execute("DELETE FROM estado WHERE nombre_estado IN ('TestEstado', 'Miranda', 'Distrito Capital')")
    cursor.close()


@pytest.fixture
def clean_credenciales(db_conn):
    """Clean credencial_digital table before and after each test."""
    cursor = db_conn.cursor()
    cursor.execute("DELETE FROM credencial_digital")
    cursor.close()
    yield
    cursor = db_conn.cursor()
    cursor.execute("DELETE FROM credencial_digital")
    cursor.close()


# ── DDL ──────────────────────────────────────────────────────────────────

def test_ddl_credencial_digital_table_structure(db_conn, clean_credenciales, setup_reference_data):
    """Test: la tabla credencial_digital existe tras ejecutar el DDL."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("""
        SELECT count(*) FROM information_schema.columns
        WHERE table_name = 'credencial_digital'
    """)
    count = cursor.fetchone()[0]
    assert count > 0, "La tabla credencial_digital no existe"
    cursor.close()


# ── CHECK constraints ────────────────────────────────────────────────────

def test_check_estado_pase(db_conn, clean_credenciales, setup_reference_data):
    """Test: CHECK constraint que valida que el estado sea válido (RN-1)."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar credencial con estado 'emitido' (debe pasar) - fecha_hora_canje debe ser NULL para emitido
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('CK001', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # Intentar insertar con estado 'invalido' (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
            VALUES ('CK002', '2025-01-06 10:00:00', 50.00, 2, 'invalido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
        """)
        assert False, "Debería fallar por estado inválido"
    except psycopg2.errors.CheckViolation as e:
        assert "estado" in str(e).lower() or "rango" in str(e).lower(), \
            f"Excepción inesperada para estado invalido: {e}"

    cursor.close()


def test_check_xor_tipo(db_conn, clean_credenciales, setup_reference_data):
    """Test: CHECK constraint XOR (hito XOR comercio XOR guía) (RN-2)."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Con hito (debe pasar, sin comercio ni guía) - fecha_hora_canje NULL para emitido
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('CK010', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # Con comercio (debe pasar, sin hito ni guía)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, rif_comercio, activo)
        VALUES ('CK011', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'J-12345678', TRUE)
    """)

    # Con guía (debe pasar, sin hito ni comercio)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, nro_rtn_guia, codigo_licencia_guia, activo, fecha_hora_canje)
        VALUES ('CK012', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'GU-001', 'LIC-001', TRUE, NULL)
    """)

    # Sin ninguno (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, activo)
            VALUES ('CK013', '2025-01-06 10:00:00', 50.00, 2, 'emitido', TRUE)
        """)
        assert False, "Debería fallar por falta de tipo"
    except psycopg2.errors.CheckViolation as e:
        assert "xor" in str(e).lower() or "hito" in str(e).lower() or "comercio" in str(e).lower() or "guia" in str(e).lower(), \
            f"Excepción inesperada para XOR tipo: {e}"

    # Con hito y comercio a la vez (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, rif_comercio, activo)
            VALUES ('CK014', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'J-12345678', TRUE)
        """)
        assert False, "Debería fallar con hito y comercio"
    except psycopg2.errors.CheckViolation as e:
        assert "xor" in str(e).lower() or "hito" in str(e).lower() or "comercio" in str(e).lower(), \
            f"Excepción inesperada con hito y comercio: {e}"

    cursor.close()


def test_check_canje_fecha(db_conn, clean_credenciales, setup_reference_data):
    """Test: CHECK constraint canjeado ⇔ fecha_hora_canje NOT NULL (RN-3)."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # canjeado con fecha_hora_canje NOT NULL (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('CK020', '2025-01-06 10:00:00', 50.00, 2, 'canjeado', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, '2025-01-06 10:00:00')
    """)

    # canjeado con fecha_hora_canje NULL (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
            VALUES ('CK021', '2025-01-06 10:00:00', 50.00, 2, 'canjeado', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
        """)
        assert False, "Debería fallar con canjeado y fecha NULL"
    except psycopg2.errors.CheckViolation as e:
        assert "canjeado" in str(e).lower() or "fecha" in str(e).lower() or "null" in str(e).lower(), \
            f"Excepción inesperada para canjeado+NULL: {e}"

    # emitido con fecha_hora_canje NULL (debe pasar - es el estado inicial)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('CK022', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    cursor.close()


def test_check_beneficiarios(db_conn, clean_credenciales, setup_reference_data):
    """Test: CHECK constraint beneficiarios >= 1 (RN-4)."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # beneficiarios = 1 (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('CK030', '2025-01-06 10:00:00', 50.00, 1, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # beneficiarios = 0 (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
            VALUES ('CK031', '2025-01-06 10:00:00', 50.00, 0, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
        """)
        assert False, "Debería fallar por beneficiarios = 0"
    except psycopg2.errors.CheckViolation as e:
        assert "beneficiario" in str(e).lower() or "mayor" in str(e).lower() or ">= 1" in str(e).lower(), \
            f"Excepción inesperada para beneficiarios 0: {e}"

    # beneficiarios = 5 (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('CK032', '2025-01-06 10:00:00', 50.00, 5, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # beneficiarios = -1 (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
            VALUES ('CK033', '2025-01-06 10:00:00', 50.00, -1, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
        """)
        assert False, "Debería fallar por beneficiarios negativo"
    except psycopg2.errors.CheckViolation as e:
        assert "beneficiario" in str(e).lower() or "positiv" in str(e).lower() or ">= 1" in str(e).lower(), \
            f"Excepción inesperada para beneficiarios -1: {e}"

    cursor.close()


def test_check_monto(db_conn, clean_credenciales, setup_reference_data):
    """Test: CHECK constraint monto >= 0 (RN-5)."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # monto = 0 (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('CK040', '2025-01-06 10:00:00', 0, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # monto = 10 (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('CK041', '2025-01-06 10:00:00', 10.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # monto = -1 (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
            VALUES ('CK042', '2025-01-06 10:00:00', -10.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
        """)
        assert False, "Debería fallar por monto negativo"
    except psycopg2.errors.CheckViolation as e:
        assert "monto" in str(e).lower() or "positiv" in str(e).lower() or ">= 0" in str(e).lower(), \
            f"Excepción inesperada para monto -10: {e}"

    cursor.close()


# ── Triggers ────────────────────────────────────────────────────────────

def test_trigger_canje_horario_valido(db_conn, clean_credenciales, setup_reference_data):
    """Test Trigger: canje válido dentro del horario del hito (RN-05)."""
    cursor = db_conn.cursor()

    # Insertar credencial en estado 'emitido' sin fecha_hora_canje (trigger la asignará al canjear)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('TG001', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # Canjear - cambiar estado a 'canjeado', el trigger validará horario y asignará NOW()
    cursor.execute("""
        UPDATE credencial_digital SET estado = 'canjeado' WHERE codigo_verificacion = 'TG001'
    """)

    cursor.execute("SELECT estado, fecha_hora_canje FROM credencial_digital WHERE codigo_verificacion = 'TG001'")
    row = cursor.fetchone()
    assert row[0] == 'canjeado'
    assert row[1] is not None, "fecha_hora_canje debe ser asignada por el trigger"

    cursor.close()


def test_trigger_canje_fuera_horario(db_conn, clean_credenciales, setup_reference_data):
    """Test Trigger: canje fuera del horario del hito falla (RN-05)."""
    cursor = db_conn.cursor()

    # Insertar credencial en estado 'emitido'
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('TG002', '2025-01-05 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # Intentar canjear fuera de horario (domingo 10:00, horario solo lunes)
    try:
        cursor.execute("""
            UPDATE credencial_digital SET estado = 'canjeado' WHERE codigo_verificacion = 'TG002'
        """)
        assert False, "Debería fallar por fuera de horario"
    except psycopg2.errors.RaiseException as e:
        assert 'Canje fuera del horario' in str(e)

    cursor.close()


def test_trigger_canje_hito_libre_acceso(db_conn, clean_credenciales, setup_reference_data):
    """Test Trigger: hito con libre_acceso permite canje a cualquier hora."""
    cursor = db_conn.cursor()

    # Crear un hito SIN horarios y con libre_acceso = TRUE
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion, estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('TestHitoLibre', 'TestParroquia', 'TestMunicipio', 'TestEstado', 'Hito libre', 'disponible', TRUE, 'bueno', 10.0, -66.0, 50.0)
        ON CONFLICT DO NOTHING
    """)

    # Insertar credencial para hito de libre acceso
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('TG003', '2025-01-05 10:00:00', 50.00, 2, 'emitido', 'TestHitoLibre', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # Canjear a cualquier hora (incluso domingo, que no tendría horario)
    cursor.execute("""
        UPDATE credencial_digital SET estado = 'canjeado' WHERE codigo_verificacion = 'TG003'
    """)

    cursor.execute("SELECT estado, fecha_hora_canje FROM credencial_digital WHERE codigo_verificacion = 'TG003'")
    row = cursor.fetchone()
    assert row[0] == 'canjeado'
    assert row[1] is not None

    # Cleanup
    cursor.execute("DELETE FROM credencial_digital WHERE codigo_verificacion = 'TG003'")
    cursor.execute("DELETE FROM hito WHERE nombre_hito = 'TestHitoLibre'")
    cursor.close()


def test_trigger_canje_comercio_horario(db_conn, clean_credenciales, setup_reference_data):
    """Test Trigger: canje en comercio valida horario_comercial (RN-05)."""
    cursor = db_conn.cursor()

    # Insertar credencial para comercio
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, rif_comercio, activo)
        VALUES ('TG004', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'J-12345678', TRUE)
    """)

    # Canjear dentro del horario (hora 10:00, dentro de 08:00-18:00)
    cursor.execute("""
        UPDATE credencial_digital SET estado = 'canjeado' WHERE codigo_verificacion = 'TG004'
    """)

    cursor.execute("SELECT estado, fecha_hora_canje FROM credencial_digital WHERE codigo_verificacion = 'TG004'")
    row = cursor.fetchone()
    assert row[0] == 'canjeado'
    assert row[1] is not None

    cursor.close()


def test_trigger_canje_solo_desde_emitido(db_conn, clean_credenciales, setup_reference_data):
    """Test Trigger: solo se puede canjear desde estado 'emitido' (RN-06)."""
    cursor = db_conn.cursor()

    # Insertar credencial en estado 'canjeado' directamente
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('TG005', '2025-01-06 10:00:00', 50.00, 2, 'canjeado', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, '2025-01-06 10:00:00')
    """)

    # Intentar cambiar a 'emitido' (el trigger debe poner fecha_hora_canje = NULL)
    cursor.execute("""
        UPDATE credencial_digital SET estado = 'emitido' WHERE codigo_verificacion = 'TG005'
    """)

    cursor.execute("SELECT estado, fecha_hora_canje FROM credencial_digital WHERE codigo_verificacion = 'TG005'")
    row = cursor.fetchone()
    assert row[0] == 'emitido'
    assert row[1] is None, "fecha_hora_canje debe ser NULL al volver a emitido"

    cursor.close()


def test_trigger_fecha_hora_canje_auto(db_conn, clean_credenciales, setup_reference_data):
    """Test Trigger: al canjear, fecha_hora_canje se asigna automáticamente a NOW()."""
    cursor = db_conn.cursor()

    # Insertar credencial en estado 'emitido' sin fecha_hora_canje
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('TG007', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # Cambiar estado a 'canjeado' - el trigger debe asignar NOW() a fecha_hora_canje
    cursor.execute("""
        UPDATE credencial_digital SET estado = 'canjeado' WHERE codigo_verificacion = 'TG007'
    """)

    cursor.execute("SELECT estado, fecha_hora_canje FROM credencial_digital WHERE codigo_verificacion = 'TG007'")
    row = cursor.fetchone()
    assert row[0] == 'canjeado'
    assert row[1] is not None, "fecha_hora_canje debe ser NOW() después del canje"

    cursor.close()


def test_trigger_reset_fecha_canje_al_cambiar_estado(db_conn, clean_credenciales, setup_reference_data):
    """Test Trigger: al cambiar estado de 'canjeado' a 'emitido', fecha_hora_canje se reinicia a NULL."""
    cursor = db_conn.cursor()

    # Insertar credencial en estado 'canjeado' con fecha_hora_canje
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('TG008', '2025-01-06 10:00:00', 50.00, 2, 'canjeado', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, '2025-01-06 10:00:00')
    """)

    # Cambiar estado de 'canjeado' a 'emitido' - el trigger debe poner fecha_hora_canje = NULL
    cursor.execute("""
        UPDATE credencial_digital SET estado = 'emitido' WHERE codigo_verificacion = 'TG008'
    """)

    cursor.execute("SELECT estado, fecha_hora_canje FROM credencial_digital WHERE codigo_verificacion = 'TG008'")
    row = cursor.fetchone()
    assert row[0] == 'emitido'
    assert row[1] is None, "fecha_hora_canje debe ser NULL al volver a emitido"

    cursor.close()


# ── Foreign keys ────────────────────────────────────────────────────────

def test_fk_credencial_digital_visitante(db_conn, clean_credenciales, setup_reference_data):
    """Test: FK credencial_digital → visitante."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar credencial con FK a visitante (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje, visitante_id)
        VALUES ('FK001', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL,
                (SELECT id_cuenta FROM visitante WHERE numero_documento = 'V-12345678'))
    """)

    # Insertar credencial con FK inexistente (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
            VALUES ('FK002', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'HitoInexistente', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
        """)
        assert False, "Debería fallar por FK a hito inexistente"
    except psycopg2.errors.ForeignKeyViolation as e:
        assert "credencial_digital" in str(e).lower() or "hito" in str(e).lower(), \
            f"Excepción inesperada para FK: {e}"

    cursor.close()


def test_fk_credencial_digital_hito(db_conn, clean_credenciales, setup_reference_data):
    """Test: FK credencial_digital → hito."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar credencial con FK a hito (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('FK002', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHitoFK', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # Insertar credencial con FK a hito inexistente (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
            VALUES ('FK003', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'HitoInexistente', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
        """)
        assert False, "Debería fallar por FK a hito inexistente"
    except psycopg2.errors.ForeignKeyViolation as e:
        assert "credencial_digital" in str(e).lower() or "hito" in str(e).lower(), \
            f"Excepción inesperada para FK: {e}"

    cursor.close()


def test_fk_credencial_digital_comercio(db_conn, clean_credenciales, setup_reference_data):
    """Test: FK credencial_digital → comercio."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar credencial con FK a comercio (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, rif_comercio, activo)
        VALUES ('FK004', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'J-99999999', TRUE)
    """)

    # Insertar credencial con FK a comercio inexistente (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, rif_comercio, activo)
            VALUES ('FK005', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'J-88888888', TRUE)
        """)
        assert False, "Debería fallar por FK a comercio inexistente"
    except psycopg2.errors.ForeignKeyViolation as e:
        assert "credencial_digital" in str(e).lower() or "comercio" in str(e).lower(), \
            f"Excepción inesperada para FK: {e}"

    cursor.close()


# ── Unique constraint ───────────────────────────────────────────────────

def test_unique_codigo_verificacion(db_conn, clean_credenciales, setup_reference_data):
    """Test: constraint unique en codigo_verificacion."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/functions.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar credencial con codigo_verificacion único (debe pasar)
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
        VALUES ('UNIQUE01', '2025-01-06 10:00:00', 50.00, 2, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
    """)

    # Intentar insertar otro con mismo codigo_verificacion (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito, activo, fecha_hora_canje)
            VALUES ('UNIQUE01', '2025-01-06 10:00:00', 30.00, 1, 'emitido', 'TestHito', 'TestParroquia', 'TestMunicipio', 'TestEstado', TRUE, NULL)
        """)
        assert False, "Debería fallar por codigo_verificacion duplicado"
    except psycopg2.errors.UniqueViolation as e:
        assert "codigo_verificacion" in str(e).lower() or "unique" in str(e).lower(), \
            f"Excepción inesperada para unique: {e}"

    cursor.close()
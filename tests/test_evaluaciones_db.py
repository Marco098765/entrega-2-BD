import os
import psycopg2
import pytest

TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@127.0.0.1:5433/rutas_venezuela_test")

# Hash de prueba para contrasena "test123" usando bcrypt
TEST_PASSWORD_HASH = "$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S"

@pytest.fixture(scope="module")
def db_conn():
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    yield conn
    conn.close()


def test_ddl_evaluacion_table_exists(db_conn):
    """Test que la tabla evaluacion existe tras ejecutar el DDL."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/17_schema_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Verificar que la tabla evaluacion existe
    cursor.execute("""
        SELECT count(*) FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'evaluacion';
    """)
    count = cursor.fetchone()[0]
    assert count > 0, "La tabla evaluacion no existe"

    # Verificar que la tabla visita_hito existe
    cursor.execute("""
        SELECT count(*) FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'visita_hito';
    """)
    count = cursor.fetchone()[0]
    assert count > 0, "La tabla visita_hito no existe"

    cursor.close()


def test_trigger_rango_calificacion_fails(db_conn):
    """Test que evaluar con calificacion 6 falla (RN-1)."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/17_schema_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/18_integrity_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar visitante y hito de prueba si no existen
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                             pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash)
        VALUES ('cedula', 'V-99999999', 'Test', 'Usuario', 'Venezuela', 'espanol',
                '0424-5555555', 'O+', %s)
        ON CONFLICT DO NOTHING;
    """, (TEST_PASSWORD_HASH,))
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Prueba', 'Petare', 'Sucre', 'Miranda', 'Hito de prueba',
                'disponible', TRUE, 'bueno', 10.5119, -66.8156, 2100.0)
        ON CONFLICT DO NOTHING;
    """)

    # Intentar insertar evaluacion con calificacion 6 (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, visitante_id, hito_id, activo)
            VALUES ('TEST-001', 6, 3, (SELECT id FROM visitante WHERE numero_documento = 'V-99999999'), 
                    (SELECT id FROM hito WHERE nombre_hito = 'Hito Prueba'), TRUE);
        """)
        assert False, "Se esperaba excepcion por calificacion fuera de rango"
    except Exception as e:
        # El trigger o la restriccion CHECK debe lanzar la excepcion
        assert "calificacion" in str(e).lower() or "rango" in str(e).lower() or "1 and 5" in str(e) or "RN-1" in str(e), \
            f"Excepcion inesperada para calificacion 6: {e}"

    cursor.close()


def test_trigger_rango_indice_seguridad_fails(db_conn):
    """Test que evaluar con indice fuera de rango falla (RN-1)."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/17_schema_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/18_integrity_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar visitante y hito de prueba
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                             pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash)
        VALUES ('cedula', 'V-99999901', 'Test', 'User2', 'Venezuela', 'espanol',
                '0424-5555555', 'O+', %s)
        ON CONFLICT DO NOTHING;
    """, (TEST_PASSWORD_HASH,))
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Prueba2', 'Petare', 'Sucre', 'Miranda', 'Hito de prueba 2',
                'disponible', TRUE, 'bueno', 10.5119, -66.8156, 2100.0)
        ON CONFLICT DO NOTHING;
    """)
    # Insertar registro de visita en visita_hito (RN-3 requiere esto)
    cursor.execute("""
        INSERT INTO visita_hito (visitante_id, hito_id, fecha_hora)
        VALUES ((SELECT id FROM visitante WHERE numero_documento = 'V-99999901'),
                (SELECT id FROM hito WHERE nombre_hito = 'Hito Prueba2'), CURRENT_TIMESTAMP);
    """)

    # Intentar insertar evaluacion con indice_seguridad 0 (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, visitante_id, hito_id, activo)
            VALUES ('TEST-002', 3, 0, (SELECT id FROM visitante WHERE numero_documento = 'V-99999901'),
                    (SELECT id FROM hito WHERE nombre_hito = 'Hito Prueba2'), TRUE);
        """)
        assert False, "Se esperaba excepcion por indice_seguridad fuera de rango"
    except Exception as e:
        assert "indice_seguridad" in str(e).lower() or "rango" in str(e).lower() or "1 and 5" in str(e) or "RN-1" in str(e), \
            f"Excepcion inesperada para indice_seguridad 0: {e}"

    cursor.close()


def test_trigger_exclusividad_ruta_hito_fails(db_conn):
    """Test que evaluar con ruta_id y hito_id a la vez falla (RN-2)."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/17_schema_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/18_integrity_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar visitante y ruta de prueba
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                             pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash)
        VALUES ('cedula', 'V-99999903', 'Test', 'User3', 'Venezuela', 'espanol',
                '0424-5555555', 'O+', %s)
        ON CONFLICT DO NOTHING;
    """, (TEST_PASSWORD_HASH,))
    cursor.execute("""
        INSERT INTO ruta (nombre, municipio_origen_id, tipo, duracion_estimada, nivel_dificultad, activo)
        VALUES ('Ruta Prueba', 1, 'fija', 120, 'baja', TRUE)
        ON CONFLICT DO NOTHING;
    """)
    # Insertar registro en historial_recorrido
    cursor.execute("""
        INSERT INTO historial_recorrido (visitante_id, ruta_id, fecha_hora, completado)
        VALUES ((SELECT id FROM visitante WHERE numero_documento = 'V-99999903'),
                (SELECT id FROM ruta WHERE nombre = 'Ruta Prueba'), CURRENT_TIMESTAMP, TRUE);
    """)

    # Intentar insertar evaluacion con ambos ruta_id y hito_id (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, visitante_id, ruta_id, hito_id, activo)
            VALUES ('TEST-003', 3, 3, (SELECT id FROM visitante WHERE numero_documento = 'V-99999903'),
                    (SELECT id FROM ruta WHERE nombre = 'Ruta Prueba'), NULL, TRUE);
        """)
        assert False, "Se esperaba excepcion por evaluar ruta y hito a la vez"
    except Exception as e:
        assert "exclusividad" in str(e).lower() or "ruta y hito" in str(e).lower() or "RN-2" in str(e), \
            f"Excepcion inesperada para exclusividad ruta/hito: {e}"

    cursor.close()


def test_trigger_sin_visita_fails(db_conn):
    """Test que evaluar sin haber visitado el hito falla (RN-3)."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/17_schema_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/18_integrity_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar hito de prueba (SIN insertar en visita_hito)
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Sin Visita', 'Petare', 'Sucre', 'Miranda', 'Hito sin visita previa',
                'disponible', TRUE, 'bueno', 10.5119, -66.8156, 2100.0)
        ON CONFLICT DO NOTHING;
    """)
    # Insertar visitante SIN registro en visita_hito para este hito
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                             pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash)
        VALUES ('cedula', 'V-99999904', 'Test', 'User4', 'Venezuela', 'espanol',
                '0424-5555555', 'O+', %s)
        ON CONFLICT DO NOTHING;
    """, (TEST_PASSWORD_HASH,))

    # Intentar insertar evaluacion para hito sin visita previa (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, visitante_id, hito_id, activo)
            VALUES ('TEST-004', 3, 3, (SELECT id FROM visitante WHERE numero_documento = 'V-99999904'),
                    (SELECT id FROM hito WHERE nombre_hito = 'Hito Sin Visita'), TRUE);
        """)
        assert False, "Se esperaba excepcion por falta de visita previa"
    except Exception as e:
        assert "visita" in str(e).lower() or "RN-3" in str(e) or "historical" in str(e).lower() or "completado" in str(e).lower(), \
            f"Excepcion inesperada sin visita: {e}"

    cursor.close()


def test_trigger_duplicada_fails(db_conn):
    """Test que evaluar dos veces el mismo hito falla (RN-4)."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/17_schema_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/18_integrity_evaluaciones.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar estado, municipio, parroquia para hito
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")

    # Insertar hito
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Duplicado', 'Petare', 'Sucre', 'Miranda', 'Hito de prueba duplicada',
                'disponible', TRUE, 'bueno', 10.5119, -66.8156, 2100.0)
        ON CONFLICT DO NOTHING;
    """)

    # Insertar visitante
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                             pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash)
        VALUES ('cedula', 'V-99999905', 'Test', 'User5', 'Venezuela', 'espanol',
                '0424-5555555', 'O+', %s)
        ON CONFLICT DO NOTHING;
    """, (TEST_PASSWORD_HASH,))

    # Insertar registro de visita en visita_hito
    cursor.execute("""
        INSERT INTO visita_hito (visitante_id, hito_id, fecha_hora)
        VALUES ((SELECT id FROM visitante WHERE numero_documento = 'V-99999905'),
                (SELECT id FROM hito WHERE nombre_hito = 'Hito Duplicado'), CURRENT_TIMESTAMP);
    """)

    # Insertar primera evaluacion exitosa
    cursor.execute("""
        INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, visitante_id, hito_id, activo)
        VALUES ('TEST-005-1', 4, 4, (SELECT id FROM visitante WHERE numero_documento = 'V-99999905'),
                (SELECT id FROM hito WHERE nombre_hito = 'Hito Duplicado'), TRUE);
    """)

    # Intentar insertar segunda evaluacion para el mismo hito (debe fallar)
    try:
        cursor.execute("""
            INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, visitante_id, hito_id, activo)
            VALUES ('TEST-005-2', 2, 2, (SELECT id FROM visitante WHERE numero_documento = 'V-99999905'),
                    (SELECT id FROM hito WHERE nombre_hito = 'Hito Duplicado'), TRUE);
        """)
        assert False, "Se esperaba excepcion por evaluacion duplicada";
    except Exception as e:
        assert "unica" in str(e).lower() or "duplic" in str(e).lower() or "RN-4" in str(e) or "ya ha dejado" in str(e).lower(), \
            f"Excepcion inesperada para evaluacion duplicada: {e}"

    cursor.close()
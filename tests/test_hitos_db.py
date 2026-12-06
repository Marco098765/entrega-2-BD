import os
import psycopg2
import pytest

# Usar el puerto 5433 del demonio de pruebas local
TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@127.0.0.1:5433/rutas_venezuela_test")

@pytest.fixture(scope="module")
def db_conn():
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    yield conn
    conn.close()

def test_ddl_hito_table_has_activo_and_numeric_types(db_conn):
    cursor = db_conn.cursor()
    # Ejecutar scripts ddl.sql y constraints.sql en la BD de pruebas
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        # Ignoramos la sentencia final SELECT si falla
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)

    # Verificar que la columna 'activo' existe en 'hito' y es de tipo boolean
    cursor.execute("""
        SELECT column_name, data_type, column_default 
        FROM information_schema.columns 
        WHERE table_name = 'hito' AND column_name = 'activo';
    """)
    row = cursor.fetchone()
    assert row is not None, "La columna 'activo' no existe en la tabla hito"
    assert row[1] == 'boolean', f"El tipo de 'activo' debería ser boolean pero es {row[1]}"

    # Verificar que latitud, longitud y elevacion son NUMERIC
    cursor.execute("""
        SELECT column_name, data_type 
        FROM information_schema.columns 
        WHERE table_name = 'hito' AND column_name IN ('latitud', 'longitud', 'elevacion');
    """)
    types = {r[0]: r[1] for r in cursor.fetchall()}
    assert types.get('latitud') == 'numeric', f"latitud es {types.get('latitud')}"
    assert types.get('longitud') == 'numeric', f"longitud es {types.get('longitud')}"
    assert types.get('elevacion') == 'numeric', f"elevacion es {types.get('elevacion')}"

    cursor.close()


def test_haversine_function_exists_and_works(db_conn):
    """Test que la función Haversine existe y calcula correctamente la distancia Caracas-La Guaira."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/02_integrity.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Caracas: 10.4806, -66.9036
    # La Guaira: 10.6167, -66.9333
    # Distancia aproximada: ~15-16 km
    cursor.execute("""
        SELECT calcular_distancia_haversine(10.4806, -66.9036, 10.6167, -66.9333) AS distancia;
    """)
    row = cursor.fetchone()
    assert row is not None, "La función calcular_distancia_haversine no retornó resultado"
    distancia = float(row[0])
    # Esperamos ~15-16 km (15000-16500 metros)
    assert 14000 < distancia < 18000, f"Distancia Caracas-La Guaira incorrecta: {distancia} m (esperado ~15-16 km)"

    cursor.close()


def test_trigger_libre_acceso_vs_horarios_insert_horario_fails(db_conn):
    """Test que insertar horario en hito con libre_acceso=TRUE falla (RN-07)."""
    cursor = db_conn.cursor()
    # Setup: ejecutar scripts
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/02_integrity.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar estado, municipio, parroquia
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")

    # Insertar hito con libre_acceso = TRUE
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Parque Libre', 'Petare', 'Sucre', 'Miranda', 'Parque de libre acceso',
                'disponible', TRUE, 'bueno', 10.4806, -66.9036, 100.0)
        ON CONFLICT DO NOTHING;
    """)

    # Intentar insertar horario -> debe fallar
    try:
        cursor.execute("""
            INSERT INTO horario_visita (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
                                        dia_semana, hora_apertura, hora_cierre)
            VALUES ('Parque Libre', 'Petare', 'Sucre', 'Miranda', 'lunes', '08:00', '18:00');
        """)
        assert False, "Se esperaba excepción al insertar horario en hito con libre_acceso=TRUE"
    except Exception as e:
        assert "libre_acceso = TRUE" in str(e) or "RN-07" in str(e), f"Excepción inesperada: {e}"

    cursor.close()


def test_trigger_libre_acceso_vs_horarios_set_libre_true_fails(db_conn):
    """Test que marcar libre_acceso=TRUE en hito con horarios falla (RN-07)."""
    cursor = db_conn.cursor()
    # Setup
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/02_integrity.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")

    # Insertar hito con libre_acceso = FALSE y un horario
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Museo Con Horario', 'Petare', 'Sucre', 'Miranda', 'Museo con horario',
                'disponible', FALSE, 'bueno', 10.4806, -66.9036, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO horario_visita (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
                                    dia_semana, hora_apertura, hora_cierre)
        VALUES ('Museo Con Horario', 'Petare', 'Sucre', 'Miranda', 'lunes', '08:00', '18:00')
        ON CONFLICT DO NOTHING;
    """)

    # Intentar actualizar a libre_acceso = TRUE -> debe fallar
    try:
        cursor.execute("""
            UPDATE hito SET libre_acceso = TRUE
            WHERE nombre_hito = 'Museo Con Horario'
              AND nombre_parroquia = 'Petare'
              AND nombre_municipio = 'Sucre'
              AND nombre_estado = 'Miranda';
        """)
        assert False, "Se esperaba excepción al marcar libre_acceso=TRUE en hito con horarios"
    except Exception as e:
        assert "libre_acceso si tiene horarios" in str(e) or "RN-07" in str(e), f"Excepción inesperada: {e}"

    cursor.close()


def test_trigger_categoria_minima_al_insertar(db_conn):
    """Test que hito con al menos una categoría pasa la validación (RN-05)."""
    cursor = db_conn.cursor()
    # Setup
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/02_integrity.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO categoria_hito (nombre_categoria) VALUES ('Natural') ON CONFLICT DO NOTHING;")

    # Insertar hito y su categoría en la misma transacción (autocommit off)
    cursor.execute("BEGIN;")
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Con Categoria', 'Petare', 'Sucre', 'Miranda', 'Hito con categoría',
                'disponible', TRUE, 'bueno', 10.4806, -66.9036, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO hito_categoria (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_categoria)
        VALUES ('Hito Con Categoria', 'Petare', 'Sucre', 'Miranda', 'Natural')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("COMMIT;")  # Debería pasar porque hay al menos una categoría

    # Verificar que el hito existe
    cursor.execute("""
        SELECT nombre_hito FROM hito
        WHERE nombre_hito = 'Hito Con Categoria'
          AND nombre_parroquia = 'Petare'
          AND nombre_municipio = 'Sucre'
          AND nombre_estado = 'Miranda';
    """)
    row = cursor.fetchone()
    assert row is not None, "El hito con categoría debería haberse insertado correctamente"

    cursor.close()


def test_security_roles_rutas_app_can_insert(db_conn):
    """Test que rutas_app puede hacer INSERT en hito (CRUD)."""
    # Este test verifica que el rol existe y tiene permisos
    # Nota: En entorno de pruebas, el usuario actual es postgres/superuser
    # La verificación real se hace en 03_security.sql
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/02_integrity.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/03_security.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Verificar que los roles existen
    cursor.execute("SELECT rolname FROM pg_roles WHERE rolname IN ('rutas_app', 'rutas_consulta');")
    roles = [r[0] for r in cursor.fetchall()]
    assert 'rutas_app' in roles, "El rol rutas_app no existe"
    assert 'rutas_consulta' in roles, "El rol rutas_consulta no existe"

    # Verificar privilegios en tabla hito
    cursor.execute("""
        SELECT grantee, privilege_type 
        FROM information_schema.table_privileges 
        WHERE table_name = 'hito' AND grantee IN ('rutas_app', 'rutas_consulta')
        ORDER BY grantee, privilege_type;
    """)
    privs = {(r[0], r[1]) for r in cursor.fetchall()}
    
    # rutas_app debe tener INSERT, SELECT, UPDATE, DELETE
    assert ('rutas_app', 'INSERT') in privs, "rutas_app debe tener INSERT en hito"
    assert ('rutas_app', 'SELECT') in privs, "rutas_app debe tener SELECT en hito"
    assert ('rutas_app', 'UPDATE') in privs, "rutas_app debe tener UPDATE en hito"
    assert ('rutas_app', 'DELETE') in privs, "rutas_app debe tener DELETE en hito"
    
    # rutas_consulta debe tener solo SELECT
    assert ('rutas_consulta', 'SELECT') in privs, "rutas_consulta debe tener SELECT en hito"
    assert ('rutas_consulta', 'INSERT') not in privs, "rutas_consulta NO debe tener INSERT en hito"
    assert ('rutas_consulta', 'UPDATE') not in privs, "rutas_consulta NO debe tener UPDATE en hito"
    assert ('rutas_consulta', 'DELETE') not in privs, "rutas_consulta NO debe tener DELETE en hito"

    cursor.close()

import os
import psycopg2
import pytest

# Usar el puerto 5433 del demonio de pruebas local
TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://postgres@127.0.0.1:5433/rutas_venezuela_test")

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

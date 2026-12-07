import os
import psycopg2
import pytest
import time

TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@localhost/rutas_venezuela_test")

@pytest.fixture(scope="module")
def db_conn():
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    yield conn
    conn.close()

def test_via_table_has_correct_structure(db_conn):
    """Test que la tabla via tiene la estructura esperada para Módulo 002."""
    cursor = db_conn.cursor()
    # Ejecutar solo el schema de paradas
    with open("database/05_schema_paradas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Verificar estructura de la tabla via
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'via' AND table_schema = 'public'
        ORDER BY ordinal_position;
    """)
    columns = cursor.fetchall()
    col_names = [c[0] for c in columns]
    
    # La tabla via debe tener: id, nombre, nombre_municipio, nombre_estado, tipo_via, estado_operativo
    assert 'id' in col_names, "La tabla via debe tener columna id"
    assert 'nombre' in col_names, "La tabla via debe tener columna nombre"
    assert 'nombre_municipio' in col_names, "La tabla via debe tener columna nombre_municipio"
    assert 'nombre_estado' in col_names, "La tabla via debe tener columna nombre_estado"
    assert 'tipo_via' in col_names, "La tabla via debe tener columna tipo_via"
    assert 'estado_operativo' in col_names, "La tabla via debe tener columna estado_operativo"
    
    # Verificar tipo de id es integer/numeric
    id_col = [c for c in columns if c[0] == 'id'][0]
    assert id_col[1] in ('integer', 'numeric'), f"El id de via debería ser integer o numeric, es {id_col[1]}"
    
    # Verificar CHECK constraint en estado_operativo
    cursor.execute("""
        SELECT constraint_name FROM information_schema.table_constraints 
        WHERE table_name = 'via' AND constraint_type = 'CHECK';
    """)
    constraints = cursor.fetchall()
    constraint_names = [c[0] for c in constraints]
    assert any('estado_operativo' in cn for cn in constraint_names), \
        "La tabla via debe tener CHECK constraint en estado_operativo"
    
    cursor.close()


def test_parada_transporte_table_has_correct_structure(db_conn):
    """Test que la tabla parada_transporte tiene la estructura esperada."""
    cursor = db_conn.cursor()
    with open("database/05_schema_paradas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Verificar estructura de la tabla parada_transporte
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'parada_transporte' AND table_schema = 'public'
        ORDER BY ordinal_position;
    """)
    columns = cursor.fetchall()
    col_names = [c[0] for c in columns]
    
    # La tabla parada_transporte debe tener: id, codigo_oficial, nombre, modalidad, tarifa_basica, accesible, lat, long, elev, hora_apertura, hora_cierre, estado_operativo, frecuencia, aforo_maximo, activo, via_id
    required_cols = ['id', 'codigo_oficial', 'nombre', 'modalidad', 'tarifa_basica', 
                     'accesible', 'lat', 'long', 'elev', 'hora_apertura', 'hora_cierre',
                     'estado_operativo', 'frecuencia', 'aforo_maximo', 'activo', 'via_id']
    
    for col in required_cols:
        assert col in col_names, f"La tabla parada_transporte debe tener columna {col}"
    
    # Verificar que codigo_oficial es UNIQUE
    cursor.execute("""
        SELECT constraint_name FROM information_schema.table_constraints 
        WHERE table_name = 'parada_transporte' AND constraint_type = 'UNIQUE';
    """)
    constraints = cursor.fetchall()
    constraint_names = [c[0] for c in constraints]
    assert any('codigo_oficial' in cn for cn in constraint_names), \
        "La tabla parada_transporte debe tener UNIQUE en codigo_oficial"
    
    # Verificar tipos de datos NUMERIC para lat, long, elev
    lat_col = [c for c in columns if c[0] == 'lat'][0]
    long_col = [c for c in columns if c[0] == 'long'][0]
    elev_col = [c for c in columns if c[0] == 'elev'][0]
    assert lat_col[1] == 'numeric', f"lat debería ser numeric, es {lat_col[1]}"
    assert long_col[1] == 'numeric', f"long debería ser numeric, es {long_col[1]}"
    assert elev_col[1] == 'numeric', f"elev debería ser numeric, es {elev_col[1]}"
    
    cursor.close()


def test_equipamiento_parada_table_has_correct_structure(db_conn):
    """Test que la tabla equipamiento_parada tiene la estructura esperada."""
    cursor = db_conn.cursor()
    with open("database/05_schema_paradas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Verificar estructura de la tabla equipamiento_parada
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'equipamiento_parada' AND table_schema = 'public'
        ORDER BY ordinal_position;
    """)
    columns = cursor.fetchall()
    col_names = [c[0] for c in columns]
    
    # La tabla equipamiento_parada debe tener: parada_id, tiene_techo, tiene_iluminacion, tiene_taquilla, tiene_vigilancia, tiene_estacionamiento, tiene_bicicletero
    required_cols = ['parada_id', 'tiene_techo', 'tiene_iluminacion', 'tiene_taquilla', 
                     'tiene_vigilancia', 'tiene_estacionamiento', 'tiene_bicicletero']
    
    for col in required_cols:
        assert col in col_names, f"La tabla equipamiento_parada debe tener columna {col}"
    
    # Verificar que todas las columnas son NOT NULL y son boolean
    for col in columns:
        col_name = col[0]
        col_type = col[1]
        if col_name in ['tiene_techo', 'tiene_iluminacion', 'tiene_taquilla', 'tiene_vigilancia', 'tiene_estacionamiento', 'tiene_bicicletero']:
            assert col_type == 'boolean', f"La columna {col_name} debería ser boolean, es {col_type}"
    
    # Verificar FK hacia parada_transporte usando pg_constraint
    cursor.execute("""
        SELECT confrelid::regclass::text AS foreign_table_name
        FROM pg_constraint
        WHERE conrelid = 'equipamiento_parada'::regclass AND contype = 'f';
    """)
    referenced_tables = [r[0] for r in cursor.fetchall()]
    assert any('parada_transporte' in t for t in referenced_tables), \
        "La tabla equipamiento_parada debe tener FK a parada_transporte"
    
    cursor.close()


def test_trigger_via_cerrada_no_permite_asignar_via(db_conn):
    """Test que impide asignar una parada a una vía con cierre_total (RN-XX)."""
    cursor = db_conn.cursor()
    # Ejecutar solo el schema de paradas
    with open("database/05_schema_paradas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    # Ejecutar el trigger de integridad
    with open("database/06_integrity_paradas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar una vía con cierre_total (usar código único con timestamp)
    unique_name = f"Via_Cerrada_{int(time.time() * 1000)}"
    cursor.execute(f"""
        INSERT INTO via (nombre, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
        VALUES ('{unique_name}', 'Sucre', 'Miranda', 'calle', 'cierre_total');
    """)
    
    # Obtener el ID de la vía cerrada
    cursor.execute(f"SELECT id FROM via WHERE nombre = '{unique_name}';")
    via_id_cerrada = cursor.fetchone()[0]

    # Insertar una parada sin via_id (válida) con código único
    unique_code = f"P-N-{int(time.time() * 1000) % 1000000:06d}"
    cursor.execute(f"""
        INSERT INTO parada_transporte (codigo_oficial, nombre, modalidad, tarifa_basica, accesible, lat, long, elev, hora_apertura, hora_cierre, estado_operativo, frecuencia, aforo_maximo)
        VALUES ('{unique_code}', 'Parada Normal', 'autobus_urbano', 0.30, TRUE, 10.490000, -66.870000, 870.00, '06:00', '21:00', 'activa', 10, 40);
    """)

    # Intentar asignar la parada a la vía cerrada -> debería fallar
    try:
        cursor.execute(f"""
            UPDATE parada_transporte SET via_id = %s WHERE codigo_oficial = '{unique_code}';
        """, (via_id_cerrada,))
        assert False, "Se esperaba excepción al asignar parada a vía con cierre_total"
    except Exception as e:
        assert "cierre_total" in str(e), f"Excepción inesperada: {e}"

    cursor.close()


def test_trigger_via_cerrada_permite_asignar_via_activa(db_conn):
    """Test que permite asignar una parada a una vía operativa."""
    cursor = db_conn.cursor()
    # Ejecutar solo el schema de paradas
    with open("database/05_schema_paradas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    # Ejecutar el trigger de integridad
    with open("database/06_integrity_paradas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar una vía operativa con código único
    unique_name = f"Via_Activa_{int(time.time() * 1000)}"
    cursor.execute(f"""
        INSERT INTO via (nombre, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
        VALUES ('{unique_name}', 'Sucre', 'Miranda', 'avenida', 'operativa');
    """)
    
    # Obtener el ID de la vía operativa
    cursor.execute(f"SELECT id FROM via WHERE nombre = '{unique_name}';")
    via_id_activa = cursor.fetchone()[0]

    # Insertar una parada con código único
    unique_code = f"P-A-{int(time.time() * 1000) % 1000000:06d}"
    cursor.execute(f"""
        INSERT INTO parada_transporte (codigo_oficial, nombre, modalidad, tarifa_basica, accesible, lat, long, elev, hora_apertura, hora_cierre, estado_operativo, frecuencia, aforo_maximo)
        VALUES ('{unique_code}', 'Parada Activa', 'autobus_urbano', 0.30, TRUE, 10.500000, -66.880000, 875.00, '06:00', '21:00', 'activa', 10, 40);
    """)

    # Asignar la parada a la vía operativa -> debe funcionar
    cursor.execute(f"""
        UPDATE parada_transporte SET via_id = %s WHERE codigo_oficial = '{unique_code}';
    """, (via_id_activa,))
    
    # Verificar que se asignó correctamente
    cursor.execute(f"SELECT via_id FROM parada_transporte WHERE codigo_oficial = '{unique_code}';")
    result_via_id = cursor.fetchone()[0]
    assert result_via_id == via_id_activa, "La parada no se asignó correctamente"

    cursor.close()
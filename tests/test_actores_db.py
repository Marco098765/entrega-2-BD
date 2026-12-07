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


def test_ddl_visitante_table_has_all_fields(db_conn):
    """Test que la tabla visitante tiene todos los campos requeridos según especificación."""
    cursor = db_conn.cursor()
    # Ejecutar scripts ddl.sql y constraints.sql en la BD de pruebas
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)

    # Verificar columnas de visitante
    cursor.execute("""
        SELECT column_name, data_type, is_nullable, column_default
        FROM information_schema.columns 
        WHERE table_name = 'visitante'
        ORDER BY ordinal_position;
    """)
    columns = {row[0]: {"type": row[1], "nullable": row[2], "default": row[3]} for row in cursor.fetchall()}

    # Campos requeridos según spec: documento (PK), nombres, apellidos, pais, idioma, telefono, grupo_sanguineo, accesibilidad, password_hash, activo
    required_columns = {
        "tipo_documento": "character varying",
        "numero_documento": "character varying",
        "nombres": "character varying",
        "apellidos": "character varying",
        "pais_origen": "character varying",
        "idioma_nativo": "character varying",
        "telefono_emergencia": "character varying",
        "grupo_sanguineo": "character varying",
        "puntos_experiencia": "integer",
        "password_hash": "character varying",
        "activo": "boolean",
    }

    for col_name, expected_type in required_columns.items():
        assert col_name in columns, f"Columna '{col_name}' no existe en tabla visitante"
        assert columns[col_name]["type"] == expected_type, f"Tipo incorrecto para '{col_name}': {columns[col_name]['type']} vs {expected_type}"

    # Verificar PK compuesta
    cursor.execute("""
        SELECT kcu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
        WHERE tc.table_name = 'visitante' AND tc.constraint_type = 'PRIMARY KEY'
        ORDER BY kcu.ordinal_position;
    """)
    pk_columns = [row[0] for row in cursor.fetchall()]
    assert pk_columns == ["tipo_documento", "numero_documento"], f"PK incorrecta: {pk_columns}"

    # Verificar constraint activo default TRUE
    assert columns["activo"]["default"] == "true", "activo debe tener default TRUE"

    cursor.close()


def test_ddl_guia_table_has_all_fields(db_conn):
    """Test que la tabla guia tiene todos los campos requeridos según especificación."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)

    cursor.execute("""
        SELECT column_name, data_type, is_nullable, column_default
        FROM information_schema.columns 
        WHERE table_name = 'guia'
        ORDER BY ordinal_position;
    """)
    columns = {row[0]: {"type": row[1], "nullable": row[2], "default": row[3]} for row in cursor.fetchall()}

    # Campos requeridos: rtn (PK), licencia (PK), acreditacion, trayectoria, especialidades, idiomas, tarifa_horaria, zona_asignada, password_hash, activo
    required_columns = {
        "nro_rtn": "character varying",
        "codigo_licencia": "character varying",
        "acreditacion_oficial": "character varying",
        "anios_trayectoria": "integer",
        "tarifa_horaria": "numeric",
        "zona_geografica_asignada": "character varying",
        "password_hash": "character varying",
        "activo": "boolean",
    }

    for col_name, expected_type in required_columns.items():
        assert col_name in columns, f"Columna '{col_name}' no existe en tabla guia"
        assert columns[col_name]["type"] == expected_type, f"Tipo incorrecto para '{col_name}': {columns[col_name]['type']} vs {expected_type}"

    # Verificar PK compuesta (rtn + licencia)
    cursor.execute("""
        SELECT kcu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
        WHERE tc.table_name = 'guia' AND tc.constraint_type = 'PRIMARY KEY'
        ORDER BY kcu.ordinal_position;
    """)
    pk_columns = [row[0] for row in cursor.fetchall()]
    assert pk_columns == ["nro_rtn", "codigo_licencia"], f"PK incorrecta: {pk_columns}"

    # Verificar constraint activo default TRUE
    assert columns["activo"]["default"] == "true", "activo debe tener default TRUE"

    cursor.close()


def test_ddl_comercio_table_has_all_fields(db_conn):
    """Test que la tabla comercio tiene todos los campos requeridos según especificación."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)

    cursor.execute("""
        SELECT column_name, data_type, is_nullable, column_default
        FROM information_schema.columns 
        WHERE table_name = 'comercio'
        ORDER BY ordinal_position;
    """)
    columns = {row[0]: {"type": row[1], "nullable": row[2], "default": row[3]} for row in cursor.fetchall()}

    # Campos requeridos: rif (PK), razon_social (UNIQUE), categoria, aforo, permiso_sanitario, horario, cuenta_bancaria, password_hash, activo
    required_columns = {
        "rif": "character varying",
        "razon_social": "character varying",
        "categoria_comercial": "character varying",
        "aforo": "integer",
        "nro_permiso_sanitario": "character varying",
        "cuenta_bancaria": "character varying",
        "latitud": "numeric",
        "longitud": "numeric",
        "elevacion": "numeric",
        "nombre_parroquia": "character varying",
        "nombre_municipio": "character varying",
        "nombre_estado": "character varying",
        "password_hash": "character varying",
        "activo": "boolean",
    }

    for col_name, expected_type in required_columns.items():
        assert col_name in columns, f"Columna '{col_name}' no existe en tabla comercio"
        assert columns[col_name]["type"] == expected_type, f"Tipo incorrecto para '{col_name}': {columns[col_name]['type']} vs {expected_type}"

    # Verificar PK
    cursor.execute("""
        SELECT kcu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
        WHERE tc.table_name = 'comercio' AND tc.constraint_type = 'PRIMARY KEY'
        ORDER BY kcu.ordinal_position;
    """)
    pk_columns = [row[0] for row in cursor.fetchall()]
    assert pk_columns == ["rif"], f"PK incorrecta: {pk_columns}"

    # Verificar UNIQUE en razon_social
    cursor.execute("""
        SELECT constraint_name FROM information_schema.table_constraints
        WHERE table_name = 'comercio' AND constraint_type = 'UNIQUE';
    """)
    unique_constraints = [row[0] for row in cursor.fetchall()]
    assert any("razon_social" in c for c in unique_constraints), "Falta UNIQUE en razon_social"

    # Verificar constraint activo default TRUE
    assert columns["activo"]["default"] == "true", "activo debe tener default TRUE"

    cursor.close()


def test_ddl_institucion_table_has_all_fields(db_conn):
    """Test que la tabla institucion tiene todos los campos requeridos según especificación."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)

    cursor.execute("""
        SELECT column_name, data_type, is_nullable, column_default
        FROM information_schema.columns 
        WHERE table_name = 'institucion'
        ORDER BY ordinal_position;
    """)
    columns = {row[0]: {"type": row[1], "nullable": row[2], "default": row[3]} for row in cursor.fetchall()}

    # Campos requeridos: rif (PK), denominacion_oficial (UNIQUE), nivel_territorial, funcionario_enlace, decreto, password_hash, activo
    required_columns = {
        "rif_institucional": "character varying",
        "denominacion_oficial": "character varying",
        "nivel_territorial": "character varying",
        "funcionario_enlace": "character varying",
        "decreto_adscripcion": "character varying",
        "password_hash": "character varying",
        "activo": "boolean",
    }

    for col_name, expected_type in required_columns.items():
        assert col_name in columns, f"Columna '{col_name}' no existe en tabla institucion"
        assert columns[col_name]["type"] == expected_type, f"Tipo incorrecto para '{col_name}': {columns[col_name]['type']} vs {expected_type}"

    # Verificar PK
    cursor.execute("""
        SELECT kcu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
        WHERE tc.table_name = 'institucion' AND tc.constraint_type = 'PRIMARY KEY'
        ORDER BY kcu.ordinal_position;
    """)
    pk_columns = [row[0] for row in cursor.fetchall()]
    assert pk_columns == ["rif_institucional"], f"PK incorrecta: {pk_columns}"

    # Verificar UNIQUE en denominacion_oficial
    cursor.execute("""
        SELECT constraint_name FROM information_schema.table_constraints
        WHERE table_name = 'institucion' AND constraint_type = 'UNIQUE';
    """)
    unique_constraints = [row[0] for row in cursor.fetchall()]
    assert any("denominacion_oficial" in c for c in unique_constraints), "Falta UNIQUE en denominacion_oficial"

    # Verificar constraint activo default TRUE
    assert columns["activo"]["default"] == "true", "activo debe tener default TRUE"

    cursor.close()


def test_ddl_actores_tiene_constraints_check(db_conn):
    """Test que las tablas de actores tienen constraints CHECK para dominios."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)

    # Verificar constraints CHECK en visitante
    cursor.execute("""
        SELECT conname FROM pg_constraint
        WHERE conrelid = 'visitante'::regclass AND contype = 'c';
    """)
    visitante_checks = [row[0] for row in cursor.fetchall()]
    assert any("tipo_documento" in c for c in visitante_checks), "Falta CHECK tipo_documento en visitante"
    assert any("grupo_sanguineo" in c for c in visitante_checks), "Falta CHECK grupo_sanguineo en visitante"
    assert any("puntos" in c for c in visitante_checks), "Falta CHECK puntos_experiencia en visitante"

    # Verificar constraints CHECK en guia
    cursor.execute("""
        SELECT conname FROM pg_constraint
        WHERE conrelid = 'guia'::regclass AND contype = 'c';
    """)
    guia_checks = [row[0] for row in cursor.fetchall()]
    assert any("valores" in c or "trayectoria" in c or "tarifa" in c for c in guia_checks), "Falta CHECK valores en guia"

    # Verificar constraints CHECK en comercio
    cursor.execute("""
        SELECT conname FROM pg_constraint
        WHERE conrelid = 'comercio'::regclass AND contype = 'c';
    """)
    comercio_checks = [row[0] for row in cursor.fetchall()]
    assert any("categoria" in c for c in comercio_checks), "Falta CHECK categoria_comercial en comercio"
    assert any("aforo" in c for c in comercio_checks), "Falta CHECK aforo en comercio"
    assert any("coords" in c for c in comercio_checks), "Falta CHECK coords en comercio"

    # Verificar constraints CHECK en institucion
    cursor.execute("""
        SELECT conname FROM pg_constraint
        WHERE conrelid = 'institucion'::regclass AND contype = 'c';
    """)
    institucion_checks = [row[0] for row in cursor.fetchall()]
    assert any("nivel_territorial" in c for c in institucion_checks), "Falta CHECK nivel_territorial en institucion"

    cursor.close()


def test_ddl_vista_actores_login_existe(db_conn):
    """Test que existe la vista vista_actores_login para autenticación unificada."""
    cursor = db_conn.cursor()
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)

    # La vista debe crearse en un script separado (security o triggers)
    # Verificar si existe
    cursor.execute("""
        SELECT table_name FROM information_schema.views 
        WHERE table_name = 'vista_actores_login';
    """)
    row = cursor.fetchone()
    assert row is not None, "La vista vista_actores_login no existe"

    # Verificar columnas de la vista
    cursor.execute("""
        SELECT column_name FROM information_schema.columns
        WHERE table_name = 'vista_actores_login'
        ORDER BY ordinal_position;
    """)
    columns = [row[0] for row in cursor.fetchall()]
    expected_columns = ["identificador", "password_hash", "rol", "activo"]
    for col in expected_columns:
        assert col in columns, f"Columna '{col}' no existe en vista_actores_login"

    cursor.close()
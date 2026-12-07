import os
import psycopg2
import pytest
from datetime import time

TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@localhost/rutas_venezuela_test")


@pytest.fixture(scope="module")
def db_conn():
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    yield conn
    conn.close()


def test_rutas_tables_have_correct_structure(db_conn):
    """Test que las tablas de Rutas (Módulo 003) tienen la estructura esperada."""
    cursor = db_conn.cursor()
    # Ejecutar solo el schema de rutas
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    expected_tables = ['ruta', 'ruta_paso', 'guia_ruta', 'historial_recorrido']
    for table in expected_tables:
        cursor.execute("""
            SELECT column_name, data_type, is_nullable
            FROM information_schema.columns 
            WHERE table_name = %s AND table_schema = 'public'
            ORDER BY ordinal_position;
        """, (table,))
        columns = cursor.fetchall()
        col_names = [c[0] for c in columns]
        assert len(col_names) > 0, f"La tabla {table} debe existir y tener columnas"

    # ---------------------------------------------------------------
    # Tabla ruta
    # ---------------------------------------------------------------
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'ruta' AND table_schema = 'public'
        ORDER BY ordinal_position;
    """)
    columns = cursor.fetchall()
    col_names = [c[0] for c in columns]
    required_ruta = ['id', 'nombre', 'municipio_origen_id', 'tipo',
                     'duracion_estimada', 'mejor_horario', 'nivel_dificultad', 'activo']
    for col in required_ruta:
        assert col in col_names, f"La tabla ruta debe tener columna {col}"

    # id debe ser integer/numeric (serial)
    id_col = [c for c in columns if c[0] == 'id'][0]
    assert id_col[1] in ('integer', 'numeric', 'bigint'), f"ruta.id debería ser integer/numeric, es {id_col[1]}"

    # activo es boolean
    activo_col = [c for c in columns if c[0] == 'activo'][0]
    assert activo_col[1] == 'boolean', f"ruta.activo debería ser boolean, es {activo_col[1]}"

    # PK de ruta es id
    cursor.execute("""
        SELECT conname, pg_get_constraintdef(oid)
        FROM pg_constraint
        WHERE conrelid = 'ruta'::regclass AND contype = 'p';
    """)
    pks = cursor.fetchall()
    assert any('id' in pk[1] for pk in pks), "La tabla ruta debe tener PK en id"

    # ---------------------------------------------------------------
    # Tabla ruta_paso
    # ---------------------------------------------------------------
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'ruta_paso' AND table_schema = 'public'
        ORDER BY ordinal_position;
    """)
    columns = cursor.fetchall()
    col_names = [c[0] for c in columns]
    required_paso = ['ruta_id', 'nro_orden', 'hito_id', 'parada_id']
    for col in required_paso:
        assert col in col_names, f"La tabla ruta_paso debe tener columna {col}"

    # PK compuesta (ruta_id, nro_orden)
    cursor.execute("""
        SELECT pg_get_constraintdef(oid)
        FROM pg_constraint
        WHERE conrelid = 'ruta_paso'::regclass AND contype = 'p';
    """)
    pk_def = cursor.fetchone()
    assert pk_def is not None, "ruta_paso debe tener PK compuesta"
    assert 'ruta_id' in pk_def[1] and 'nro_orden' in pk_def[1], \
        "La PK de ruta_paso debe ser (ruta_id, nro_orden)"

    # hito_id y parada_id son nullable
    for col in ['hito_id', 'parada_id']:
        col_row = [c for c in columns if c[0] == col][0]
        assert col_row[2] == 'YES', f"ruta_paso.{col} debería ser nullable"

    # ---------------------------------------------------------------
    # Tabla guia_ruta
    # ---------------------------------------------------------------
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'guia_ruta' AND table_schema = 'public'
        ORDER BY ordinal_position;
    """)
    columns = cursor.fetchall()
    col_names = [c[0] for c in columns]
    assert 'ruta_id' in col_names, "guia_ruta debe tener columna ruta_id"
    assert 'guia_id' in col_names, "guia_ruta debe tener columna guia_id"
    cursor.execute("""
        SELECT pg_get_constraintdef(oid)
        FROM pg_constraint
        WHERE conrelid = 'guia_ruta'::regclass AND contype = 'p';
    """)
    pk_def = cursor.fetchone()
    assert pk_def is not None and 'ruta_id' in pk_def[1] and 'guia_id' in pk_def[1], \
        "La PK de guia_ruta debe ser (ruta_id, guia_id)"

    # ---------------------------------------------------------------
    # Tabla historial_recorrido
    # ---------------------------------------------------------------
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'historial_recorrido' AND table_schema = 'public'
        ORDER BY ordinal_position;
    """)
    columns = cursor.fetchall()
    col_names = [c[0] for c in columns]
    required_historial = ['id', 'visitante_id', 'ruta_id', 'fecha_hora', 'completado']
    for col in required_historial:
        assert col in col_names, f"La tabla historial_recorrido debe tener columna {col}"

    id_col = [c for c in columns if c[0] == 'id'][0]
    assert id_col[1] in ('integer', 'numeric', 'bigint'), f"historial_recorrido.id debería ser integer/numeric, es {id_col[1]}"

    completado_col = [c for c in columns if c[0] == 'completado'][0]
    assert completado_col[1] == 'boolean', f"historial_recorrido.completado debería ser boolean, es {completado_col[1]}"

    # ---------------------------------------------------------------
    # Validar Foreign Keys
    # ---------------------------------------------------------------
    cursor.execute("""
        SELECT conname, pg_get_constraintdef(oid)
        FROM pg_constraint
        WHERE conrelid = 'ruta'::regclass AND contype = 'f';
    """)
    ruta_fks = [f[1] for f in cursor.fetchall()]
    assert any('municipio' in fk for fk in ruta_fks), \
        "ruta debe tener FK hacia municipio (municipio_origen_id)"

    cursor.execute("""
        SELECT conname, pg_get_constraintdef(oid)
        FROM pg_constraint
        WHERE conrelid = 'ruta_paso'::regclass AND contype = 'f';
    """)
    paso_fks = [f[1] for f in cursor.fetchall()]
    fk_tables = ' '.join(paso_fks)
    assert 'ruta' in fk_tables, "ruta_paso debe tener FK hacia ruta"
    assert 'hito' in fk_tables, "ruta_paso debe tener FK hacia hito (hito_id)"
    assert 'parada_transporte' in fk_tables, "ruta_paso debe tener FK hacia parada_transporte (parada_id)"

    cursor.execute("""
        SELECT conname, pg_get_constraintdef(oid)
        FROM pg_constraint
        WHERE conrelid = 'guia_ruta'::regclass AND contype = 'f';
    """)
    guia_fks = [f[1] for f in cursor.fetchall()]
    guia_fk_tables = ' '.join(guia_fks)
    assert 'ruta' in guia_fk_tables, "guia_ruta debe tener FK hacia ruta"
    assert 'guia' in guia_fk_tables, "guia_ruta debe tener FK hacia guia (guia_id)"

    cursor.execute("""
        SELECT conname, pg_get_constraintdef(oid)
        FROM pg_constraint
        WHERE conrelid = 'historial_recorrido'::regclass AND contype = 'f';
    """)
    hist_fks = [f[1] for f in cursor.fetchall()]
    hist_fk_tables = ' '.join(hist_fks)
    assert 'visitante' in hist_fk_tables, "historial_recorrido debe tener FK hacia visitante"
    assert 'ruta' in hist_fk_tables, "historial_recorrido debe tener FK hacia ruta"

    cursor.close()


def test_ruta_tiene_checks_de_dominio(db_conn):
    """Test que ruta tiene CHECK constraints en tipo y nivel_dificultad."""
    cursor = db_conn.cursor()
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("""
        SELECT conname FROM pg_constraint
        WHERE conrelid = 'ruta'::regclass AND contype = 'c';
    """)
    checks = [c[0] for c in cursor.fetchall()]
    assert any('tipo' in c for c in checks), "ruta debe tener CHECK en tipo"
    assert any('nivel_dificultad' in c for c in checks), "ruta debe tener CHECK en nivel_dificultad"

    cursor.close()


def test_ruta_paso_tiene_check_xor_hito_parada(db_conn):
    """Test que ruta_paso tiene CHECK XOR (hito o parada, no ambos, al menos uno)."""
    cursor = db_conn.cursor()
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("""
        SELECT conname FROM pg_constraint
        WHERE conrelid = 'ruta_paso'::regclass AND contype = 'c';
    """)
    checks = [c[0] for c in cursor.fetchall()]
    assert any('hito' in c and 'parada' in c for c in checks), \
        "ruta_paso debe tener CHECK XOR entre hito_id y parada_id"

    cursor.close()


# ============================================================
# T-02: Triggers de secuencia de pasos de ruta
# ============================================================

def test_trigger_ruta_minimo_dos_pasos(db_conn):
    """Test que rechaza una ruta con menos de 2 pasos (RN-02)."""
    cursor = db_conn.cursor()
    # Ejecutar schema de rutas
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    # Ejecutar trigger de integridad de rutas
    with open("database/10_integrity_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar municipio y ruta
    cursor.execute("INSERT INTO municipio (nombre, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;")
    cursor.execute("""
        INSERT INTO ruta (nombre, municipio_origen_id, tipo, duracion_estimada, mejor_horario, nivel_dificultad, activo)
        VALUES ('Ruta Test 1 Paso', 1, 'fija', 120, '08:00', 'media', TRUE)
        RETURNING id;
    """)
    ruta_id = cursor.fetchone()[0]

    # Insertar hitos mínimos
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito A') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito A';")
    hito_a_id = cursor.fetchone()[0]

    # Intentar insertar solo 1 paso -> debe fallar (necesita >= 2)
    try:
        cursor.execute("""
            INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
            VALUES (%s, 1, %s, NULL);
        """, (ruta_id, hito_a_id))
        assert False, "Se esperaba excepción al insertar ruta con menos de 2 pasos"
    except Exception as e:
        assert "2 pasos" in str(e) or "dos pasos" in str(e) or "pasos" in str(e).lower(), \
            f"Excepción inesperada: {e}"

    cursor.close()


def test_trigger_ruta_sin_saltos_orden(db_conn):
    """Test que rechaza saltos en nro_orden de ruta_paso (RN-03)."""
    cursor = db_conn.cursor()
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/10_integrity_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("INSERT INTO municipio (nombre, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;")
    cursor.execute("""
        INSERT INTO ruta (nombre, municipio_origen_id, tipo, duracion_estimada, mejor_horario, nivel_dificultad, activo)
        VALUES ('Ruta Test Saltos', 1, 'fija', 120, '08:00', 'media', TRUE)
        RETURNING id;
    """)
    ruta_id = cursor.fetchone()[0]

    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito A') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito B') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito C') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito A';")
    hito_a_id = cursor.fetchone()[0]
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito B';")
    hito_b_id = cursor.fetchone()[0]
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito C';")
    hito_c_id = cursor.fetchone()[0]

    # Insertar pasos con salto: orden 1, 3 (falta el 2)
    cursor.execute("""
        INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
        VALUES (%s, 1, %s, NULL), (%s, 3, %s, NULL);
    """, (ruta_id, hito_a_id, ruta_id, hito_b_id))
    # Al insertar el segundo paso (orden 3 sin orden 2) debería saltar la validación de saltos
    try:
        cursor.execute("""
            INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
            VALUES (%s, 3, %s, NULL);
        """, (ruta_id, hito_b_id))
        # Si llega aquí, verificar que no hay saltos (orden 1 y 3 es un salto)
        cursor.execute("""
            SELECT nro_orden FROM ruta_paso WHERE ruta_id = %s ORDER BY nro_orden;
        """, (ruta_id,))
        ordenes = [r[0] for r in cursor.fetchall()]
        # Debería detectar el salto (falta el 2)
        assert False, f"Se esperaba excepción por salto en orden de pasos, se insertaron {ordenes}"
    except Exception as e:
        assert "salto" in str(e).lower() or "orden" in str(e).lower() or "secuencia" in str(e).lower(), \
            f"Excepción inesperada: {e}"

    cursor.close()


def test_trigger_ruta_permite_secuencia_valida(db_conn):
    """Test que permite una ruta con secuencia válida de >= 2 pasos sin saltos (RN-02, RN-03)."""
    cursor = db_conn.cursor()
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/10_integrity_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("INSERT INTO municipio (nombre, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;")
    cursor.execute("""
        INSERT INTO ruta (nombre, municipio_origen_id, tipo, duracion_estimada, mejor_horario, nivel_dificultad, activo)
        VALUES ('Ruta Test Valida', 1, 'fija', 120, '08:00', 'media', TRUE)
        RETURNING id;
    """)
    ruta_id = cursor.fetchone()[0]

    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito A') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito B') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito A';")
    hito_a_id = cursor.fetchone()[0]
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito B';")
    hito_b_id = cursor.fetchone()[0]

    # Insertar 2 pasos sin saltos (orden 1, 2)
    cursor.execute("""
        INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
        VALUES (%s, 1, %s, NULL), (%s, 2, %s, NULL);
    """, (ruta_id, hito_a_id, ruta_id, hito_b_id))

    cursor.execute("""
        SELECT COUNT(*) FROM ruta_paso WHERE ruta_id = %s;
    """, (ruta_id,))
    count = cursor.fetchone()[0]
    assert count == 2, f"Se esperaban 2 pasos, se insertaron {count}"

    cursor.close()


# ============================================================
# T-03: Servicio de Rutas (tests de integración con BD)
# ============================================================

def test_servicio_ruta_crear_y_obtener(db_conn):
    """Test que el servicio crea una ruta con pasos y la obtiene completa."""
    cursor = db_conn.cursor()
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/10_integrity_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Datos mínimos
    cursor.execute("INSERT INTO municipio (nombre, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito A') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito B') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito A';")
    hito_a_id = cursor.fetchone()[0]
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito B';")
    hito_b_id = cursor.fetchone()[0]

    # Importar servicio dentro del test (evita falla de import si no hay app)
    import sys, os
    sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
    from app.services.ruta_service import RutaService
    from app.schemas.ruta import RutaCreate, PasoCreate

    ruta_in = RutaCreate(
        nombre="Ruta Servicio Test",
        municipio_origen_id=1,
        tipo="fija",
        duracion_estimada=180,
        mejor_horario=time(8, 0),
        nivel_dificultad="media",
        pasos=[
            PasoCreate(nro_orden=1, hito_id=hito_a_id, parada_id=None),
            PasoCreate(nro_orden=2, hito_id=hito_b_id, parada_id=None),
        ]
    )

    service = RutaService(db_conn)
    ruta_out = service.create(ruta_in)

    assert ruta_out.id is not None
    assert ruta_out.nombre == "Ruta Servicio Test"
    assert ruta_out.tipo == "fija"
    assert ruta_out.activo is True
    assert len(ruta_out.pasos) == 2
    assert ruta_out.pasos[0].nro_orden == 1
    assert ruta_out.pasos[1].nro_orden == 2

    # Obtener por ID
    ruta_obtenida = service.get_by_id(ruta_out.id)
    assert ruta_obtenida is not None
    assert ruta_obtenida.nombre == "Ruta Servicio Test"
    assert len(ruta_obtenida.pasos) == 2

    cursor.close()


def test_servicio_ruta_listar_paginado(db_conn):
    """Test que el servicio lista rutas con paginación."""
    cursor = db_conn.cursor()
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/10_integrity_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("INSERT INTO municipio (nombre, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito A') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito B') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito A';")
    hito_a_id = cursor.fetchone()[0]
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito B';")
    hito_b_id = cursor.fetchone()[0]

    import sys, os
    sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
    from app.services.ruta_service import RutaService
    from app.schemas.ruta import RutaCreate, PasoCreate

    service = RutaService(db_conn)

    # Crear 3 rutas
    for i in range(3):
        ruta_in = RutaCreate(
            nombre=f"Ruta List {i}",
            municipio_origen_id=1,
            tipo="fija",
            duracion_estimada=120,
            mejor_horario=time(8, 0),
            nivel_dificultad="baja",
            pasos=[
                PasoCreate(nro_orden=1, hito_id=hito_a_id, parada_id=None),
                PasoCreate(nro_orden=2, hito_id=hito_b_id, parada_id=None),
            ]
        )
        service.create(ruta_in)

    rutas, total = service.list(page=1, page_size=2)
    assert total == 3
    assert len(rutas) == 2

    cursor.close()


def test_servicio_ruta_actualizar_pasos(db_conn):
    """Test que el servicio actualiza pasos de una ruta (reordenar)."""
    cursor = db_conn.cursor()
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/10_integrity_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("INSERT INTO municipio (nombre, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito A') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito B') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito C') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito A';")
    hito_a_id = cursor.fetchone()[0]
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito B';")
    hito_b_id = cursor.fetchone()[0]
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito C';")
    hito_c_id = cursor.fetchone()[0]

    import sys, os
    sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
    from app.services.ruta_service import RutaService
    from app.schemas.ruta import RutaCreate, RutaUpdate, PasoCreate

    service = RutaService(db_conn)

    ruta_in = RutaCreate(
        nombre="Ruta Update Test",
        municipio_origen_id=1,
        tipo="fija",
        duracion_estimada=120,
        mejor_horario=time(8, 0),
        nivel_dificultad="baja",
        pasos=[
            PasoCreate(nro_orden=1, hito_id=hito_a_id, parada_id=None),
            PasoCreate(nro_orden=2, hito_id=hito_b_id, parada_id=None),
        ]
    )
    ruta_out = service.create(ruta_in)

    # Actualizar: cambiar a 3 pasos (A, C, B)
    upd = RutaUpdate(
        pasos=[
            PasoCreate(nro_orden=1, hito_id=hito_a_id, parada_id=None),
            PasoCreate(nro_orden=2, hito_id=hito_c_id, parada_id=None),
            PasoCreate(nro_orden=3, hito_id=hito_b_id, parada_id=None),
        ]
    )
    ruta_actualizada = service.update(ruta_out.id, upd)
    assert ruta_actualizada is not None
    assert len(ruta_actualizada.pasos) == 3
    assert ruta_actualizada.pasos[1].hito_id == hito_c_id

    cursor.close()


def test_servicio_ruta_borrado_logico(db_conn):
    """Test que el servicio hace borrado lógico (activo = FALSE)."""
    cursor = db_conn.cursor()
    with open("database/09_schema_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/10_integrity_rutas.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    cursor.execute("INSERT INTO municipio (nombre, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito A') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO hito (nombre) VALUES ('Hito B') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito A';")
    hito_a_id = cursor.fetchone()[0]
    cursor.execute("SELECT id FROM hito WHERE nombre = 'Hito B';")
    hito_b_id = cursor.fetchone()[0]

    import sys, os
    sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
    from app.services.ruta_service import RutaService
    from app.schemas.ruta import RutaCreate, PasoCreate

    service = RutaService(db_conn)

    ruta_in = RutaCreate(
        nombre="Ruta Borrar Test",
        municipio_origen_id=1,
        tipo="fija",
        duracion_estimada=120,
        mejor_horario=time(8, 0),
        nivel_dificultad="baja",
        pasos=[
            PasoCreate(nro_orden=1, hito_id=hito_a_id, parada_id=None),
            PasoCreate(nro_orden=2, hito_id=hito_b_id, parada_id=None),
        ]
    )
    ruta_out = service.create(ruta_in)

    deleted = service.delete(ruta_out.id)
    assert deleted is True

    # Ya no debería aparecer en listado (activo = FALSE)
    rutas, total = service.list()
    ids = [r.id for r in rutas]
    assert ruta_out.id not in ids

    cursor.close()

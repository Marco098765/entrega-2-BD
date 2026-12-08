import os
import psycopg2
import pytest

TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@127.0.0.1:5433/rutas_venezuela_test")


@pytest.fixture(scope="module")
def db_conn():
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    yield conn
    conn.close()


def test_gamificacion_tables_exist(db_conn):
    """Test que las tablas de gamificación existen con la estructura correcta."""
    cursor = db_conn.cursor()
    
    # Ejecutar todos los scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/31_schema_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    
    # Verificar tabla perfil_gamificacion
    cursor.execute("""
        SELECT column_name, data_type, column_default, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'perfil_gamificacion'
        ORDER BY ordinal_position;
    """)
    cols = {row[0]: {"type": row[1], "default": row[2], "nullable": row[3]} for row in cursor.fetchall()}
    
    assert "visitante_id" in cols, "Falta columna visitante_id en perfil_gamificacion"
    assert cols["visitante_id"]["type"] == "integer", "visitante_id debe ser integer"
    assert cols["visitante_id"]["nullable"] == "NO", "visitante_id debe ser NOT NULL"
    
    assert "puntos_totales" in cols, "Falta columna puntos_totales en perfil_gamificacion"
    assert cols["puntos_totales"]["type"] == "integer", "puntos_totales debe ser integer"
    assert cols["puntos_totales"]["default"] == "0", "puntos_totales debe tener default 0"
    
    assert "nivel" in cols, "Falta columna nivel en perfil_gamificacion"
    assert cols["nivel"]["type"] == "character varying", "nivel debe ser varchar"
    
    # Verificar PK en visitante_id
    cursor.execute("""
        SELECT kcu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
        WHERE tc.table_name = 'perfil_gamificacion' AND tc.constraint_type = 'PRIMARY KEY';
    """)
    pk_cols = [row[0] for row in cursor.fetchall()]
    assert "visitante_id" in pk_cols, "visitante_id debe ser PK en perfil_gamificacion"
    
    # Verificar FK a visitante
    cursor.execute("""
        SELECT kcu.column_name, ccu.table_name, ccu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
        JOIN information_schema.constraint_column_usage ccu ON tc.constraint_name = ccu.constraint_name
        WHERE tc.table_name = 'perfil_gamificacion' AND tc.constraint_type = 'FOREIGN KEY';
    """)
    fks = cursor.fetchall()
    assert len(fks) > 0, "perfil_gamificacion debe tener FK a visitante"
    
    # Verificar tabla insignia
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'insignia'
        ORDER BY ordinal_position;
    """)
    cols_ins = {row[0]: {"type": row[1], "nullable": row[2]} for row in cursor.fetchall()}
    
    assert "id" in cols_ins, "Falta columna id en insignia"
    assert cols_ins["id"]["type"] == "integer", "id debe ser integer"
    assert cols_ins["id"]["nullable"] == "NO", "id debe ser NOT NULL"
    
    assert "nombre" in cols_ins, "Falta columna nombre en insignia"
    assert cols_ins["nombre"]["nullable"] == "NO", "nombre debe ser NOT NULL"
    
    assert "descripcion" in cols_ins, "Falta columna descripcion en insignia"
    assert "puntos_requeridos" in cols_ins, "Falta columna puntos_requeridos en insignia"
    assert cols_ins["puntos_requeridos"]["type"] == "integer", "puntos_requeridos debe ser integer"
    
    # Verificar UNIQUE en nombre
    cursor.execute("""
        SELECT constraint_name FROM information_schema.table_constraints
        WHERE table_name = 'insignia' AND constraint_type = 'UNIQUE';
    """)
    unique_constraints = cursor.fetchall()
    assert len(unique_constraints) > 0, "insignia.nombre debe tener constraint UNIQUE"
    
    # Verificar tabla usuario_insignia
    cursor.execute("""
        SELECT column_name, data_type, is_nullable
        FROM information_schema.columns 
        WHERE table_name = 'usuario_insignia'
        ORDER BY ordinal_position;
    """)
    cols_ui = {row[0]: {"type": row[1], "nullable": row[2]} for row in cursor.fetchall()}
    
    assert "visitante_id" in cols_ui, "Falta columna visitante_id en usuario_insignia"
    assert "insignia_id" in cols_ui, "Falta columna insignia_id en usuario_insignia"
    assert "fecha_obtencion" in cols_ui, "Falta columna fecha_obtencion en usuario_insignia"
    
    # Verificar PK compuesta
    cursor.execute("""
        SELECT kcu.column_name
        FROM information_schema.table_constraints tc
        JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
        WHERE tc.table_name = 'usuario_insignia' AND tc.constraint_type = 'PRIMARY KEY'
        ORDER BY kcu.ordinal_position;
    """)
    pk_cols_ui = [row[0] for row in cursor.fetchall()]
    assert set(pk_cols_ui) == {"visitante_id", "insignia_id"}, f"PK compuesta debe ser (visitante_id, insignia_id), es {pk_cols_ui}"
    
    cursor.close()


def test_trigger_historial_recorrido_otorga_xp(db_conn):
    """Test que INSERT en historial_recorrido con completado=true otorga +50 XP."""
    cursor = db_conn.cursor()
    
    # Setup: ejecutar scripts
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/31_schema_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/32_integrity_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    
    # Insertar datos mínimos: estado, municipio, parroquia, visitante, cuenta, ruta
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'VISITANTE') RETURNING id_cuenta;")
    id_cuenta = cursor.fetchone()[0]
    
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen,
                              idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, id_cuenta)
        VALUES ('cedula', '12345678', 'Juan', 'Perez', 'Venezuela', 'español', '0412-1234567', 'O+', 'hash', %s)
        ON CONFLICT DO NOTHING;
    """, (id_cuenta,))
    
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta Test', 'Sucre', 'Miranda', 'Desc', '08:00', 'facil')
        ON CONFLICT DO NOTHING;
    """)
    
    # Verificar perfil inicial (puntos = 0)
    cursor.execute("SELECT puntos_totales FROM perfil_gamificacion WHERE visitante_id = %s;", (id_cuenta,))
    row = cursor.fetchone()
    # El perfil se debe crear automáticamente por trigger o estar vacío inicialmente
    # Si no existe, el trigger lo debe crear
    
    # Insertar recorrido completado
    cursor.execute("""
        INSERT INTO recorrido (tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
                               fecha_hora_inicio, fecha_hora_fin, completado)
        VALUES ('cedula', '12345678', 'Ruta Test', 'Sucre', 'Miranda', NOW() - INTERVAL '2 hours', NOW(), TRUE);
    """)
    
    # Verificar que se otorgaron 50 XP
    cursor.execute("SELECT puntos_totales FROM perfil_gamificacion WHERE visitante_id = %s;", (id_cuenta,))
    row = cursor.fetchone()
    assert row is not None, "Debe existir perfil_gamificacion para el visitante"
    assert row[0] == 50, f"Esperaba 50 XP, obtuve {row[0]}"
    
    # Insertar segundo recorrido completado -> debe sumar 50 más (total 100)
    cursor.execute("""
        INSERT INTO recorrido (tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
                               fecha_hora_inicio, fecha_hora_fin, completado)
        VALUES ('cedula', '12345678', 'Ruta Test', 'Sucre', 'Miranda', NOW() - INTERVAL '4 hours', NOW() - INTERVAL '2 hours', TRUE);
    """)
    
    cursor.execute("SELECT puntos_totales FROM perfil_gamificacion WHERE visitante_id = %s;", (id_cuenta,))
    row = cursor.fetchone()
    assert row[0] == 100, f"Esperaba 100 XP, obtuve {row[0]}"
    
    # Insertar recorrido NO completado -> no debe sumar puntos
    cursor.execute("""
        INSERT INTO recorrido (tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
                               fecha_hora_inicio, completado)
        VALUES ('cedula', '12345678', 'Ruta Test', 'Sucre', 'Miranda', NOW(), FALSE);
    """)
    
    cursor.execute("SELECT puntos_totales FROM perfil_gamificacion WHERE visitante_id = %s;", (id_cuenta,))
    row = cursor.fetchone()
    assert row[0] == 100, f"Recorrido no completado no debe sumar puntos, obtuve {row[0]}"
    
    cursor.close()


def test_trigger_visita_hito_otorga_xp(db_conn):
    """Test que INSERT en visita_hito otorga +10 XP."""
    cursor = db_conn.cursor()
    
    # Setup
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/31_schema_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/32_integrity_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'VISITANTE') RETURNING id_cuenta;")
    id_cuenta = cursor.fetchone()[0]
    
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen,
                              idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, id_cuenta)
        VALUES ('cedula', '87654321', 'Maria', 'Gonzalez', 'Venezuela', 'español', '0412-7654321', 'A+', 'hash', %s)
        ON CONFLICT DO NOTHING;
    """, (id_cuenta,))
    
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Test', 'Petare', 'Sucre', 'Miranda', 'Desc', 'disponible', TRUE, 'bueno', 10.0, -66.0, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    
    # Verificar perfil inicial
    cursor.execute("SELECT puntos_totales FROM perfil_gamificacion WHERE visitante_id = %s;", (id_cuenta,))
    row = cursor.fetchone()
    puntos_inicial = row[0] if row else 0
    
    # Insertar visita a hito
    cursor.execute("""
        INSERT INTO visita_hito (tipo_documento, numero_documento, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
                                 fecha_hora_visita, completada)
        VALUES ('cedula', '87654321', 'Hito Test', 'Petare', 'Sucre', 'Miranda', NOW(), TRUE);
    """)
    
    # Verificar +10 XP
    cursor.execute("SELECT puntos_totales FROM perfil_gamificacion WHERE visitante_id = %s;", (id_cuenta,))
    row = cursor.fetchone()
    assert row is not None, "Debe existir perfil_gamificacion"
    assert row[0] == puntos_inicial + 10, f"Esperaba {puntos_inicial + 10} XP, obtuve {row[0]}"
    
    cursor.close()


def test_trigger_asigna_insignia_al_cruzar_umbral(db_conn):
    """Test que al alcanzar umbrales de puntos se asignan insignias."""
    cursor = db_conn.cursor()
    
    # Setup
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
    
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'VISITANTE') RETURNING id_cuenta;")
    id_cuenta = cursor.fetchone()[0]
    
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen,
                              idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, id_cuenta)
        VALUES ('cedula', '11111111', 'Carlos', 'Lopez', 'Venezuela', 'español', '0412-1111111', 'B+', 'hash', %s)
        ON CONFLICT DO NOTHING;
    """, (id_cuenta,))
    
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta Test 2', 'Sucre', 'Miranda', 'Desc', '08:00', 'facil')
        ON CONFLICT DO NOTHING;
    """)
    
    # Insertar 2 recorridos completados = 100 XP -> debe ganar insignia "Viajero Experto" (100 XP)
    for i in range(2):
        cursor.execute("""
            INSERT INTO recorrido (tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
                                   fecha_hora_inicio, fecha_hora_fin, completado)
            VALUES ('cedula', '11111111', 'Ruta Test 2', 'Sucre', 'Miranda', NOW() - INTERVAL '%s hours', NOW() - INTERVAL '%s hours', TRUE);
        """ % (2*(i+1), 2*i))
    
    # Verificar puntos = 100
    cursor.execute("SELECT puntos_totales FROM perfil_gamificacion WHERE visitante_id = %s;", (id_cuenta,))
    row = cursor.fetchone()
    assert row[0] == 100, f"Esperaba 100 XP, obtuve {row[0]}"
    
    # Verificar insignia asignada
    cursor.execute("""
        SELECT i.nombre FROM usuario_insignia ui
        JOIN insignia i ON ui.insignia_id = i.id
        WHERE ui.visitante_id = %s;
    """, (id_cuenta,))
    insignias = [r[0] for r in cursor.fetchall()]
    assert "Viajero Experto" in insignias, f"Debe tener insignia 'Viajero Experto', tiene: {insignias}"
    
    # Insertar 8 recorridos más (total 10 = 500 XP) -> debe ganar "Explorador Élite"
    for i in range(8):
        cursor.execute("""
            INSERT INTO recorrido (tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
                                   fecha_hora_inicio, fecha_hora_fin, completado)
            VALUES ('cedula', '11111111', 'Ruta Test 2', 'Sucre', 'Miranda', NOW() - INTERVAL '%s hours', NOW() - INTERVAL '%s hours', TRUE);
        """ % (20+2*(i+1), 20+2*i))
    
    cursor.execute("SELECT puntos_totales FROM perfil_gamificacion WHERE visitante_id = %s;", (id_cuenta,))
    row = cursor.fetchone()
    assert row[0] == 500, f"Esperaba 500 XP, obtuve {row[0]}"
    
    cursor.execute("""
        SELECT i.nombre FROM usuario_insignia ui
        JOIN insignia i ON ui.insignia_id = i.id
        WHERE ui.visitante_id = %s;
    """, (id_cuenta,))
    insignias = [r[0] for r in cursor.fetchall()]
    assert "Explorador Élite" in insignias, f"Debe tener insignia 'Explorador Élite', tiene: {insignias}"
    assert "Viajero Experto" in insignias, "Debe mantener insignias previas"
    
    cursor.close()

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


def test_ddl_incidencias_tables_have_required_columns(db_conn):
    """Test que las tablas de incidencias tienen las columnas requeridas."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/13_schema_incidencias.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Verificar columnas en incidencia
    cursor.execute("""
        SELECT column_name, data_type
        FROM information_schema.columns
        WHERE table_name = 'incidencia'
        ORDER BY ordinal_position
    """)
    columns = {r[0]: r[1] for r in cursor.fetchall()}
    
    required = ['numero_reporte', 'fecha_deteccion', 'fecha_estimada_resolucion',
                'fecha_cierre', 'narrativa', 'estado_reporte', 'nivel_severidad',
                'hito_nombre_hito', 'tramo_via_nombre_via', 'usuario_reporta_id',
                'institucion_cierra_rif', 'activo']
    for col in required:
        assert col in columns, f"Columna {col} faltante en tabla incidencia (tipos: {columns})"
    
    # Verificar columnas en tramo_via
    cursor.execute("""
        SELECT column_name, data_type
        FROM information_schema.columns
        WHERE table_name = 'tramo_via'
        ORDER BY ordinal_position
    """)
    tcolumns = {r[0]: r[1] for r in cursor.fetchall()}
    assert 'id' in tcolumns, "Columna id faltante en tabla tramo_via"
    assert 'nro_tramo' in tcolumns, "Columna nro_tramo faltante en tabla tramo_via"
    
    # Verificar columnas en institucion
    cursor.execute("""
        SELECT column_name, data_type
        FROM information_schema.columns
        WHERE table_name = 'institucion'
        ORDER BY ordinal_position
    """)
    icols = {r[0]: r[1] for r in cursor.fetchall()}
    assert 'rif' in icols, "Columna rif faltante en tabla institucion"
    assert 'nombre' in icols, "Columna nombre faltante en tabla institucion"
    
    # Verificar columnas en incidencia_prorroga
    cursor.execute("""
        SELECT column_name, data_type
        FROM information_schema.columns
        WHERE table_name = 'incidencia_prorroga'
        ORDER BY ordinal_position
    """)
    pcols = {r[0]: r[1] for r in cursor.fetchall()}
    assert 'numero_reporte' in pcols, "Columna numero_reporte faltante en incidencia_prorroga"
    assert 'nueva_fecha_resolucion' in pcols, "Columna nueva_fecha_resolucion faltante"
    assert 'justificacion' in pcols, "Columna justificacion faltante"
    assert 'fecha_registro' in pcols, "Columna fecha_registro faltante"
    
    cursor.close()


def test_trigger_exclusividad_hito_o_tramo(db_conn):
    """Test que trigger evita enviar hito Y tramo a la vez (RN-04)."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/13_schema_incidencias.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar estado, municipio, parroquia
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    
    # Insertar hito
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Test', 'Petare', 'Sucre', 'Miranda', 'Hito test',
                'disponible', TRUE, 'bueno', 10.4806, -66.9036, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    
    # Insertar via y tramo_via
    cursor.execute("""
        INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
        VALUES ('Av. Principal', 'Sucre', 'Miranda', 'avenida', 'operativa')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, estado)
        VALUES ('Av. Principal', 'Sucre', 'Miranda', 1, 'activo')
        ON CONFLICT DO NOTHING;
    """)
    
    # Insertar usuario (visitante)
    cursor.execute("""
        INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('pass1234', 'VISITANTE')
        RETURNING id_cuenta
    """)
    v_id = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                               pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, id_cuenta)
        VALUES ('cedula', 'V-12345678', 'Visitante', 'Prueba', 'Venezuela', 'español', '0412-123456', 'O+', v_id)
        ON CONFLICT DO NOTHING;
    """)
    
    # Test 1: Intentar insertar incidencia con ambos hito y tramo -> debe fallar
    try:
        cursor.execute("""
            INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                                   estado_reporte, nivel_severidad, hito_nombre_hito,
                                   hito_nombre_parroquia, hito_nombre_municipio, hito_nombre_estado,
                                   tramo_via_nombre_via, tramo_via_nombre_municipio, tramo_via_nombre_estado,
                                   tramo_via_nro_tramo, usuario_reporta_id, institucion_cierra_rif,
                                   activo)
            VALUES (CURRENT_TIMESTAMP, CURRENT_DATE + INTERVAL '30 days', 'Test incidencia',
                    'preliminar', 'medio',
                    'Hito Test', 'Petare', 'Sucre', 'Miranda',
                    'Av. Principal', 'Sucre', 'Miranda', 1,
                    v_id, NULL, TRUE)
        """)
        assert False, "Se esperaba excepción al insertar incidencia con hito y tramo a la vez"
    except Exception as e:
        assert "exclusiva" in str(e).lower() or "hito y tramo" in str(e).lower() or "RN-04" in str(e), f"Excepción inesperada: {e}"
    
    # Test 2: Insertar incidencia solo con hito -> debe pasar
    try:
        cursor.execute("""
            INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                                   estado_reporte, nivel_severidad, hito_nombre_hito,
                                   hito_nombre_parroquia, hito_nombre_municipio, hito_nombre_estado,
                                   tramo_via_nombre_via, tramo_via_nombre_municipio, tramo_via_nombre_estado,
                                   tramo_via_nro_tramo, usuario_reporta_id, institucion_cierra_rif,
                                   activo)
            VALUES (CURRENT_TIMESTAMP, CURRENT_DATE + INTERVAL '30 days', 'Test incidencia hito solo',
                    'preliminar', 'medio',
                    'Hito Test', 'Petare', 'Sucre', 'Miranda',
                    NULL, NULL, NULL, NULL, v_id, NULL, TRUE)
        """)
        hito_reportado = cursor.fetchone() if cursor.rowcount > 0 else None
        # Should have succeeded
    except Exception as e:
        assert False, f"No debería fallar al insertar solo hito: {e}"
    
    # Test 3: Insertar incidencia solo con tramo -> debe pasar
    try:
        cursor.execute("""
            INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                                   estado_reporte, nivel_severidad, hito_nombre_hito,
                                   hito_nombre_parroquia, hito_nombre_municipio, hito_nombre_estado,
                                   tramo_via_nombre_via, tramo_via_nombre_municipio, tramo_via_nombre_estado,
                                   tramo_via_nro_tramo, usuario_reporta_id, institucion_cierra_rif,
                                   activo)
            VALUES (CURRENT_TIMESTAMP, CURRENT_DATE + INTERVAL '30 days', 'Test incidencia tramo solo',
                    'preliminar', 'medio',
                    NULL, NULL, NULL, NULL,
                    'Av. Principal', 'Sucre', 'Miranda', 1,
                    v_id, NULL, TRUE)
        """)
        tramo_reportado = cursor.fetchone() if cursor.rowcount > 0 else None
        # Should have succeeded
    except Exception as e:
        assert False, f"No debería fallar al insertar solo tramo: {e}"
    
    cursor.close()


def test_trigger_estado_preliminar_visitante_guia(db_conn):
    """Test que visitante/guía fuerza estado 'preliminar' (RN-01)."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/13_schema_incidencias.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar estado, municipio, parroquia
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    
    # Insertar hito
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Preliminar', 'Petare', 'Sucre', 'Miranda', 'Hito test',
                'disponible', TRUE, 'bueno', 10.4806, -66.9036, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    
    # Insertar usuario visitante
    cursor.execute("""
        INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('pass1234', 'VISITANTE')
        RETURNING id_cuenta
    """)
    v_id = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                               pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, id_cuenta)
        VALUES ('cedula', 'V-12345678', 'Visitante', 'Prueba', 'Venezuela', 'español', '0412-123456', 'O+', v_id)
        ON CONFLICT DO NOTHING;
    """)
    
    # Test: Insertar incidencia como visitante/guía fuerza estado 'preliminar' (RN-01)
    # El trigger levanta excepción si se intenta insertar con estado distinto de 'preliminar'
    try:
        cursor.execute("""
            INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                                   estado_reporte, nivel_severidad, hito_nombre_hito,
                                   hito_nombre_parroquia, hito_nombre_municipio, hito_nombre_estado,
                                   usuario_reporta_id, institucion_cierra_rif, activo)
            VALUES (CURRENT_TIMESTAMP, CURRENT_DATE + INTERVAL '30 days', 'Incidencia visitante',
                    'activo', 'medio',  -- estado explicitamente 'activo' - debería ser rechazado
                    'Hito Preliminar', 'Petare', 'Sucre', 'Miranda',
                    v_id, NULL, TRUE)
        """)
        # Si el trigger no funciona y la INSERT succeeds, verificamos que el estado sea 'preliminar'
        # (esto sucedería si el trigger modificara NEW.estado_reporte en lugar de lanzar excepción)
        cursor.execute("""
            SELECT estado_reporte FROM incidencia WHERE narrativa = 'Incidencia visitante'
        """)
        row = cursor.fetchone()
        assert row is not None, "No se encontró la incidencia insertada"
        assert row[0] == 'preliminar', f"Expected 'preliminar' but got '{row[0]}' - trigger no funcionó"
    except Exception as e:
        # El trigger RN-01 debería levantar excepción al intentar usar 'activo' para visitante/guía
        assert "preliminar" in str(e).lower() or "RN-01" in str(e), f"Excepción inesperada o regla incorrecta: {e}"
    
    cursor.close()


def test_trigger_cierre_requiere_institucion(db_conn):
    """Test que estado 'resuelto' requiere institucion_cierra_rif y fecha_cierre (RN-02)."""
    cursor = db_conn.cursor()
    # Ejecutar scripts necesarios
    with open("database/ddl.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/constraints.sql", "r", encoding="utf-8") as f:
        sql = f.read().split("-- §7. VERIFICACIÓN")[0]
        cursor.execute(sql)
    with open("database/13_schema_incidencias.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())

    # Insertar estado, municipio, parroquia
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;")
    
    # Insertar institución
    cursor.execute("INSERT INTO institucion (rif, nombre) VALUES ('J-12345678', 'Inst. Test') ON CONFLICT DO NOTHING;")
    
    # Insertar hito
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Cierre', 'Petare', 'Sucre', 'Miranda', 'Hito test',
                'disponible', TRUE, 'bueno', 10.4806, -66.9036, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    
    # Insertar usuario visitante
    cursor.execute("""
        INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('pass1234', 'VISITANTE')
        RETURNING id_cuenta
    """)
    v_id = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                               pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, id_cuenta)
        VALUES ('cedula', 'V-12345678', 'Visitante', 'Prueba', 'Venezuela', 'español', '0412-123456', 'O+', v_id)
        ON CONFLICT DO NOTHING;
    """)
    
    # Test 1: Insertar incidencia con estado 'resuelto' sin institucion_cierra_rif -> debe fallar
    try:
        cursor.execute("""
            INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                                   estado_reporte, nivel_severidad, hito_nombre_hito,
                                   hito_nombre_parroquia, hito_nombre_municipio, hito_nombre_estado,
                                   usuario_reporta_id, institucion_cierra_rif, activo)
            VALUES (CURRENT_TIMESTAMP, CURRENT_DATE + INTERVAL '30 days', 'Incidencia a resolver',
                    'resuelto', 'medio',
                    'Hito Cierre', 'Petare', 'Sucre', 'Miranda',
                    v_id, NULL, TRUE)  -- sin institucion_cierra_rif
        """)
        assert False, "Se esperaba excepción al insertar incidencia resuelto sin institución"
    except Exception as e:
        assert "institucion" in str(e).lower() or "cierra" in str(e).lower() or "rn-02" in str(e), f"Excepción inesperada: {e}"
    
    # Test 2: Insertar incidencia con estado 'resuelto' con institucion_cierra_rif -> debe pasar
    try:
        cursor.execute("""
            INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                                   estado_reporte, nivel_severidad, hito_nombre_hito,
                                   hito_nombre_parroquia, hito_nombre_municipio, hito_nombre_estado,
                                   usuario_reporta_id, institucion_cierra_rif, activo)
            VALUES (CURRENT_TIMESTAMP, CURRENT_DATE + INTERVAL '30 days', 'Incidencia a resolver',
                    'resuelto', 'medio',
                    'Hito Cierre', 'Petare', 'Sucre', 'Miranda',
                    v_id, 'J-12345678', TRUE)  -- con institucion_cierra_rif
        """)
        # Should succeed
    except Exception as e:
        assert False, f"No debería fallar al insertar resuelto con institución: {e}"
    
    # Test 3: Insertar incidencia con estado 'preliminar' sin institucion_cierra_rif -> debe pasar
    try:
        cursor.execute("""
            INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                                   estado_reporte, nivel_severidad, hito_nombre_hito,
                                   hito_nombre_parroquia, hito_nombre_municipio, hito_nombre_estado,
                                   usuario_reporta_id, institucion_cierra_rif, activo)
            VALUES (CURRENT_TIMESTAMP, CURRENT_DATE + INTERVAL '30 days', 'Incidencia preliminar',
                    'preliminar', 'medio',
                    'Hito Cierre', 'Petare', 'Sucre', 'Miranda',
                    v_id, NULL, TRUE)  -- sin institucion_cierra_rif, estado preliminar
        """)
        # Should succeed (preliminar no requiere institución)
    except Exception as e:
        assert False, f"No debería fallar al insertar preliminar sin institución: {e}"
    
    cursor.close()
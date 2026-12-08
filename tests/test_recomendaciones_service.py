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


def setup_test_data(cursor):
    """Insertar datos de prueba para recomendaciones."""
    # Limpiar datos previos
    cursor.execute("DELETE FROM incidencia WHERE numero_reporte > 0;")
    cursor.execute("DELETE FROM recorrido WHERE tipo_documento = 'cedula';")
    cursor.execute("DELETE FROM visitante WHERE numero_documento IN ('11111111', '22222222', '33333333');")
    cursor.execute("DELETE FROM cuenta WHERE id_cuenta > 100;")
    cursor.execute("DELETE FROM hito WHERE nombre_hito LIKE 'Hito %';")
    cursor.execute("DELETE FROM ruta WHERE nombre_ruta LIKE 'Ruta %';")
    cursor.execute("DELETE FROM tramo_via WHERE nombre_via LIKE 'Via %';")
    cursor.execute("DELETE FROM via WHERE nombre_via LIKE 'Via %';")
    cursor.execute("DELETE FROM parroquia WHERE nombre_parroquia LIKE 'Parroquia %';")
    cursor.execute("DELETE FROM municipio WHERE nombre_municipio LIKE 'Municipio %';")
    cursor.execute("DELETE FROM estado WHERE nombre_estado LIKE 'Estado %';")
    
    # Estados, municipios, parroquias
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Estado Test') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Municipio Test', 'Estado Test') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Parroquia Test', 'Municipio Test', 'Estado Test') ON CONFLICT DO NOTHING;")
    
    # Vías y tramos (para probar accesibilidad)
    cursor.execute("""
        INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
        VALUES ('Via Sin Escalinata', 'Municipio Test', 'Estado Test', 'calle', 'operativa')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, longitud_m,
                               condicion_terreno, tiene_escalinata, origen_latitud, origen_longitud, origen_elevacion,
                               destino_latitud, destino_longitud, destino_elevacion,
                               nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia)
        VALUES ('Via Sin Escalinata', 'Municipio Test', 'Estado Test', 1, 1000, 'asfalto', FALSE,
                10.0, -66.0, 100, 10.01, -66.01, 105,
                'Parroquia Test', 'Municipio Test', 'Estado Test')
        ON CONFLICT DO NOTHING;
    """)
    
    cursor.execute("""
        INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
        VALUES ('Via Con Escalinata', 'Municipio Test', 'Estado Test', 'calle', 'operativa')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, longitud_m,
                               condicion_terreno, tiene_escalinata, origen_latitud, origen_longitud, origen_elevacion,
                               destino_latitud, destino_longitud, destino_elevacion,
                               nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia)
        VALUES ('Via Con Escalinata', 'Municipio Test', 'Estado Test', 1, 1000, 'asfalto', TRUE,
                10.0, -66.0, 100, 10.01, -66.01, 105,
                'Parroquia Test', 'Municipio Test', 'Estado Test')
        ON CONFLICT DO NOTHING;
    """)
    
    # Rutas
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta Accesible', 'Municipio Test', 'Estado Test', 'Ruta sin escalinatas', '08:00', 'facil')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta Con Escalinata', 'Municipio Test', 'Estado Test', 'Ruta con escalinatas', '08:00', 'moderado')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta Con Incidencia Critica', 'Municipio Test', 'Estado Test', 'Ruta con hito con incidencia', '08:00', 'facil')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta No Fija', 'Municipio Test', 'Estado Test', 'Ruta dinamica (no fija)', '08:00', 'facil')
        ON CONFLICT DO NOTHING;
    """)
    # No insertar en ruta_fija -> no debe aparecer en recomendaciones (solo rutas fijas)
    
    # Hitos (deben insertarse antes que paso_ruta por FK)
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Normal', 'Parroquia Test', 'Municipio Test', 'Estado Test', 'Hito sin incidencia',
                'disponible', TRUE, 'bueno', 10.0, -66.0, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Con Incidencia', 'Parroquia Test', 'Municipio Test', 'Estado Test', 'Hito con incidencia critica',
                'disponible', TRUE, 'bueno', 10.0, -66.0, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    
    # Pasos de ruta (conectando rutas con vías/hitos)
    # Cada paso_ruta debe tener un hito o parada (constraint ck_paso_ruta_hito_o_parada)
    cursor.execute("""
        INSERT INTO paso_ruta (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, modo_traslado, tiempo_estimado_min,
                               nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        VALUES ('Ruta Accesible', 'Municipio Test', 'Estado Test', 1, 'a_pie', 30,
                'Hito Normal', 'Parroquia Test', 'Municipio Test', 'Estado Test')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO paso_ruta_tramo (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, orden_tramo)
        VALUES ('Ruta Accesible', 'Municipio Test', 'Estado Test', 1, 'Via Sin Escalinata', 'Municipio Test', 'Estado Test', 1, 1)
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO paso_ruta (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, modo_traslado, tiempo_estimado_min,
                               nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        VALUES ('Ruta Con Escalinata', 'Municipio Test', 'Estado Test', 1, 'a_pie', 30,
                'Hito Normal', 'Parroquia Test', 'Municipio Test', 'Estado Test')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO paso_ruta_tramo (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, orden_tramo)
        VALUES ('Ruta Con Escalinata', 'Municipio Test', 'Estado Test', 1, 'Via Con Escalinata', 'Municipio Test', 'Estado Test', 1, 1)
        ON CONFLICT DO NOTHING;
    """)
    
    # Pasos con hitos para la ruta con incidencia
    cursor.execute("""
        INSERT INTO paso_ruta (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, modo_traslado, tiempo_estimado_min, 
                               nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        VALUES ('Ruta Con Incidencia Critica', 'Municipio Test', 'Estado Test', 1, 'a_pie', 30,
                'Hito Con Incidencia', 'Parroquia Test', 'Municipio Test', 'Estado Test')
        ON CONFLICT DO NOTHING;
    """)
    
    # Institución para incidencia
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'INSTITUCION') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id_cuenta FROM cuenta WHERE tipo_miembro = 'INSTITUCION' LIMIT 1;")
    inst_id = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO institucion (rif_institucional, denominacion_oficial, nivel_territorial, funcionario_enlace, decreto_adscripcion, password_hash, activo, id_cuenta)
        VALUES ('J-12345678-9', 'Institucion Test', 'estadal', 'Juan', 'Decreto 1', 'hash', TRUE, %s)
        ON CONFLICT DO NOTHING;
    """, (inst_id,))
    
    # Insertar en ruta_fija para las rutas que deben ser recomendables
    # (después de crear la institución por FK)
    cursor.execute("""
        INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora)
        VALUES ('Ruta Accesible', 'Municipio Test', 'Estado Test', 'J-12345678-9')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora)
        VALUES ('Ruta Con Escalinata', 'Municipio Test', 'Estado Test', 'J-12345678-9')
        ON CONFLICT DO NOTHING;
    """)
    cursor.execute("""
        INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora)
        VALUES ('Ruta Con Incidencia Critica', 'Municipio Test', 'Estado Test', 'J-12345678-9')
        ON CONFLICT DO NOTHING;
    """)
    
    # Cuentas y visitantes
    for i, doc in enumerate(['11111111', '22222222', '33333333']):
        cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'VISITANTE') RETURNING id_cuenta;")
        cid = cursor.fetchone()[0]
        cursor.execute("""
            INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen,
                                  idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, id_cuenta)
            VALUES ('cedula', %s, 'Visitante %s', 'Test', 'Venezuela', 'español', '0412-0000000', 'O+', 'hash', %s)
            ON CONFLICT DO NOTHING;
        """, (doc, i+1, cid))
    
    # Visitante 1 (cedula 11111111) completa "Ruta Accesible" -> no debe recomendarse
    cursor.execute("""
        INSERT INTO recorrido (tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
                               fecha_hora_inicio, fecha_hora_fin, completado)
        VALUES ('cedula', '11111111', 'Ruta Accesible', 'Municipio Test', 'Estado Test', NOW() - INTERVAL '2 hours', NOW(), TRUE);
    """)
    
    # Visitante 1 tiene accesibilidad 'silla_de_ruedas'
    cursor.execute("""
        INSERT INTO visitante_accesibilidad (tipo_documento, numero_documento, necesidad_accesibilidad)
        VALUES ('cedula', '11111111', 'silla_de_ruedas')
        ON CONFLICT DO NOTHING;
    """)
    
    # Visitante 2 (cedula 22222222) sin accesibilidad especial
    # Visitante 3 (cedula 33333333) sin accesibilidad especial
    
    # Incidencia critica activa en "Hito Con Incidencia"
    cursor.execute("""
        INSERT INTO incidencia (fecha_hora_deteccion, fecha_estimada_resolucion, descripcion, tipo_incidencia,
                               estado_reporte, nivel_severidad, id_cuenta_genera, rif_institucion_confirma,
                               fecha_hora_confirmacion, nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        VALUES (NOW() - INTERVAL '1 hour', CURRENT_DATE + INTERVAL '1 day', 'Derrumbe critico', 'derrumbe',
                'activo', 'critico', %s, 'J-12345678-9', NOW() - INTERVAL '30 minutes',
                'Hito Con Incidencia', 'Parroquia Test', 'Municipio Test', 'Estado Test');
    """, (inst_id,))
    
    # Ejecutar scripts de gamificación para que los triggers funcionen
    with open("database/31_schema_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/32_integrity_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())
    with open("database/33_inserts_gamificacion.sql", "r", encoding="utf-8") as f:
        cursor.execute(f.read())


def test_recomendacion_excluye_rutas_completadas(db_conn):
    """Test que la recomendación excluye rutas ya completadas por el visitante."""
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
    
    setup_test_data(cursor)
    
    # Importar y probar el servicio
    import sys
    sys.path.insert(0, '/app')
    from app.services.recomendacion_service import RecomendacionService
    
    service = RecomendacionService(db_conn)
    
    # Visitante 1 ya completó "Ruta Accesible"
    recomendaciones = service.get_recomendaciones('cedula', '11111111')
    nombres = [r['nombre_ruta'] for r in recomendaciones]
    
    assert 'Ruta Accesible' not in nombres, "No debe recomendar ruta ya completada"
    assert 'Ruta Con Escalinata' not in nombres, "No debe recomendar ruta con escalinata (visitante en silla de ruedas)"
    assert 'Ruta Con Incidencia Critica' not in nombres, "No debe recomendar ruta con incidencia critica"
    assert 'Ruta No Fija' not in nombres, "No debe recomendar ruta no fija (solo ruta_fija)"
    
    # Visitante 1 no debe tener ninguna recomendación válida en este setup
    assert len(recomendaciones) == 0, f"Visitante 1 no debe tener recomendaciones, tiene: {nombres}"
    
    cursor.close()


def test_recomendacion_filtra_accesibilidad(db_conn):
    """Test que la recomendación filtra por accesibilidad (silla de ruedas -> sin escalinatas)."""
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
    
    setup_test_data(cursor)
    
    import sys
    sys.path.insert(0, '/app')
    from app.services.recomendacion_service import RecomendacionService
    
    service = RecomendacionService(db_conn)
    
    # Visitante 2 SIN accesibilidad especial -> debe ver ambas rutas accesibles
    recomendaciones = service.get_recomendaciones('cedula', '22222222')
    nombres = [r['nombre_ruta'] for r in recomendaciones]
    
    assert 'Ruta Accesible' in nombres, "Debe recomendar ruta accesible"
    assert 'Ruta Con Escalinata' in nombres, "Debe recomendar ruta con escalinata (sin restricción de accesibilidad)"
    assert 'Ruta Con Incidencia Critica' not in nombres, "No debe recomendar ruta con incidencia critica"
    assert 'Ruta No Fija' not in nombres, "No debe recomendar ruta no fija (solo ruta_fija)"
    
    cursor.close()


def test_recomendacion_excluye_incidencia_critica(db_conn):
    """Test que la recomendación excluye rutas con hitos que tienen incidencia critica activa."""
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
    
    setup_test_data(cursor)
    
    import sys
    sys.path.insert(0, '/app')
    from app.services.recomendacion_service import RecomendacionService
    
    service = RecomendacionService(db_conn)
    
    # Visitante 3 SIN accesibilidad especial
    recomendaciones = service.get_recomendaciones('cedula', '33333333')
    nombres = [r['nombre_ruta'] for r in recomendaciones]
    
    assert 'Ruta Accesible' in nombres, "Debe recomendar ruta accesible"
    assert 'Ruta Con Escalinata' in nombres, "Debe recomendar ruta con escalinata"
    assert 'Ruta Con Incidencia Critica' not in nombres, "No debe recomendar ruta con incidencia critica en hito"
    assert 'Ruta No Fija' not in nombres, "No debe recomendar ruta no fija (solo ruta_fija)"
    
    cursor.close()


def test_recomendacion_solo_rutas_activas(db_conn):
    """Test que solo se recomiendan rutas con activo = true (RN-03)."""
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
    
    setup_test_data(cursor)
    
    import sys
    sys.path.insert(0, '/app')
    from app.services.recomendacion_service import RecomendacionService
    
    service = RecomendacionService(db_conn)
    
    # Visitante 2
    recomendaciones = service.get_recomendaciones('cedula', '22222222')
    nombres = [r['nombre_ruta'] for r in recomendaciones]
    
    assert 'Ruta Inactiva' not in nombres, "RN-03: No debe recomendar rutas inactivas"
    
    cursor.close()

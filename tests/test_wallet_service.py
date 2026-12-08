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


def setup_wallet_test_data(cursor):
    """Insertar datos de prueba para wallet."""
    # Limpiar datos previos
    cursor.execute("DELETE FROM credencial_digital WHERE visitante_id > 0;")
    cursor.execute("DELETE FROM experiencia_promocional WHERE titulo LIKE 'Exp %';")
    cursor.execute("DELETE FROM ruta WHERE nombre_ruta LIKE 'Ruta Wallet%';")
    cursor.execute("DELETE FROM cuenta WHERE id_cuenta > 200;")
    
    # Estado, municipio, parroquia
    cursor.execute("INSERT INTO estado (nombre_estado) VALUES ('Estado Wallet') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Municipio Wallet', 'Estado Wallet') ON CONFLICT DO NOTHING;")
    cursor.execute("INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Parroquia Wallet', 'Municipio Wallet', 'Estado Wallet') ON CONFLICT DO NOTHING;")
    
    # Cuenta y visitante
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'VISITANTE') RETURNING id_cuenta;")
    visitor_cid = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen,
                              idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, id_cuenta)
        VALUES ('cedula', '99999999', 'Wallet', 'User', 'Venezuela', 'español', '0412-9999999', 'O+', 'hash', %s)
        ON CONFLICT DO NOTHING;
    """, (visitor_cid,))
    
    # Ruta para experiencia
    cursor.execute("""
        INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad)
        VALUES ('Ruta Wallet Test', 'Municipio Wallet', 'Estado Wallet', 'Desc', '08:00', 'facil')
        ON CONFLICT DO NOTHING;
    """)
    
    # Institución y comercio para credencial
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'INSTITUCION') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id_cuenta FROM cuenta WHERE tipo_miembro = 'INSTITUCION' LIMIT 1;")
    inst_cid = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO institucion (rif_institucional, denominacion_oficial, nivel_territorial, funcionario_enlace, decreto_adscripcion, password_hash, activo, id_cuenta)
        VALUES ('J-11111111-1', 'Inst Wallet', 'estadal', 'Juan', 'Dec 1', 'hash', TRUE, %s)
        ON CONFLICT DO NOTHING;
    """, (inst_cid,))
    
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'COMERCIO') ON CONFLICT DO NOTHING;")
    cursor.execute("SELECT id_cuenta FROM cuenta WHERE tipo_miembro = 'COMERCIO' LIMIT 1;")
    com_cid = cursor.fetchone()[0]
    cursor.execute("INSERT INTO prestador (tipo_miembro) VALUES ('COMERCIO') RETURNING id_prestador;")
    prestador_id = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO comercio (rif, razon_social, categoria_comercial, aforo, nro_permiso_sanitario, cuenta_bancaria,
                              latitud, longitud, elevacion, nombre_parroquia, nombre_municipio, nombre_estado,
                              password_hash, activo, id_cuenta, id_prestador)
        VALUES ('J-22222222-2', 'Comercio Wallet', 'gastronomico', 50, 'PERM-1', 'CUENTA-1',
                10.0, -66.0, 100, 'Parroquia Wallet', 'Municipio Wallet', 'Estado Wallet',
                'hash', TRUE, %s, %s)
        ON CONFLICT DO NOTHING;
    """, (com_cid, prestador_id))
    
    # Crear un hito para la credencial
    cursor.execute("""
        INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                          estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
        VALUES ('Hito Credencial', 'Parroquia Wallet', 'Municipio Wallet', 'Estado Wallet', 'Hito para credencial',
                'disponible', TRUE, 'bueno', 10.0, -66.0, 100.0)
        ON CONFLICT DO NOTHING;
    """)
    
    # Credenciales: una emitida, una canjeada, una vencida
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, fecha_hora_canje,
                                         visitante_id, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
                                         rif_comercio, activo)
        VALUES ('CRED-EMITIDA', NOW() + INTERVAL '1 day', 100.00, 1, 'emitido', NULL,
                %s, 'Hito Credencial', 'Parroquia Wallet', 'Municipio Wallet', 'Estado Wallet', NULL, TRUE);
    """, (visitor_cid,))
    
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, fecha_hora_canje,
                                         visitante_id, rif_comercio, activo)
        VALUES ('CRED-CANJEADA', NOW() - INTERVAL '1 day', 50.00, 1, 'canjeado', NOW(),
                %s, 'J-22222222-2', TRUE);
    """, (visitor_cid,))
    
    cursor.execute("""
        INSERT INTO credencial_digital (codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado, fecha_hora_canje,
                                         visitante_id, rif_comercio, activo)
        VALUES ('CRED-VENCIDA', NOW() - INTERVAL '2 day', 25.00, 1, 'vencido', NULL,
                %s, 'J-22222222-2', TRUE);
    """, (visitor_cid,))
    
    # Experiencias promocionales: una vigente, una vencida
    cursor.execute("""
        INSERT INTO experiencia_promocional (titulo, fecha_activacion, descripcion, precio_total, cupo_maximo, porcentaje_descuento,
                                             fecha_vencimiento, codigo_promocional, rif_comercio, nombre_ruta, nombre_municipio, nombre_estado)
        VALUES ('Exp Vigente', CURRENT_DATE - INTERVAL '1 day', 'Experiencia vigente', 200.00, 10, 20.0,
                CURRENT_DATE + INTERVAL '10 day', 'PROMO1', 'J-22222222-2', 'Ruta Wallet Test', 'Municipio Wallet', 'Estado Wallet')
        ON CONFLICT DO NOTHING;
    """)
    
    cursor.execute("""
        INSERT INTO experiencia_promocional (titulo, fecha_activacion, descripcion, precio_total, cupo_maximo, porcentaje_descuento,
                                             fecha_vencimiento, codigo_promocional, rif_comercio, nombre_ruta, nombre_municipio, nombre_estado)
        VALUES ('Exp Vencida', CURRENT_DATE - INTERVAL '20 day', 'Experiencia vencida', 150.00, 5, 10.0,
                CURRENT_DATE - INTERVAL '5 day', 'PROMO2', 'J-22222222-2', 'Ruta Wallet Test', 'Municipio Wallet', 'Estado Wallet')
        ON CONFLICT DO NOTHING;
    """)


def test_wallet_returns_emitidas_credentials(db_conn):
    """Test que el wallet retorna solo credenciales en estado 'emitido'."""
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
    
    setup_wallet_test_data(cursor)
    
    import sys
    sys.path.insert(0, '/app')
    from app.services.wallet_service import WalletService
    
    service = WalletService(db_conn)
    wallet = service.get_wallet('cedula', '99999999')
    
    # Solo debe haber 1 credencial emitida
    assert len(wallet['credenciales']) == 1, f"Esperaba 1 credencial emitida, obtuve {len(wallet['credenciales'])}"
    assert wallet['credenciales'][0]['codigo_verificacion'] == 'CRED-EMITIDA'
    assert wallet['credenciales'][0]['estado'] == 'emitido'
    
    cursor.close()


def test_wallet_returns_vigentes_promociones(db_conn):
    """Test que el wallet retorna solo experiencias promocionales vigentes (fecha_vencimiento > hoy)."""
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
    
    setup_wallet_test_data(cursor)
    
    import sys
    sys.path.insert(0, '/app')
    from app.services.wallet_service import WalletService
    
    service = WalletService(db_conn)
    wallet = service.get_wallet('cedula', '99999999')
    
    from datetime import date
    # Solo debe haber 1 experiencia vigente
    assert len(wallet['experiencias_promocionales']) == 1, f"Esperaba 1 experiencia vigente, obtuve {len(wallet['experiencias_promocionales'])}"
    assert wallet['experiencias_promocionales'][0]['titulo'] == 'Exp Vigente'
    assert wallet['experiencias_promocionales'][0]['fecha_vencimiento'] >= date.today()
    
    cursor.close()


def test_wallet_empty_for_other_visitor(db_conn):
    """Test que el wallet está vacío para un visitante sin datos."""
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
    
    # Crear otro visitante sin datos
    cursor.execute("INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'VISITANTE') RETURNING id_cuenta;")
    cid = cursor.fetchone()[0]
    cursor.execute("""
        INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen,
                              idioma_nativo, telefono_emergencia, grupo_sanguineo, password_hash, id_cuenta)
        VALUES ('cedula', '88888888', 'Otro', 'User', 'Venezuela', 'español', '0412-8888888', 'O+', 'hash', %s)
        ON CONFLICT DO NOTHING;
    """, (cid,))
    
    import sys
    sys.path.insert(0, '/app')
    from app.services.wallet_service import WalletService
    
    service = WalletService(db_conn)
    wallet = service.get_wallet('cedula', '88888888')
    
    assert len(wallet['credenciales']) == 0
    assert len(wallet['experiencias_promocionales']) == 0
    
    cursor.close()

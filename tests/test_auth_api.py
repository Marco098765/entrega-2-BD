"""
Tests de integración para endpoints de autenticación (Módulo 007 - Actores y Autenticación).
"""
import os
import pytest
from fastapi.testclient import TestClient
import psycopg2
from psycopg2.extras import RealDictCursor

from app.main import app
from app.services.auth_service import hash_password

# Cliente de prueba base
client = TestClient(app)

# Cliente limpio para tests que requieren aislamiento de sesión
@pytest.fixture
def clean_client():
    """Cliente de prueba con cookies limpias."""
    c = TestClient(app)
    c.cookies.clear()
    return c

TEST_DB_URL = os.getenv("TEST_DATABASE_URL", "postgresql://rutas_user:rutas_password@127.0.0.1:5432/rutas_venezuela_test")
TEST_PASSWORD = "test123456"
TEST_PASSWORD_HASH = hash_password(TEST_PASSWORD)


@pytest.fixture(scope="module")
def setup_test_actors():
    """Configura actores de prueba en la BD."""
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    cur = conn.cursor(cursor_factory=RealDictCursor)
    
    # Insertar estado, municipio, parroquia para comercio
    cur.execute("""
        INSERT INTO estado (nombre_estado) VALUES ('TestEstado') ON CONFLICT DO NOTHING;
    """)
    cur.execute("""
        INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('TestMunicipio', 'TestEstado') ON CONFLICT DO NOTHING;
    """)
    cur.execute("""
        INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('TestParroquia', 'TestMunicipio', 'TestEstado') ON CONFLICT DO NOTHING;
    """)
    
    # Insertar cuenta y prestador para visitante
    cur.execute("""
        INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash', 'VISITANTE') RETURNING id_cuenta
    """)
    id_cuenta_visitante = cur.fetchone()["id_cuenta"]
    
    # Insertar cuenta y prestador para guia
    cur.execute("""
        INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash2', 'GUIA') RETURNING id_cuenta
    """)
    id_cuenta_guia = cur.fetchone()["id_cuenta"]
    cur.execute("""
        INSERT INTO prestador (tipo_miembro) VALUES ('GUIA') RETURNING id_prestador
    """)
    id_prestador_guia = cur.fetchone()["id_prestador"]
    
    # Insertar cuenta y prestador para comercio
    cur.execute("""
        INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash3', 'COMERCIO') RETURNING id_cuenta
    """)
    id_cuenta_comercio = cur.fetchone()["id_cuenta"]
    cur.execute("""
        INSERT INTO prestador (tipo_miembro) VALUES ('COMERCIO') RETURNING id_prestador
    """)
    id_prestador_comercio = cur.fetchone()["id_prestador"]
    
    # Insertar cuenta para institucion
    cur.execute("""
        INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('hash4', 'INSTITUCION') RETURNING id_cuenta
    """)
    id_cuenta_institucion = cur.fetchone()["id_cuenta"]
    
    # Insertar visitante (upsert para asegurar password_hash correcto)
    cur.execute("""
        INSERT INTO visitante (
            tipo_documento, numero_documento, nombres, apellidos,
            pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo,
            password_hash, activo, id_cuenta
        ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        ON CONFLICT (tipo_documento, numero_documento) DO UPDATE SET
            password_hash = EXCLUDED.password_hash,
            activo = EXCLUDED.activo,
            nombres = EXCLUDED.nombres,
            apellidos = EXCLUDED.apellidos,
            pais_origen = EXCLUDED.pais_origen,
            idioma_nativo = EXCLUDED.idioma_nativo,
            telefono_emergencia = EXCLUDED.telefono_emergencia,
            grupo_sanguineo = EXCLUDED.grupo_sanguineo,
            id_cuenta = EXCLUDED.id_cuenta
    """, (
        "cedula", "V-12345678", "Juan", "Perez",
        "Venezuela", "español", "0412-1234567", "O+",
        TEST_PASSWORD_HASH, True, id_cuenta_visitante
    ))
    
    # Insertar guia (upsert)
    cur.execute("""
        INSERT INTO guia (
            nro_rtn, codigo_licencia, acreditacion_oficial, anios_trayectoria,
            tarifa_horaria, zona_geografica_asignada, password_hash, activo,
            id_cuenta, id_prestador
        ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        ON CONFLICT (nro_rtn, codigo_licencia) DO UPDATE SET
            password_hash = EXCLUDED.password_hash,
            activo = EXCLUDED.activo,
            acreditacion_oficial = EXCLUDED.acreditacion_oficial,
            anios_trayectoria = EXCLUDED.anios_trayectoria,
            tarifa_horaria = EXCLUDED.tarifa_horaria,
            zona_geografica_asignada = EXCLUDED.zona_geografica_asignada,
            id_cuenta = EXCLUDED.id_cuenta,
            id_prestador = EXCLUDED.id_prestador
    """, (
        "GU-001", "LIC-001", "Certificado Turismo", 5,
        100.0, "Caracas", TEST_PASSWORD_HASH, True,
        id_cuenta_guia, id_prestador_guia
    ))
    
    # Insertar comercio (upsert)
    cur.execute("""
        INSERT INTO comercio (
            rif, razon_social, categoria_comercial, aforo, nro_permiso_sanitario,
            cuenta_bancaria, latitud, longitud, elevacion,
            nombre_parroquia, nombre_municipio, nombre_estado,
            password_hash, activo, id_cuenta, id_prestador
        ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        ON CONFLICT (rif) DO UPDATE SET
            password_hash = EXCLUDED.password_hash,
            activo = EXCLUDED.activo,
            razon_social = EXCLUDED.razon_social,
            categoria_comercial = EXCLUDED.categoria_comercial,
            aforo = EXCLUDED.aforo,
            nro_permiso_sanitario = EXCLUDED.nro_permiso_sanitario,
            cuenta_bancaria = EXCLUDED.cuenta_bancaria,
            latitud = EXCLUDED.latitud,
            longitud = EXCLUDED.longitud,
            elevacion = EXCLUDED.elevacion,
            nombre_parroquia = EXCLUDED.nombre_parroquia,
            nombre_municipio = EXCLUDED.nombre_municipio,
            nombre_estado = EXCLUDED.nombre_estado,
            id_cuenta = EXCLUDED.id_cuenta,
            id_prestador = EXCLUDED.id_prestador
    """, (
        "J-12345678", "Restaurante Test", "gastronomico", 50, "PERMISO123",
        "CUENTA123", 10.5, -66.9, 100.0,
        "TestParroquia", "TestMunicipio", "TestEstado",
        TEST_PASSWORD_HASH, True, id_cuenta_comercio, id_prestador_comercio
    ))
    
    # Insertar institucion (upsert)
    cur.execute("""
        INSERT INTO institucion (
            rif_institucional, denominacion_oficial, nivel_territorial,
            funcionario_enlace, decreto_adscripcion, password_hash, activo, id_cuenta
        ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
        ON CONFLICT (rif_institucional) DO UPDATE SET
            password_hash = EXCLUDED.password_hash,
            activo = EXCLUDED.activo,
            denominacion_oficial = EXCLUDED.denominacion_oficial,
            nivel_territorial = EXCLUDED.nivel_territorial,
            funcionario_enlace = EXCLUDED.funcionario_enlace,
            decreto_adscripcion = EXCLUDED.decreto_adscripcion,
            id_cuenta = EXCLUDED.id_cuenta
    """, (
        "G-99999999", "Instituto Test", "nacional",
        "Juan Test", "Decreto 123", TEST_PASSWORD_HASH, True, id_cuenta_institucion
    ))
    
    cur.close()
    conn.close()
    
    yield
    
    # Cleanup
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    cur = conn.cursor()
    cur.execute("DELETE FROM institucion WHERE rif_institucional = 'G-99999999'")
    cur.execute("DELETE FROM comercio WHERE rif = 'J-12345678'")
    cur.execute("DELETE FROM guia WHERE nro_rtn = 'GU-001' AND codigo_licencia = 'LIC-001'")
    cur.execute("DELETE FROM visitante WHERE numero_documento = 'V-12345678'")
    cur.execute("DELETE FROM prestador WHERE id_prestador IN (%s, %s)", (id_prestador_guia, id_prestador_comercio))
    cur.execute("DELETE FROM cuenta WHERE id_cuenta IN (%s, %s, %s, %s)", (id_cuenta_visitante, id_cuenta_guia, id_cuenta_comercio, id_cuenta_institucion))
    cur.execute("DELETE FROM parroquia WHERE nombre_parroquia = 'TestParroquia'")
    cur.execute("DELETE FROM municipio WHERE nombre_municipio = 'TestMunicipio'")
    cur.execute("DELETE FROM estado WHERE nombre_estado = 'TestEstado'")
    cur.close()
    conn.close()


def test_login_visitante_exitoso(setup_test_actors):
    """Test login exitoso de visitante."""
    response = client.post("/auth/login", data={
        "identificador": "cedula:V-12345678",
        "password": TEST_PASSWORD
    })
    assert response.status_code == 200
    data = response.json()
    assert data["success"] is True
    assert data["rol"] == "visitante"
    assert data["identificador"] == "cedula:V-12345678"


def test_login_guia_exitoso(setup_test_actors):
    """Test login exitoso de guía."""
    response = client.post("/auth/login", data={
        "identificador": "GU-001:LIC-001",
        "password": TEST_PASSWORD
    })
    assert response.status_code == 200
    data = response.json()
    assert data["success"] is True
    assert data["rol"] == "guia"
    assert data["identificador"] == "GU-001:LIC-001"


def test_login_comercio_exitoso(setup_test_actors):
    """Test login exitoso de comercio."""
    response = client.post("/auth/login", data={
        "identificador": "J-12345678",
        "password": TEST_PASSWORD
    })
    assert response.status_code == 200
    data = response.json()
    assert data["success"] is True
    assert data["rol"] == "comercio"
    assert data["identificador"] == "J-12345678"


def test_login_institucion_exitoso(setup_test_actors):
    """Test login exitoso de institución."""
    response = client.post("/auth/login", data={
        "identificador": "G-99999999",
        "password": TEST_PASSWORD
    })
    assert response.status_code == 200
    data = response.json()
    assert data["success"] is True
    assert data["rol"] == "institucion"
    assert data["identificador"] == "G-99999999"


def test_login_contrasena_incorrecta(setup_test_actors):
    """Test login fallido por contraseña incorrecta (401)."""
    response = client.post("/auth/login", data={
        "identificador": "cedula:V-12345678",
        "password": "contraseña_incorrecta"
    })
    assert response.status_code == 401
    assert "Credenciales inválidas" in response.json()["detail"]


def test_login_usuario_inexistente(setup_test_actors):
    """Test login fallido por usuario inexistente (401)."""
    response = client.post("/auth/login", data={
        "identificador": "cedula:V-99999999",
        "password": TEST_PASSWORD
    })
    assert response.status_code == 401
    assert "Credenciales inválidas" in response.json()["detail"]


def test_login_usuario_inactivo(setup_test_actors):
    """Test login fallido por usuario inactivo."""
    # Cambiar visitante a inactivo
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    cur = conn.cursor()
    cur.execute("UPDATE visitante SET activo = FALSE WHERE numero_documento = 'V-12345678'")
    cur.close()
    conn.close()
    
    try:
        response = client.post("/auth/login", data={
            "identificador": "cedula:V-12345678",
            "password": TEST_PASSWORD
        })
        assert response.status_code == 401
        assert "inactivo" in response.json()["detail"].lower()
    finally:
        # Restaurar
        conn = psycopg2.connect(TEST_DB_URL)
        conn.autocommit = True
        cur = conn.cursor()
        cur.execute("UPDATE visitante SET activo = TRUE WHERE numero_documento = 'V-12345678'")
        cur.close()
        conn.close()


def test_logout(setup_test_actors, clean_client):
    """Test logout limpia la sesión."""
    # Login primero
    response = clean_client.post("/auth/login", data={
        "identificador": "cedula:V-12345678",
        "password": TEST_PASSWORD
    })
    assert response.status_code == 200
    
    # Obtener cookies de sesión
    session_cookie = response.cookies.get("session")
    assert session_cookie is not None
    
    # Logout
    response = clean_client.post("/auth/logout", cookies={"session": session_cookie})
    assert response.status_code == 200
    assert response.json()["success"] is True


def test_cambiar_password_exitoso(setup_test_actors, clean_client):
    """Test cambio de contraseña exitoso."""
    # Login
    response = clean_client.post("/auth/login", data={
        "identificador": "cedula:V-12345678",
        "password": TEST_PASSWORD
    })
    assert response.status_code == 200
    session_cookie = response.cookies.get("session")
    
    # Cambiar contraseña
    new_password = "nueva_contraseña_789"
    response = clean_client.post("/auth/cambiar-password", data={
        "current_password": TEST_PASSWORD,
        "new_password": new_password
    }, cookies={"session": session_cookie})
    
    assert response.status_code == 200
    assert response.json()["success"] is True
    assert "actualizada" in response.json()["message"].lower()
    
    # Verificar que la nueva contraseña funciona
    response = clean_client.post("/auth/login", data={
        "identificador": "cedula:V-12345678",
        "password": new_password
    })
    assert response.status_code == 200
    
    # Restaurar contraseña original para otros tests
    conn = psycopg2.connect(TEST_DB_URL)
    conn.autocommit = True
    cur = conn.cursor()
    cur.execute("UPDATE visitante SET password_hash = %s WHERE numero_documento = 'V-12345678'", (TEST_PASSWORD_HASH,))
    cur.close()
    conn.close()


def test_cambiar_password_actual_incorrecta(setup_test_actors, clean_client):
    """Test cambio de contraseña fallido por contraseña actual incorrecta."""
    response = clean_client.post("/auth/login", data={
        "identificador": "cedula:V-12345678",
        "password": TEST_PASSWORD
    })
    session_cookie = response.cookies.get("session")
    
    response = clean_client.post("/auth/cambiar-password", data={
        "current_password": "contraseña_incorrecta",
        "new_password": "nueva_contraseña_789"
    }, cookies={"session": session_cookie})
    
    assert response.status_code == 401
    assert "incorrecta" in response.json()["detail"].lower()


def test_cambiar_password_sin_autenticar(clean_client):
    """Test cambio de contraseña fallido sin sesión (401)."""
    response = clean_client.post("/auth/cambiar-password", data={
        "current_password": "actual",
        "new_password": "nueva"
    })
    assert response.status_code == 401


def test_get_me_autenticado(setup_test_actors, clean_client):
    """Test obtener usuario autenticado actual."""
    response = clean_client.post("/auth/login", data={
        "identificador": "cedula:V-12345678",
        "password": TEST_PASSWORD
    })
    session_cookie = response.cookies.get("session")
    
    response = clean_client.get("/auth/me", cookies={"session": session_cookie})
    assert response.status_code == 200
    data = response.json()
    assert data["authenticated"] is True
    assert data["identificador"] == "cedula:V-12345678"
    assert data["rol"] == "visitante"


def test_get_me_sin_autenticar(clean_client):
    """Test obtener usuario sin autenticar (401)."""
    response = clean_client.get("/auth/me")
    assert response.status_code == 401
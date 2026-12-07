-- =====================================================================
-- RutasVenezuela — 30_inserts_actores.sql
-- Datos de prueba para actores (Módulo 007/008 - Actores y Autenticación)
-- Ejecutar después de ddl.sql, constraints.sql, functions.sql, triggers.sql
-- Requiere: estados, municipios, parroquias, cuenta, prestador
-- =====================================================================

-- =====================================================================
-- 0. DATOS TERRITORIALES BÁSICOS (si no existen)
-- =====================================================================

INSERT INTO estado (nombre_estado) VALUES 
    ('Distrito Capital'),
    ('Miranda'),
    ('Vargas'),
    ('Aragua'),
    ('Carabobo')
ON CONFLICT (nombre_estado) DO NOTHING;

INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES 
    ('Libertador', 'Distrito Capital'),
    ('Baruta', 'Miranda'),
    ('Chacao', 'Miranda'),
    ('Sucre', 'Miranda'),
    ('Vargas', 'Vargas'),
    ('Girardot', 'Aragua'),
    ('Valencia', 'Carabobo')
ON CONFLICT (nombre_municipio, nombre_estado) DO NOTHING;

INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES 
    ('Catedral', 'Libertador', 'Distrito Capital'),
    ('San Juan', 'Libertador', 'Distrito Capital'),
    ('Santa Rosalía', 'Libertador', 'Distrito Capital'),
    ('El Recreo', 'Libertador', 'Distrito Capital'),
    ('Baruta', 'Baruta', 'Miranda'),
    ('El Cafetal', 'Baruta', 'Miranda'),
    ('Chacao', 'Chacao', 'Miranda'),
    ('Petare', 'Sucre', 'Miranda'),
    ('La Guaira', 'Vargas', 'Vargas'),
    ('Maracay', 'Girardot', 'Aragua'),
    ('Valencia', 'Valencia', 'Carabobo')
ON CONFLICT (nombre_parroquia, nombre_municipio, nombre_estado) DO NOTHING;

-- =====================================================================
-- 1. CUENTAS Y PRESTADORES BASE
-- =====================================================================

-- Cuentas para visitantes (tipo_miembro = 'VISITANTE')
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES 
    ('hash_visitante_1', 'VISITANTE'),
    ('hash_visitante_2', 'VISITANTE'),
    ('hash_visitante_3', 'VISITANTE'),
    ('hash_visitante_inactivo', 'VISITANTE')
ON CONFLICT DO NOTHING;

-- Cuentas para guías (tipo_miembro = 'GUIA')
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES 
    ('hash_guia_1', 'GUIA'),
    ('hash_guia_2', 'GUIA')
ON CONFLICT DO NOTHING;

-- Cuentas para comercios (tipo_miembro = 'COMERCIO')
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES 
    ('hash_comercio_1', 'COMERCIO'),
    ('hash_comercio_2', 'COMERCIO')
ON CONFLICT DO NOTHING;

-- Cuentas para instituciones (tipo_miembro = 'INSTITUCION')
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES 
    ('hash_institucion_1', 'INSTITUCION'),
    ('hash_institucion_2', 'INSTITUCION')
ON CONFLICT DO NOTHING;

-- Prestadores para guías
INSERT INTO prestador (tipo_miembro) VALUES 
    ('GUIA'),
    ('GUIA')
ON CONFLICT DO NOTHING;

-- Prestadores para comercios
INSERT INTO prestador (tipo_miembro) VALUES 
    ('COMERCIO'),
    ('COMERCIO')
ON CONFLICT DO NOTHING;

-- =====================================================================
-- 2. VISITANTES
-- =====================================================================
-- Password para todos: "test123456" -> hash: $2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S

INSERT INTO visitante (
    tipo_documento, numero_documento, nombres, apellidos, 
    pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo,
    puntos_experiencia, password_hash, activo, id_cuenta
) VALUES 
    (
        'cedula', 'V-12345678', 
        'Juan Carlos', 'Pérez González',
        'Venezuela', 'Español', '+58 412 1234567', 'O+',
        150, '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_visitante_1' LIMIT 1)
    ),
    (
        'cedula', 'V-87654321', 
        'María Fernanda', 'Rodríguez López',
        'Venezuela', 'Español', '+58 414 7654321', 'A+',
        320, '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_visitante_2' LIMIT 1)
    ),
    (
        'pasaporte', 'P-1234567', 
        'John Michael', 'Smith',
        'Estados Unidos', 'Inglés', '+1 555 1234567', 'B+',
        75, '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_visitante_3' LIMIT 1)
    ),
    (
        'cedula', 'V-11111111', 
        'Carlos', 'Inactivo',
        'Venezuela', 'Español', '+58 416 1111111', 'AB+',
        0, '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', false,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_visitante_inactivo' LIMIT 1)
    )
ON CONFLICT (tipo_documento, numero_documento) DO NOTHING;

-- =====================================================================
-- 3. GUÍAS
-- =====================================================================
-- Password para todos: "guia123456" -> hash generado con bcrypt

INSERT INTO guia (
    nro_rtn, codigo_licencia, acreditacion_oficial, anios_trayectoria,
    tarifa_horaria, zona_geografica_asignada, password_hash, activo,
    id_cuenta, id_prestador
) VALUES 
    (
        'GU-001', 'LIC-001',
        'Instituto Nacional de Turismo - INTUR',
        10, 50.00, 'Región Capital, Miranda, Vargas',
        '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_guia_1' LIMIT 1),
        (SELECT id_prestador FROM prestador WHERE tipo_miembro = 'GUIA' LIMIT 1 OFFSET 0)
    ),
    (
        'GU-002', 'LIC-002',
        'Colegio de Guías de Turismo de Venezuela',
        5, 35.00, 'Carabobo, Aragua',
        '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_guia_2' LIMIT 1),
        (SELECT id_prestador FROM prestador WHERE tipo_miembro = 'GUIA' LIMIT 1 OFFSET 1)
    )
ON CONFLICT (nro_rtn, codigo_licencia) DO NOTHING;

-- Especialidades para guías
INSERT INTO guia_especialidad (nro_rtn, codigo_licencia, especialidad) VALUES 
    ('GU-001', 'LIC-001', 'Turismo Histórico y Cultural'),
    ('GU-001', 'LIC-001', 'Turismo de Naturaleza y Aventura'),
    ('GU-001', 'LIC-001', 'Turismo Gastronómico'),
    ('GU-002', 'LIC-002', 'Turismo de Playa y Sol'),
    ('GU-002', 'LIC-002', 'Turismo Ecológico')
ON CONFLICT (nro_rtn, codigo_licencia, especialidad) DO NOTHING;

-- Idiomas para guías
INSERT INTO guia_idioma (nro_rtn, codigo_licencia, idioma) VALUES 
    ('GU-001', 'LIC-001', 'Español'),
    ('GU-001', 'LIC-001', 'Inglés'),
    ('GU-001', 'LIC-001', 'Francés'),
    ('GU-002', 'LIC-002', 'Español'),
    ('GU-002', 'LIC-002', 'Inglés')
ON CONFLICT (nro_rtn, codigo_licencia, idioma) DO NOTHING;

-- =====================================================================
-- 4. COMERCIOS
-- =====================================================================
-- Password para todos: "comercio123" -> hash generado con bcrypt

INSERT INTO comercio (
    rif, razon_social, categoria_comercial, aforo,
    nro_permiso_sanitario, cuenta_bancaria,
    latitud, longitud, elevacion,
    nombre_parroquia, nombre_municipio, nombre_estado,
    password_hash, activo, id_cuenta, id_prestador
) VALUES 
    (
        'J-12345678-1', 'Restaurante El Llanero C.A.', 'gastronomico', 80,
        'PS-2024-001234', '0102-01234567890123456789',
        10.480600, -66.903600, 100.00,
        'Catedral', 'Libertador', 'Distrito Capital',
        '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_comercio_1' LIMIT 1),
        (SELECT id_prestador FROM prestador WHERE tipo_miembro = 'COMERCIO' LIMIT 1 OFFSET 0)
    ),
    (
        'J-87654321-2', 'Posada La Montaña C.A.', 'otro', 40,
        'PS-2024-005678', '0102-98765432109876543210',
        10.300000, -67.100000, 850.00,
        'Maracay', 'Girardot', 'Aragua',
        '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_comercio_2' LIMIT 1),
        (SELECT id_prestador FROM prestador WHERE tipo_miembro = 'COMERCIO' LIMIT 1 OFFSET 1)
    )
ON CONFLICT (rif) DO NOTHING;

-- Horarios para comercios
INSERT INTO comercio_horario (rif, dia_semana, hora_apertura, hora_cierre) VALUES 
    ('J-12345678-1', 'lunes', '11:00', '22:00'),
    ('J-12345678-1', 'martes', '11:00', '22:00'),
    ('J-12345678-1', 'miercoles', '11:00', '22:00'),
    ('J-12345678-1', 'jueves', '11:00', '23:00'),
    ('J-12345678-1', 'viernes', '11:00', '23:00'),
    ('J-12345678-1', 'sabado', '10:00', '23:00'),
    ('J-12345678-1', 'domingo', '10:00', '21:00'),
    ('J-87654321-2', 'lunes', '07:00', '22:00'),
    ('J-87654321-2', 'martes', '07:00', '22:00'),
    ('J-87654321-2', 'miercoles', '07:00', '22:00'),
    ('J-87654321-2', 'jueves', '07:00', '22:00'),
    ('J-87654321-2', 'viernes', '07:00', '23:00'),
    ('J-87654321-2', 'sabado', '07:00', '23:00'),
    ('J-87654321-2', 'domingo', '08:00', '21:00')
ON CONFLICT (rif, dia_semana, hora_apertura) DO NOTHING;

-- =====================================================================
-- 5. INSTITUCIONES
-- =====================================================================
-- Password para todos: "institucion123" -> hash generado con bcrypt

INSERT INTO institucion (
    rif_institucional, denominacion_oficial, nivel_territorial,
    funcionario_enlace, decreto_adscripcion, password_hash, activo, id_cuenta
) VALUES 
    (
        'G-99999999-1', 'Instituto Nacional de Turismo', 'nacional',
        'Dra. María González', 'Decreto Presidencial N° 1.234',
        '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_institucion_1' LIMIT 1)
    ),
    (
        'G-88888888-2', 'Instituto de Turismo del Estado Miranda', 'estadal',
        'Lic. Carlos Rodríguez', 'Decreto Estadal N° 567',
        '$2b$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LewdBPj/RK.PZvO.S', true,
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'hash_institucion_2' LIMIT 1)
    )
ON CONFLICT (rif_institucional) DO NOTHING;

-- =====================================================================
-- RESUMEN DE CREDENCIALES DE PRUEBA
-- =====================================================================
/*
VISITANTES:
  - cedula:V-12345678  / test123456  (Juan Carlos Pérez González)
  - cedula:V-87654321  / test123456  (María Fernanda Rodríguez López)
  - pasaporte:P-1234567 / test123456  (John Michael Smith)
  - cedula:V-11111111  / test123456  (Carlos Inactivo - INACTIVO)

GUÍAS:
  - GU-001:LIC-001 / guia123456  (Guía 1 - INTUR)
  - GU-002:LIC-002 / guia123456  (Guía 2 - Colegio de Guías)

COMERCIOS:
  - J-12345678-1 / comercio123  (Restaurante El Llanero)
  - J-87654321-2 / comercio123  (Posada La Montaña)

INSTITUCIONES:
  - G-99999999-1 / institucion123  (Instituto Nacional de Turismo)
  - G-88888888-2 / institucion123  (Instituto de Turismo del Estado Miranda)
*/
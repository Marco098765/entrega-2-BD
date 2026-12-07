-- =====================================================================
-- RutasVenezuela — 24_inserts_credenciales.sql
-- Datos de prueba para credencial_digital (Módulo 007)
-- Ejecutar DESPUÉS de ddl.sql, constraints.sql, triggers.sql
-- Requiere: datos base en estado, municipio, parroquia, hito, horario_visita, comercio, comercio_horario, cuenta, visitante, guia
-- =====================================================================

-- =====================================================================
-- DATOS BASE REQUERIDOS (si no existen en tests)
-- =====================================================================

-- Jerarquía territorial
INSERT INTO estado (nombre_estado) VALUES 
    ('Distrito Capital'), ('Miranda'), ('Aragua'), ('Mérida'), ('Dependencias Federales')
ON CONFLICT DO NOTHING;

INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES
    ('Libertador', 'Distrito Capital'),
    ('Chacao', 'Miranda'),
    ('Mario Briceño Iragorry', 'Aragua'),
    ('Libertador', 'Mérida'),
    ('Los Roques', 'Dependencias Federales')
ON CONFLICT DO NOTHING;

INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES
    ('El Recreo', 'Libertador', 'Distrito Capital'),
    ('Chacao', 'Chacao', 'Miranda'),
    ('El Limón', 'Mario Briceño Iragorry', 'Aragua'),
    ('Mérida', 'Libertador', 'Mérida'),
    ('Los Roques', 'Los Roques', 'Dependencias Federales')
ON CONFLICT DO NOTHING;

-- Hitos de prueba
INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion, estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion) VALUES
    ('Plaza Bolívar', 'El Recreo', 'Libertador', 'Distrito Capital', 'Plaza principal histórica de Caracas', 'disponible', FALSE, 'bueno', 10.5065, -66.9145, 900.00),
    ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', 'Parque nacional El Ávila', 'disponible', FALSE, 'excelente', 10.5300, -66.8500, 1800.00),
    ('Plaza Bolívar de Mérida', 'Mérida', 'Libertador', 'Mérida', 'Plaza principal de Mérida', 'disponible', TRUE, 'bueno', 8.5980, -71.1420, 1630.00),
    ('Cayo de Agua', 'Los Roques', 'Los Roques', 'Dependencias Federales', 'Cayo paradisíaco en Los Roques', 'disponible', TRUE, 'excelente', 11.8000, -66.7500, 0.00)
ON CONFLICT DO NOTHING;

-- Horarios de visita para hitos con horarios
INSERT INTO horario_visita (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, dia_semana, hora_apertura, hora_cierre) VALUES
    ('Plaza Bolívar', 'El Recreo', 'Libertador', 'Distrito Capital', 'lunes', '08:00', '18:00'),
    ('Plaza Bolívar', 'El Recreo', 'Libertador', 'Distrito Capital', 'martes', '08:00', '18:00'),
    ('Plaza Bolívar', 'El Recreo', 'Libertador', 'Distrito Capital', 'miercoles', '08:00', '18:00'),
    ('Plaza Bolívar', 'El Recreo', 'Libertador', 'Distrito Capital', 'jueves', '08:00', '18:00'),
    ('Plaza Bolívar', 'El Recreo', 'Libertador', 'Distrito Capital', 'viernes', '08:00', '18:00'),
    ('Plaza Bolívar', 'El Recreo', 'Libertador', 'Distrito Capital', 'sabado', '09:00', '14:00'),
    ('Plaza Bolívar', 'El Recreo', 'Libertador', 'Distrito Capital', 'domingo', '09:00', '14:00'),
    ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', 'lunes', '07:00', '17:00'),
    ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', 'martes', '07:00', '17:00'),
    ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', 'miercoles', '07:00', '17:00'),
    ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', 'jueves', '07:00', '17:00'),
    ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', 'viernes', '07:00', '17:00'),
    ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', 'sabado', '07:00', '17:00'),
    ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', 'domingo', '07:00', '17:00')
ON CONFLICT DO NOTHING;

-- Comercios de prueba (requieren cuenta y prestador)
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES 
    ('hash_comercio1', 'COMERCIO'),
    ('hash_comercio2', 'COMERCIO'),
    ('hash_comercio3', 'COMERCIO')
ON CONFLICT DO NOTHING;

INSERT INTO prestador (tipo_miembro) VALUES 
    ('COMERCIO'),
    ('COMERCIO'),
    ('COMERCIO')
ON CONFLICT DO NOTHING;

INSERT INTO comercio (rif, razon_social, categoria_comercial, aforo, nro_permiso_sanitario, cuenta_bancaria, latitud, longitud, elevacion, nombre_parroquia, nombre_municipio, nombre_estado, id_cuenta, id_prestador) VALUES
    ('J-30000001-1', 'Hacienda Cacaotera El Saman', 'gastronomico', 50, 'PERMISO-001', '0102-0123-45-6789012345', 10.2000, -67.1000, 300.00, 'El Limón', 'Mario Briceño Iragorry', 'Aragua', 1, 1),
    ('J-30000002-2', 'Museo de Arte Contemporáneo', 'artesania', 100, 'PERMISO-002', '0102-0123-45-6789012346', 10.5100, -66.8900, 950.00, 'Chacao', 'Chacao', 'Miranda', 2, 2),
    ('J-30000003-3', 'Restaurante Andino La Montaña', 'gastronomico', 80, 'PERMISO-003', '0102-0123-45-6789012347', 8.6000, -71.1500, 1650.00, 'Mérida', 'Libertador', 'Mérida', 3, 3)
ON CONFLICT DO NOTHING;

-- Horarios de comercio
INSERT INTO comercio_horario (rif, dia_semana, hora_apertura, hora_cierre) VALUES
    ('J-30000001-1', 'lunes', '09:00', '18:00'),
    ('J-30000001-1', 'martes', '09:00', '18:00'),
    ('J-30000001-1', 'miercoles', '09:00', '18:00'),
    ('J-30000001-1', 'jueves', '09:00', '18:00'),
    ('J-30000001-1', 'viernes', '09:00', '20:00'),
    ('J-30000001-1', 'sabado', '10:00', '16:00'),
    ('J-30000002-2', 'lunes', '10:00', '18:00'),
    ('J-30000002-2', 'martes', '10:00', '18:00'),
    ('J-30000002-2', 'miercoles', '10:00', '18:00'),
    ('J-30000002-2', 'jueves', '10:00', '18:00'),
    ('J-30000002-2', 'viernes', '10:00', '18:00'),
    ('J-30000002-2', 'sabado', '10:00', '16:00'),
    ('J-30000003-3', 'lunes', '11:00', '22:00'),
    ('J-30000003-3', 'martes', '11:00', '22:00'),
    ('J-30000003-3', 'miercoles', '11:00', '22:00'),
    ('J-30000003-3', 'jueves', '11:00', '22:00'),
    ('J-30000003-3', 'viernes', '11:00', '23:00'),
    ('J-30000003-3', 'sabado', '11:00', '23:00'),
    ('J-30000003-3', 'domingo', '12:00', '20:00')
ON CONFLICT DO NOTHING;

-- Guías de prueba
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES 
    ('hash_guia1', 'GUIA'),
    ('hash_guia2', 'GUIA')
ON CONFLICT DO NOTHING;

INSERT INTO prestador (tipo_miembro) VALUES 
    ('GUIA'),
    ('GUIA')
ON CONFLICT DO NOTHING;

INSERT INTO guia (nro_rtn, codigo_licencia, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_geografica_asignada, id_cuenta, id_prestador) VALUES
    ('RTN-001', 'LIC-001', 'MINISTERIO DE TURISMO - Guía Especializado', 8, 25.00, 'Distrito Capital, Miranda', 4, 4),
    ('RTN-002', 'LIC-002', 'MINISTERIO DE TURISMO - Guía Ornitólogo', 12, 35.00, 'Aragua, Carabobo', 5, 5)
ON CONFLICT DO NOTHING;

-- Visitantes de prueba
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES 
    ('hash_visitante1', 'VISITANTE'),
    ('hash_visitante2', 'VISITANTE')
ON CONFLICT DO NOTHING;

INSERT INTO prestador (tipo_miembro) VALUES 
    ('VISITANTE'),
    ('VISITANTE')
ON CONFLICT DO NOTHING;

INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos, pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, id_cuenta, id_prestador) VALUES
    ('cedula', 'V-12345678', 'Juan Carlos', 'Pérez González', 'Venezuela', 'español', '0412-1234567', 'O+', 6, 6),
    ('pasaporte', 'P-87654321', 'Maria Elena', 'Rodríguez López', 'Colombia', 'español', '0414-7654321', 'A+', 7, 7)
ON CONFLICT DO NOTHING;

-- =====================================================================
-- CREDENCIALES DIGITALES DE PRUEBA
-- =====================================================================

-- 1. Credencial HITO - Estado emitido, dentro de horario (Plaza Bolívar - lunes 08:00-18:00)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    activo
) VALUES (
    'CRED-HITO-001',
    NOW() + INTERVAL '1 day',
    25.00,
    2,
    'emitido',
    'Plaza Bolívar',
    'El Recreo',
    'Libertador',
    'Distrito Capital',
    TRUE
) ON CONFLICT DO NOTHING;

-- 2. Credencial HITO - Estado canjeado (ya canjeada)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    fecha_hora_canje,
    hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    activo
) VALUES (
    'CRED-HITO-002',
    NOW() - INTERVAL '2 days',
    25.00,
    3,
    'canjeado',
    NOW() - INTERVAL '1 day',
    'Plaza Bolívar',
    'El Recreo',
    'Libertador',
    'Distrito Capital',
    TRUE
) ON CONFLICT DO NOTHING;

-- 3. Credencial HITO - Estado cancelado
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    activo
) VALUES (
    'CRED-HITO-003',
    NOW() + INTERVAL '3 days',
    25.00,
    1,
    'cancelado',
    'Plaza Bolívar',
    'El Recreo',
    'Libertador',
    'Distrito Capital',
    TRUE
) ON CONFLICT DO NOTHING;

-- 4. Credencial HITO - Libre acceso (Plaza Bolívar de Mérida - libre_acceso = TRUE)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    activo
) VALUES (
    'CRED-HITO-LIBRE-001',
    NOW() + INTERVAL '5 days',
    0.00,
    4,
    'emitido',
    'Plaza Bolívar de Mérida',
    'Mérida',
    'Libertador',
    'Mérida',
    TRUE
) ON CONFLICT DO NOTHING;

-- 5. Credencial HITO - Cayo de Agua (libre acceso, Los Roques)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    activo
) VALUES (
    'CRED-HITO-LIBRE-002',
    NOW() + INTERVAL '7 days',
    0.00,
    2,
    'emitido',
    'Cayo de Agua',
    'Los Roques',
    'Los Roques',
    'Dependencias Federales',
    TRUE
) ON CONFLICT DO NOTHING;

-- 6. Credencial COMERCIO - Hacienda Cacaotera (emitida)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    rif_comercio,
    activo
) VALUES (
    'CRED-COM-001',
    NOW() + INTERVAL '2 days',
    65.00,
    2,
    'emitido',
    'J-30000001-1',
    TRUE
) ON CONFLICT DO NOTHING;

-- 7. Credencial COMERCIO - Museo Arte Contemporáneo (canjeada)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    fecha_hora_canje,
    rif_comercio,
    activo
) VALUES (
    'CRED-COM-002',
    NOW() - INTERVAL '1 day',
    0.00,
    1,
    'canjeado',
    NOW() - INTERVAL '12 hours',
    'J-30000002-2',
    TRUE
) ON CONFLICT DO NOTHING;

-- 8. Credencial COMERCIO - Restaurante Andino (vencida)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    rif_comercio,
    activo
) VALUES (
    'CRED-COM-003',
    NOW() - INTERVAL '5 days',
    150.00,
    4,
    'vencido',
    'J-30000003-3',
    TRUE
) ON CONFLICT DO NOTHING;

-- 9. Credencial GUIA - RTN-001 (emitida)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    nro_rtn_guia, codigo_licencia_guia,
    activo
) VALUES (
    'CRED-GUIA-001',
    NOW() + INTERVAL '4 days',
    85.00,
    2,
    'emitido',
    'RTN-001', 'LIC-001',
    TRUE
) ON CONFLICT DO NOTHING;

-- 10. Credencial GUIA - RTN-002 (canjeada)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    fecha_hora_canje,
    nro_rtn_guia, codigo_licencia_guia,
    activo
) VALUES (
    'CRED-GUIA-002',
    NOW() - INTERVAL '3 days',
    120.00,
    3,
    'canjeado',
    NOW() - INTERVAL '2 days',
    'RTN-002', 'LIC-002',
    TRUE
) ON CONFLICT DO NOTHING;

-- 11. Credencial HITO - Con visitante asociado (Parque Waraira Repano)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    visitante_id,
    hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    activo
) VALUES (
    'CRED-HITO-VIS-001',
    NOW() + INTERVAL '6 days',
    50.00,
    2,
    'emitido',
    6,  -- id_cuenta del visitante 1
    'Parque Nacional Waraira Repano',
    'Chacao',
    'Chacao',
    'Miranda',
    TRUE
) ON CONFLICT DO NOTHING;

-- 12. Credencial COMERCIO - Con visitante asociado (Museo)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    visitante_id,
    rif_comercio,
    activo
) VALUES (
    'CRED-COM-VIS-001',
    NOW() + INTERVAL '8 days',
    35.00,
    1,
    'emitido',
    7,  -- id_cuenta del visitante 2
    'J-30000002-2',
    TRUE
) ON CONFLICT DO NOTHING;

-- 13. Credencial HITO - Vencida (fecha pasada, estado vencido)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    activo
) VALUES (
    'CRED-HITO-VENC-001',
    NOW() - INTERVAL '10 days',
    25.00,
    1,
    'vencido',
    'Plaza Bolívar',
    'El Recreo',
    'Libertador',
    'Distrito Capital',
    TRUE
) ON CONFLICT DO NOTHING;

-- 14. Credencial INACTIVA (borrado lógico)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    activo
) VALUES (
    'CRED-INACTIVA-001',
    NOW() + INTERVAL '1 day',
    100.00,
    5,
    'emitido',
    'Plaza Bolívar',
    'El Recreo',
    'Libertador',
    'Distrito Capital',
    FALSE
) ON CONFLICT DO NOTHING;

-- 15. Credencial GUIA - Para prueba de canje en horario (emitida)
INSERT INTO credencial_digital (
    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
    nro_rtn_guia, codigo_licencia_guia,
    activo
) VALUES (
    'CRED-GUIA-CANJE-001',
    NOW() + INTERVAL '1 day',
    200.00,
    2,
    'emitido',
    'RTN-001', 'LIC-001',
    TRUE
) ON CONFLICT DO NOTHING;

-- =====================================================================
-- VERIFICACIÓN
-- =====================================================================
SELECT 
    cd.codigo_verificacion,
    cd.fecha_hora_programada,
    cd.monto,
    cd.beneficiarios,
    cd.estado,
    cd.fecha_hora_canje,
    CASE 
        WHEN cd.hito_id IS NOT NULL THEN 'Hito: ' || cd.hito_id
        WHEN cd.rif_comercio IS NOT NULL THEN 'Comercio: ' || cd.rif_comercio
        WHEN cd.nro_rtn_guia IS NOT NULL THEN 'Guía: ' || cd.nro_rtn_guia
    END AS tipo_referencia,
    cd.visitante_id,
    cd.activo
FROM credencial_digital cd
ORDER BY cd.fecha_hora_programada;

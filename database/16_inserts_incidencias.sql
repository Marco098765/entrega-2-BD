-- =====================================================================
-- RutasVenezuela — 16_inserts_incidencias.sql
-- Datos de prueba para el módulo Incidencias (004)
-- Ejecutar DESPUÉS de 13_schema_incidencias.sql y 14_integrity_incidencias.sql
-- Incluye: visitante, institución, y una incidencia en cada estado
-- =====================================================================

-- =====================================================================
-- §0. Datos base: estado, municipio, parroquia
-- =====================================================================
INSERT INTO estado (nombre_estado) VALUES ('Miranda') ON CONFLICT DO NOTHING;
INSERT INTO estado (nombre_estado) VALUES ('Distrito Capital') ON CONFLICT DO NOTHING;
INSERT INTO estado (nombre_estado) VALUES ('La Guaira') ON CONFLICT DO NOTHING;

INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;
INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;
INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES ('Vargas', 'La Guaira') ON CONFLICT DO NOTHING;

INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Petare', 'Sucre', 'Miranda') ON CONFLICT DO NOTHING;
INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Altagracia', 'Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;
INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES ('Carayaca', 'Vargas', 'La Guaira') ON CONFLICT DO NOTHING;

-- =====================================================================
-- §1. Instituciones (tabla temporal mínima)
-- =====================================================================
INSERT INTO institucion (rif, nombre) VALUES ('J-12345678', 'Instituto Nacional de Parques (INPARQUES)') ON CONFLICT DO NOTHING;
INSERT INTO institucion (rif, nombre) VALUES ('J-87654321', 'Protección Civil Miranda') ON CONFLICT DO NOTHING;
INSERT INTO institucion (rif, nombre) VALUES ('J-11111111', 'Gobierno de Distrito Capital') ON CONFLICT DO NOTHING;

-- =====================================================================
-- §2. Usuarios de prueba (cuenta + visitante/guía)
-- =====================================================================
-- Visitante 1
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('pass1234', 'VISITANTE') ON CONFLICT DO NOTHING;
INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                       pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, id_cuenta)
VALUES ('cedula', 'V-12345678', 'Carlos', 'Pérez', 'Venezuela', 'español', '0412-1234567', 'O+', 
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'pass1234' AND tipo_miembro = 'VISITANTE' LIMIT 1))
ON CONFLICT DO NOTHING;

-- Visitante 2
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('pass5678', 'VISITANTE') ON CONFLICT DO NOTHING;
INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                       pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, id_cuenta)
VALUES ('cedula', 'V-87654321', 'María', 'González', 'Venezuela', 'español', '0414-7654321', 'A+',
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'pass5678' AND tipo_miembro = 'VISITANTE' LIMIT 1))
ON CONFLICT DO NOTHING;

-- Guía
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('guia1234', 'GUIA') ON CONFLICT DO NOTHING;
INSERT INTO prestador (tipo_miembro) VALUES ('GUIA') ON CONFLICT DO NOTHING;
INSERT INTO guia (nro_rtn, codigo_licencia, acreditacion_oficial, anios_trayectoria, tarifa_horaria, zona_geografica_asignada, id_cuenta, id_prestador)
VALUES ('J-000123', 'LIC-001', 'MITUR-2020-001', 5, 50.00, 'Waraira Repano', 
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'guia1234' AND tipo_miembro = 'GUIA' LIMIT 1),
        (SELECT id_prestador FROM prestador WHERE tipo_miembro = 'GUIA' LIMIT 1))
ON CONFLICT DO NOTHING;

-- =====================================================================
-- §3. Hitos de prueba (Waraira Repano / Ávila y Centro Caracas)
-- =====================================================================
INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                  estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
VALUES ('Hotel Humboldt', 'Petare', 'Sucre', 'Miranda', 'Hotel histórico en el teleférico de Waraira Repano',
        'disponible', FALSE, 'bueno', 10.5119, -66.8156, 2100.0)
ON CONFLICT DO NOTHING;

INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                  estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
VALUES ('Pico Naiguatá', 'Carayaca', 'Vargas', 'La Guaira', 'Pico más alto de la cordillera de la Costa',
        'disponible', TRUE, 'excelente', 10.5667, -66.7667, 2765.0)
ON CONFLICT DO NOTHING;

INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                  estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
VALUES ('Plaza Bolívar Caracas', 'Altagracia', 'Libertador', 'Distrito Capital', 'Plaza principal del centro histórico',
        'disponible', TRUE, 'bueno', 10.5069, -66.9136, 900.0)
ON CONFLICT DO NOTHING;

-- =====================================================================
-- §4. Vías y tramos de prueba
-- =====================================================================
INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
VALUES ('Carretera Panamericana', 'Sucre', 'Miranda', 'avenida', 'operativa')
ON CONFLICT DO NOTHING;

INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
VALUES ('Autopista Regional del Centro', 'Libertador', 'Distrito Capital', 'avenida', 'operativa')
ON CONFLICT DO NOTHING;

INSERT INTO tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, estado)
VALUES ('Carretera Panamericana', 'Sucre', 'Miranda', 1, 'activo')
ON CONFLICT DO NOTHING;

INSERT INTO tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, estado)
VALUES ('Autopista Regional del Centro', 'Libertador', 'Distrito Capital', 1, 'activo')
ON CONFLICT DO NOTHING;

-- =====================================================================
-- §5. INCIDENCIAS DE PRUEBA - Una en cada estado
-- =====================================================================

-- Obtener IDs de usuarios
-- Visitante Carlos Pérez
DO $$
DECLARE
    v_visitante_carlos INTEGER;
    v_visitante_maria INTEGER;
    v_guia INTEGER;
BEGIN
    SELECT id_cuenta INTO v_visitante_carlos 
    FROM cuenta c JOIN visitante v ON c.id_cuenta = v.id_cuenta 
    WHERE v.numero_documento = 'V-12345678';
    
    SELECT id_cuenta INTO v_visitante_maria 
    FROM cuenta c JOIN visitante v ON c.id_cuenta = v.id_cuenta 
    WHERE v.numero_documento = 'V-87654321';
    
    SELECT id_cuenta INTO v_guia 
    FROM cuenta c JOIN guia g ON c.id_cuenta = g.id_cuenta 
    WHERE g.nro_rtn = 'J-000123';
    
    -- =================================================================
    -- INCIDENCIA 1: ESTADO PRELIMINAR (Derrumbe en Ávila - Visitante)
    -- =================================================================
    INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                           estado_reporte, severidad, hito_nombre_hito, hito_nombre_parroquia,
                           hito_nombre_municipio, hito_nombre_estado,
                           usuario_reporta_id, activo)
    VALUES (CURRENT_TIMESTAMP - INTERVAL '2 days', CURRENT_DATE + INTERVAL '15 days',
            'Derrumbe en el tramo del teleférico hacia Hotel Humboldt. Bloquea el acceso peatonal.',
            'preliminar', 'critico',
            'Hotel Humboldt', 'Petare', 'Sucre', 'Miranda',
            v_visitante_carlos, TRUE)
    ON CONFLICT DO NOTHING;

    -- =================================================================
    -- INCIDENCIA 2: ESTADO ACTIVO (Manifestación en Plaza Bolívar - Guía)
    -- =================================================================
    INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                           estado_reporte, severidad, hito_nombre_hito, hito_nombre_parroquia,
                           hito_nombre_municipio, hito_nombre_estado,
                           usuario_reporta_id, activo)
    VALUES (CURRENT_TIMESTAMP - INTERVAL '5 days', CURRENT_DATE + INTERVAL '2 days',
            'Manifestación pacífica en Plaza Bolívar impide acceso normal. Se recomienda ruta alternativa.',
            'activo', 'medio',
            'Plaza Bolívar Caracas', 'Altagracia', 'Libertador', 'Distrito Capital',
            v_guia, TRUE)
    ON CONFLICT DO NOTHING;

    -- =================================================================
    -- INCIDENCIA 3: ESTADO RESUELTO (Falla suministro agua - Visitante, cerrado por INPARQUES)
    -- =================================================================
    INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                           estado_reporte, severidad, hito_nombre_hito, hito_nombre_parroquia,
                           hito_nombre_municipio, hito_nombre_estado,
                           usuario_reporta_id, institucion_cierra_rif, fecha_cierre, activo)
    VALUES (CURRENT_TIMESTAMP - INTERVAL '20 days', CURRENT_DATE - INTERVAL '5 days',
            'Falla en suministro de agua potable en sector Hotel Humboldt. Reparada por Hidrocapital.',
            'resuelto', 'bajo',
            'Hotel Humboldt', 'Petare', 'Sucre', 'Miranda',
            v_visitante_carlos, 'J-12345678', CURRENT_TIMESTAMP - INTERVAL '5 days', TRUE)
    ON CONFLICT DO NOTHING;

    -- =================================================================
    -- INCIDENCIA 4: ESTADO RECHAZADO (Falsa alarma - Visitante, rechazado por Protección Civil)
    -- =================================================================
    INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                           estado_reporte, severidad, hito_nombre_hito, hito_nombre_parroquia,
                           hito_nombre_municipio, hito_nombre_estado,
                           usuario_reporta_id, institucion_cierra_rif, fecha_cierre, activo)
    VALUES (CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_DATE + INTERVAL '5 days',
            'Reporte de incendio forestal en Pico Naiguatá. Verificación aérea confirmó que era humo de quema controlada agrícola.',
            'rechazado', 'bajo',
            'Pico Naiguatá', 'Carayaca', 'Vargas', 'La Guaira',
            v_visitante_maria, 'J-87654321', CURRENT_TIMESTAMP - INTERVAL '8 days', TRUE)
    ON CONFLICT DO NOTHING;

    -- =================================================================
    -- INCIDENCIA 5: ESTADO ACTIVO EN TRAMO DE VÍA (Derrumbe Carretera Panamericana)
    -- =================================================================
    INSERT INTO incidencia (fecha_deteccion, fecha_estimada_resolucion, narrativa,
                           estado_reporte, severidad, 
                           tramo_via_nombre_via, tramo_via_nombre_municipio, tramo_via_nombre_estado, tramo_via_nro_tramo,
                           usuario_reporta_id, activo)
    VALUES (CURRENT_TIMESTAMP - INTERVAL '1 day', CURRENT_DATE + INTERVAL '10 days',
            'Derrumbe en km 12 de Carretera Panamericana sentido Caracas-La Guaira. Un carril bloqueado.',
            'activo', 'critico',
            'Carretera Panamericana', 'Sucre', 'Miranda', 1,
            v_guia, TRUE)
    ON CONFLICT DO NOTHING;

    -- =================================================================
    -- PRÓRROGAS DE PRUEBA
    -- =================================================================
    -- Prórroga para incidencia 2 (manifestación)
    INSERT INTO incidencia_prorroga (numero_reporte, nueva_fecha_resolucion, justificacion, fecha_registro)
    VALUES (
        (SELECT numero_reporte FROM incidencia WHERE narrativa LIKE '%Manifestación%' LIMIT 1),
        CURRENT_DATE + INTERVAL '7 days',
        'La manifestación se extendió por negociaciones sindicales',
        CURRENT_TIMESTAMP - INTERVAL '1 day'
    )
    ON CONFLICT DO NOTHING;

    -- Prórroga para incidencia 5 (derrumbes carretera)
    INSERT INTO incidencia_prorroga (numero_reporte, nueva_fecha_resolucion, justificacion, fecha_registro)
    VALUES (
        (SELECT numero_reporte FROM incidencia WHERE narrativa LIKE '%Carretera Panamericana%' LIMIT 1),
        CURRENT_DATE + INTERVAL '20 days',
        'Lluvias continuas retrasan limpieza y estabilización del talud',
        CURRENT_TIMESTAMP - INTERVAL '12 hours'
    )
    ON CONFLICT DO NOTHING;

END $$;

-- =====================================================================
-- §6. VERIFICACIÓN
-- =====================================================================
SELECT 'Incidencias insertadas:' AS status;
SELECT numero_reporte, estado_reporte, severidad, 
       COALESCE(hito_nombre_hito, tramo_via_nombre_via || ' Tramo ' || tramo_via_nro_tramo) AS ubicacion,
       CASE 
           WHEN hito_nombre_hito IS NOT NULL THEN 'Hito'
           ELSE 'Tramo Vía'
       END AS tipo
FROM incidencia
ORDER BY numero_reporte;

SELECT 'Prórrogas insertadas:' AS status;
SELECT p.numero_reporte, p.nueva_fecha_resolucion, p.fecha_registro
FROM incidencia_prorroga p
ORDER BY p.fecha_registro;
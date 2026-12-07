-- =====================================================================
-- RutasVenezuela — 20_inserts_evaluaciones.sql
-- Datos de prueba para el módulo Evaluaciones y Calidad Turística (005)
-- Ejecutar DESPUÉS de 17_schema_evaluaciones.sql, 18_integrity_evaluaciones.sql
-- =====================================================================

-- =====================================================================
-- §0. Datos base: estado, municipio, parroquia (si no existen)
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
-- §1. Visita a hito (registrar que un visitante visitó un hito)
-- =====================================================================
-- Este registro es obligatorio para que el trigger RN-03 permita la evaluación.
INSERT INTO visita_hito (visitante_id, hito_id, fecha_hora)
VALUES (1, 1, CURRENT_TIMESTAMP) ON CONFLICT DO NOTHING;

-- =====================================================================
-- §2. Visitante de prueba
-- =====================================================================
INSERT INTO cuenta (contrasena, tipo_miembro) VALUES ('pass1234', 'VISITANTE') ON CONFLICT DO NOTHING;

INSERT INTO visitante (tipo_documento, numero_documento, nombres, apellidos,
                       pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo, id_cuenta)
VALUES ('cedula', 'V-11111111', 'Juan', 'Pérez', 'Venezuela', 'español', '0414-1111111', 'O+', 
        (SELECT id_cuenta FROM cuenta WHERE contrasena = 'pass1234' AND tipo_miembro = 'VISITANTE' LIMIT 1))
ON CONFLICT DO NOTHING;

-- =====================================================================
-- §3. Hito de prueba
-- =====================================================================
INSERT INTO hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, descripcion,
                  estado_operativo, libre_acceso, estado_conservacion, latitud, longitud, elevacion)
VALUES ('Cerro El Ávila', 'Carayaca', 'Vargas', 'La Guaira', 'Mountain peak in the Venezuelan Coast Range',
        'disponible', TRUE, 'bueno', 10.5667, -66.7667, 2765.0)
ON CONFLICT DO NOTHING;

-- Registrar visita del visitante al hito
INSERT INTO visita_hito (visitante_id, hito_id, fecha_hora)
VALUES ((SELECT id FROM visitante WHERE numero_documento = 'V-11111111'), 
        (SELECT id FROM hito WHERE nombre_hito = 'Cerro El Ávila'), CURRENT_TIMESTAMP)
ON CONFLICT DO NOTHING;

-- =====================================================================
-- §4. Evaluaciones de prueba
-- =====================================================================

-- Evaluación válida para hito visitado (calificación 5 estrellas)
INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, fecha_emision, opinion_textual, verificado, activo, visitante_id, hito_id)
VALUES ('EVAL-001', 5, 5, CURRENT_TIMESTAMP, 'Experiencia extraordinaria, recomiendo ampliamente!', TRUE, TRUE,
        (SELECT id FROM visitante WHERE numero_documento = 'V-11111111'),
        (SELECT id FROM hito WHERE nombre_hito = 'Cerro El Ávila'))
ON CONFLICT DO NOTHING;

-- Evaluación con calificación 1 (mínima válida)
INSERT INTO evaluacion (codigo_resena, calificacion, indice_seguridad, fecha_emision, opinion_textual, verificado, activo, visitante_id, hito_id)
VALUES ('EVAL-002', 1, 1, CURRENT_TIMESTAMP, 'La experiencia fue regular, nada del otro mundo.', FALSE, TRUE,
        (SELECT id FROM visitante WHERE numero_documento = 'V-11111111'),
        (SELECT id FROM hito WHERE nombre_hito = 'Cerro El Ávila'))
ON CONFLICT DO NOTHING;

-- =====================================================================
-- §5. VERIFICACIÓN
-- =====================================================================
SELECT 'Datos de evaluaciones insertados:' AS status;
SELECT count(*) AS evaluaciones FROM evaluacion WHERE activo = TRUE;
SELECT count(*) AS visitas FROM visita_hito;
SELECT e.codigo_resena, e.calificacion, e.opinion_textual, h.nombre_hito, v.nombres
FROM evaluacion e
JOIN visitante v ON e.visitante_id = v.id
JOIN hito h ON e.hito_id = h.id
WHERE e.activo = TRUE
ORDER BY e.id;
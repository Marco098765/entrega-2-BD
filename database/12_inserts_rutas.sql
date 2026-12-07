-- ============================================================
-- RutasVenezuela — 12_inserts_rutas.sql
-- Datos de prueba para el módulo Rutas Turísticas (Módulo 003)
-- Ejecutar como rutas_user en rutas_venezuela_test
-- ============================================================

-- Datos mínimos (tablas temporales del módulo 003)
INSERT INTO municipio (nombre, nombre_estado) VALUES ('Libertador', 'Distrito Capital') ON CONFLICT DO NOTHING;
INSERT INTO municipio (nombre, nombre_estado) VALUES ('Sucre', 'Miranda') ON CONFLICT DO NOTHING;

-- Hitos (destinos de los pasos)
INSERT INTO hito (nombre) VALUES ('Plaza Bolívar') ON CONFLICT DO NOTHING;
INSERT INTO hito (nombre) VALUES ('Parque del Este') ON CONFLICT DO NOTHING;
INSERT INTO hito (nombre) VALUES ('Teleférico de Caracas') ON CONFLICT DO NOTHING;
INSERT INTO hito (nombre) VALUES ('Hacienda Cacao Chuao') ON CONFLICT DO NOTHING;
INSERT INTO hito (nombre) VALUES ('Casco Histórico') ON CONFLICT DO NOTHING;

-- Paradas de transporte (destinos de los pasos)
INSERT INTO parada_transporte (nombre) VALUES ('Estación Metro Capitolio') ON CONFLICT DO NOTHING;
INSERT INTO parada_transporte (nombre) VALUES ('Parada Bus Las Mercedes') ON CONFLICT DO NOTHING;
INSERT INTO parada_transporte (nombre) VALUES ('Teleférico Warairarepano') ON CONFLICT DO NOTHING;

-- Guías
INSERT INTO guia (nombre) VALUES ('María González') ON CONFLICT DO NOTHING;
INSERT INTO guia (nombre) VALUES ('Carlos Ramírez') ON CONFLICT DO NOTHING;

-- Visitantes
INSERT INTO visitante (tipo_documento, numero_documento) VALUES ('cedula', 'V-12345678') ON CONFLICT DO NOTHING;
INSERT INTO visitante (tipo_documento, numero_documento) VALUES ('pasaporte', 'P-98765432') ON CONFLICT DO NOTHING;


-- ============================================================
-- Ruta 1: "Ruta del Cacao" (fija, 3 pasos: hito, parada, hito)
-- ============================================================
INSERT INTO ruta (nombre, municipio_origen_id, tipo, duracion_estimada, mejor_horario, nivel_dificultad, activo)
VALUES ('Ruta del Cacao', 1, 'fija', 240, '08:00', 'media', TRUE)
RETURNING id;

-- Pasos de la Ruta del Cacao (orden 1, 2, 3)
-- Paso 1: Hito Plaza Bolívar
INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
VALUES (1, 1, 1, NULL);
-- Paso 2: Parada Bus Las Mercedes
INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
VALUES (1, 2, NULL, 2);
-- Paso 3: Hito Hacienda Cacao Chuao
INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
VALUES (1, 3, 4, NULL);


-- ============================================================
-- Ruta 2: "Ruta Histórica Caracas" (fija, 3 pasos: hito, hito, parada)
-- ============================================================
INSERT INTO ruta (nombre, municipio_origen_id, tipo, duracion_estimada, mejor_horario, nivel_dificultad, activo)
VALUES ('Ruta Histórica Caracas', 1, 'fija', 180, '09:00', 'baja', TRUE)
RETURNING id;

-- Pasos de la Ruta Histórica Caracas
-- Paso 1: Hito Plaza Bolívar
INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
VALUES (2, 1, 1, NULL);
-- Paso 2: Hito Casco Histórico
INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
VALUES (2, 2, 5, NULL);
-- Paso 3: Parada Estación Metro Capitolio
INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
VALUES (2, 3, NULL, 1);


-- ============================================================
-- Ruta 3: "Ruta Ávila Dinámica" (dinamica, 2 pasos: parada, hito)
-- ============================================================
INSERT INTO ruta (nombre, municipio_origen_id, tipo, duracion_estimada, mejor_horario, nivel_dificultad, activo)
VALUES ('Ruta Ávila Dinámica', 2, 'dinamica', 300, '07:00', 'alta', TRUE)
RETURNING id;

-- Pasos de la Ruta Ávila Dinámica
-- Paso 1: Parada Teleférico Warairarepano
INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
VALUES (3, 1, NULL, 3);
-- Paso 2: Hito Teleférico de Caracas
INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
VALUES (3, 2, 3, NULL);


-- ============================================================
-- Guías adscritos (RN-05: un guía no puede duplicarse en una ruta)
-- ============================================================
INSERT INTO guia_ruta (ruta_id, guia_id) VALUES (1, 1) ON CONFLICT DO NOTHING; -- María en Ruta del Cacao
INSERT INTO guia_ruta (ruta_id, guia_id) VALUES (2, 2) ON CONFLICT DO NOTHING; -- Carlos en Ruta Histórica
INSERT INTO guia_ruta (ruta_id, guia_id) VALUES (3, 1) ON CONFLICT DO NOTHING; -- María en Ruta Ávila


-- ============================================================
-- Historial de recorridos (RN-06: visitante existe, ruta activa)
-- ============================================================
INSERT INTO historial_recorrido (visitante_id, ruta_id, fecha_hora, completado)
VALUES (1, 1, '2026-11-01 10:00:00', TRUE) ON CONFLICT DO NOTHING; -- V-12345678 completa Ruta del Cacao
INSERT INTO historial_recorrido (visitante_id, ruta_id, fecha_hora, completado)
VALUES (2, 2, '2026-11-05 14:30:00', TRUE) ON CONFLICT DO NOTHING; -- P-98765432 completa Ruta Histórica
INSERT INTO historial_recorrido (visitante_id, ruta_id, fecha_hora, completado)
VALUES (1, 3, '2026-11-10 08:00:00', FALSE) ON CONFLICT DO NOTHING; -- V-12345678 no completa Ruta Ávila


-- ============================================================
-- VERIFICACIÓN
-- ============================================================
SELECT 'Rutas insertadas:' AS status;
SELECT id, nombre, tipo, duracion_estimada, nivel_dificultad, activo FROM ruta ORDER BY id;

SELECT 'Pasos insertados:' AS status;
SELECT rp.ruta_id, rp.nro_orden, rp.hito_id, rp.parada_id FROM ruta_paso rp ORDER BY rp.ruta_id, rp.nro_orden;

SELECT 'Guías adscritos:' AS status;
SELECT * FROM guia_ruta ORDER BY ruta_id, guia_id;

SELECT 'Historial de recorridos:' AS status;
SELECT id, visitante_id, ruta_id, fecha_hora, completado FROM historial_recorrido ORDER BY id;

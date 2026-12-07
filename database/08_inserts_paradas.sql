-- ============================================================
-- RutasVenezuela — 08_inserts_paradas.sql
-- Datos de prueba para el módulo Paradas de Transporte
-- Ejecutar como rutas_user en rutas_venezuela_test
-- ============================================================

-- ============================================================
-- 1. Datos de vías (vías)
-- ============================================================
-- Vía 1: Av. Bolívar (Operativa)
INSERT INTO via (nombre, nombre_municipio, nombre_estado, tipo_via, estado_operativo) 
VALUES ('Av. Bolívar', 'Libertador', 'Distrito Capital', 'avenida', 'operativa')
ON CONFLICT DO NOTHING;

-- Vía 2: Via Cerrada (cierre_total)
INSERT INTO via (nombre, nombre_municipio, nombre_estado, tipo_via, estado_operativo) 
VALUES ('Via Cerrada', 'Sucre', 'Miranda', 'calle', 'cierre_total')
ON CONFLICT DO NOTHING;

-- Vía 3: Ruta Fija (Operativa)
INSERT INTO via (nombre, nombre_municipio, nombre_estado, tipo_via, estado_operativo) 
VALUES ('Ruta Fija Principal', 'Caracas', 'Distrito Capital', 'ruta_fija', 'operativa')
ON CONFLICT DO NOTHING;

-- ============================================================
-- 2. Datos de paradas
-- ============================================================
-- Parada 1: Estación Metro Chacaíto (Vía 1)
INSERT INTO parada_transporte (codigo_oficial, nombre, modalidad, tarifa_basica, accesible, 
                               lat, long, elev, hora_apertura, hora_cierre, estado_operativo, 
                               frecuencia, aforo_maximo, via_id, activo)
VALUES ('P-METRO-001', 'Estación Metro Chacaíto', 'metro', 0.50, TRUE, 
         10.500000, -66.900000, 850.00, '05:00', '23:00', 'activa', 10, 500, 1, TRUE)
ON CONFLICT (codigo_oficial) DO NOTHING;

-- Parada 2: Parada Bus Sabana Grande (Vía 1)
INSERT INTO parada_transporte (codigo_oficial, nombre, modalidad, tarifa_basica, accesible, 
                               lat, long, elev, hora_apertura, hora_cierre, estado_operativo, 
                               frecuencia, aforo_maximo, via_id, activo)
VALUES ('P-BUS-002', 'Parada Sabana Grande', 'autobus_urbano', 0.30, TRUE, 
         10.495000, -66.875000, 860.00, '06:00', '20:00', 'activa', 15, 40, 1, TRUE)
ON CONFLICT (codigo_oficial) DO NOTHING;

-- Parada 3: Teleférico Warairarepano (Vía 3)
INSERT INTO parada_transporte (codigo_oficial, nombre, modalidad, tarifa_basica, accesible, 
                               lat, long, elev, hora_apertura, hora_cierre, estado_operativo, 
                               frecuencia, aforo_maximo, via_id, activo)
VALUES ('P-TEL-003', 'Teleférico Warairarepano', 'teleferico', 1.20, TRUE, 
         10.750000, -66.750000, 1200.00, '08:00', '17:00', 'activa', 5, 30, 3, TRUE)
ON CONFLICT (codigo_oficial) DO NOTHING;

-- Parada 4: Parada sin vía asignada (se puede probar asignar vía cerrada luego)
INSERT INTO parada_transporte (codigo_oficial, nombre, modalidad, tarifa_basica, accesible, 
                               lat, long, elev, hora_apertura, hora_cierre, estado_operativo, 
                               frecuencia, aforo_maximo, via_id, activo)
VALUES ('P-CERRADA-004', 'Parada Cerrada Temporal', 'autobus_urbano', 0.40, TRUE, 
         10.485000, -66.880000, 855.00, '07:00', '19:00', 'activa', 8, 45, NULL, TRUE)
ON CONFLICT (codigo_oficial) DO NOTHING;

-- ============================================================
-- 3. Datos de equipamiento
-- ============================================================
-- Parada 1: Estación Metro Chacaíto - con techo y bicicletero
INSERT INTO equipamiento_parada (parada_id, tiene_techo, tiene_iluminacion, tiene_taquilla, 
                                tiene_vigilancia, tiene_estacionamiento, tiene_bicicletero)
VALUES (1, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE)
ON CONFLICT (parada_id) DO NOTHING;

-- Parada 2: Parada Sabana Grande - con vigilancia y estacionamiento
INSERT INTO equipamiento_parada (parada_id, tiene_techo, tiene_iluminacion, tiene_taquilla, 
                                tiene_vigilancia, tiene_estacionamiento, tiene_bicicletero)
VALUES (2, FALSE, TRUE, FALSE, TRUE, TRUE, FALSE)
ON CONFLICT (parada_id) DO NOTHING;

-- Parada 3: Teleférico Warairarepano - con todo el equipamiento
INSERT INTO equipamiento_parada (parada_id, tiene_techo, tiene_iluminacion, tiene_taquilla, 
                                tiene_vigilancia, tiene_estacionamiento, tiene_bicicletero)
VALUES (3, TRUE, TRUE, TRUE, TRUE, TRUE, TRUE)
ON CONFLICT (parada_id) DO NOTHING;

-- Parada 4: Parada Cerrada Temporal - con techo y vigilancia (para probar trigger)
INSERT INTO equipamiento_parada (parada_id, tiene_techo, tiene_iluminacion, tiene_taquilla, 
                                tiene_vigilancia, tiene_estacionamiento, tiene_bicicletero)
VALUES (4, TRUE, TRUE, FALSE, TRUE, FALSE, FALSE)
ON CONFLICT (parada_id) DO NOTHING;

-- ============================================================
-- 4. Datos de vía asociada para paradas (para pruebas de triggers)
-- ============================================================
-- Vía 1 ya existe (Av. Bolívar)
-- Vía 2 ya existe (Via Cerrada)
-- Vía 2 ya existe (Ruta Fija Principal)
-- =====================================================================
-- RutasVenezuela — 33_inserts_gamificacion.sql
-- Datos de prueba para gamificación: insignias base.
-- Ejecutar DESPUÉS de 32_integrity_gamificacion.sql.
-- Módulo 010 - Valor Agregado (T-06)
-- =====================================================================

-- =====================================================================
-- §0. LIMPIEZA (re-ejecutable)
-- =====================================================================
DELETE FROM insignia WHERE nombre IN ('Viajero Experto', 'Explorador Élite', 'Novato', 'Aventurero', 'Leyenda');

-- =====================================================================
-- §1. INSIGNIAS BASE (umbrales de puntos)
-- =====================================================================
-- Novato: 0 XP (nivel inicial)
INSERT INTO insignia (nombre, descripcion, puntos_requeridos)
VALUES ('Novato', 'Bienvenido a RutasVenezuela. ¡Comienza tu aventura!', 0)
ON CONFLICT (nombre) DO NOTHING;

-- Viajero Experto: 100 XP (RF-02, Criterio de aceptación)
INSERT INTO insignia (nombre, descripcion, puntos_requeridos)
VALUES ('Viajero Experto', 'Has completado tus primeras rutas y visitado hitos emblemáticos. ¡100 XP alcanzados!', 100)
ON CONFLICT (nombre) DO NOTHING;

-- Aventurero: 250 XP (nivel intermedio)
INSERT INTO insignia (nombre, descripcion, puntos_requeridos)
VALUES ('Aventurero', 'Tu espíritu explorador no conoce límites. 250 XP de pura aventura.', 250)
ON CONFLICT (nombre) DO NOTHING;

-- Explorador Élite: 500 XP (RF-02, Criterio de aceptación)
INSERT INTO insignia (nombre, descripcion, puntos_requeridos)
VALUES ('Explorador Élite', 'Has recorrido gran parte de Venezuela. ¡500 XP! Eres un explorador de élite.', 500)
ON CONFLICT (nombre) DO NOTHING;

-- Leyenda: 1000 XP (nivel máximo)
INSERT INTO insignia (nombre, descripcion, puntos_requeridos)
VALUES ('Leyenda', 'Tu nombre será recordado en cada rincón del país. 1000 XP: eres una leyenda viva.', 1000)
ON CONFLICT (nombre) DO NOTHING;

-- =====================================================================
-- §2. VERIFICACIÓN
-- =====================================================================
SELECT 'Insignias base insertadas' AS status;
SELECT id, nombre, puntos_requeridos, descripcion
FROM insignia
ORDER BY puntos_requeridos;

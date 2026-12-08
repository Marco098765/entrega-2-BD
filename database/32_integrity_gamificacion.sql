-- =====================================================================
-- RutasVenezuela — 32_integrity_gamificacion.sql
-- Triggers PL/pgSQL para gamificación: puntos automáticos e insignias.
-- Ejecutar DESPUÉS de 31_schema_gamificacion.sql.
-- Módulo 010 - Valor Agregado (T-02)
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DROP TRIGGER IF EXISTS trg_recorrido_completado_xp ON recorrido;
DROP FUNCTION IF EXISTS fn_trg_recorrido_completado_xp() CASCADE;
DROP TRIGGER IF EXISTS trg_visita_hito_completada_xp ON visita_hito;
DROP FUNCTION IF EXISTS fn_trg_visita_hito_completada_xp() CASCADE;
DROP FUNCTION IF EXISTS fn_gamificacion_actualizar_puntos_y_insignias() CASCADE;

-- =====================================================================
-- §1. FUNCIÓN AUXILIAR: Actualizar puntos y evaluar insignias
--       Centraliza la lógica para evitar duplicación.
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_gamificacion_actualizar_puntos_y_insignias(
    p_visitante_id INTEGER,
    p_puntos_ganados INTEGER
) RETURNS VOID AS $$
DECLARE
    v_puntos_anteriores INTEGER;
    v_puntos_nuevos INTEGER;
    v_nueva_insignia RECORD;
BEGIN
    -- 1. Obtener o crear perfil de gamificación
    INSERT INTO perfil_gamificacion (visitante_id, puntos_totales)
    VALUES (p_visitante_id, p_puntos_ganados)
    ON CONFLICT (visitante_id) DO UPDATE SET
        puntos_totales = perfil_gamificacion.puntos_totales + p_puntos_ganados
    RETURNING puntos_totales INTO v_puntos_nuevos;

    -- Obtener puntos anteriores (antes de la suma)
    v_puntos_anteriores := v_puntos_nuevos - p_puntos_ganados;

    -- 2. Evaluar insignias: buscar insignias cuyo umbral se cruzó
    --    (puntos_anteriores < puntos_requeridos <= puntos_nuevos)
    FOR v_nueva_insignia IN
        SELECT i.id, i.nombre
        FROM insignia i
        WHERE i.puntos_requeridos > v_puntos_anteriores
          AND i.puntos_requeridos <= v_puntos_nuevos
          AND NOT EXISTS (
              SELECT 1 FROM usuario_insignia ui
              WHERE ui.visitante_id = p_visitante_id
                AND ui.insignia_id = i.id
          )
        ORDER BY i.puntos_requeridos ASC
    LOOP
        -- Insertar insignia ganada
        INSERT INTO usuario_insignia (visitante_id, insignia_id, fecha_obtencion)
        VALUES (p_visitante_id, v_nueva_insignia.id, CURRENT_TIMESTAMP);
    END LOOP;

    -- 3. Actualizar nivel en perfil_gamificacion basado en el mayor umbral alcanzado
    UPDATE perfil_gamificacion pg
    SET nivel = COALESCE((
        SELECT i.nombre
        FROM insignia i
        WHERE i.puntos_requeridos <= pg.puntos_totales
        ORDER BY i.puntos_requeridos DESC
        LIMIT 1
    ), 'Novato')
    WHERE pg.visitante_id = p_visitante_id;

END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

-- =====================================================================
-- §2. TRIGGER: Recorrido completado (+50 XP)
--       Se dispara AFTER INSERT en recorrido cuando completado = TRUE.
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_trg_recorrido_completado_xp()
RETURNS TRIGGER AS $$
DECLARE
    v_visitante_id INTEGER;
BEGIN
    -- Solo actuar si el recorrido se marca como completado
    IF NEW.completado = TRUE THEN
        -- Obtener id_cuenta del visitante (FK via cuenta)
        SELECT id_cuenta INTO v_visitante_id
        FROM visitante
        WHERE tipo_documento = NEW.tipo_documento
          AND numero_documento = NEW.numero_documento;

        IF v_visitante_id IS NOT NULL THEN
            -- Otorgar 50 XP y evaluar insignias
            PERFORM fn_gamificacion_actualizar_puntos_y_insignias(v_visitante_id, 50);
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_recorrido_completado_xp
    AFTER INSERT ON recorrido
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_recorrido_completado_xp();

-- =====================================================================
-- §3. TRIGGER: Visita a hito completada (+10 XP)
--       Se dispara AFTER INSERT en visita_hito cuando completada = TRUE.
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_trg_visita_hito_completada_xp()
RETURNS TRIGGER AS $$
DECLARE
    v_visitante_id INTEGER;
BEGIN
    -- Solo actuar si la visita se marca como completada
    IF NEW.completada = TRUE THEN
        -- Obtener id_cuenta del visitante
        SELECT id_cuenta INTO v_visitante_id
        FROM visitante
        WHERE tipo_documento = NEW.tipo_documento
          AND numero_documento = NEW.numero_documento;

        IF v_visitante_id IS NOT NULL THEN
            -- Otorgar 10 XP y evaluar insignias
            PERFORM fn_gamificacion_actualizar_puntos_y_insignias(v_visitante_id, 10);
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_visita_hito_completada_xp
    AFTER INSERT ON visita_hito
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_visita_hito_completada_xp();

-- =====================================================================
-- §4. VERIFICACIÓN
-- =====================================================================
SELECT 'Triggers de gamificación creados' AS status;
SELECT trigger_name FROM information_schema.triggers 
WHERE trigger_name IN ('trg_recorrido_completado_xp', 'trg_visita_hito_completada_xp')
ORDER BY trigger_name;

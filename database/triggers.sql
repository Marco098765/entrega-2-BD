-- ============================================================================
-- triggers.sql
-- RutasVenezuela — Automatización de Reglas de Negocio (Disparadores)
-- Autor: Azael Charco (Grupo 7)
-- Requiere: ddl.sql ejecutado previamente. Compatible con PostgreSQL 14-18.
-- Script idempotente (re-ejecutable).
--
-- Reglas automatizadas por Azael Charco:
--   §1. Hitos — Mínimo una categoría por hito y protección del último horario
--       (complementa la regla R-G de libre_acceso excluyente con horarios).
--   §2. Paradas de Transporte — Asociación exclusiva a vías habilitadas,
--       requisito de vía habilitada para paradas activas y paso automático a
--       'en_mantenimiento' ante cierre_total de la vía.
--   §3. Incidencias — Coherencia de estado y progresión temporal en prórrogas.
-- ============================================================================


-- ============================================================================
-- §0. DROP RE-EJECUTABLE (solo objetos definidos en este script)
-- ============================================================================
DROP TRIGGER IF EXISTS trg_hito_requiere_categoria_deferred            ON hito;
DROP TRIGGER IF EXISTS trg_hito_categoria_minimo_una_deferred          ON hito_categoria;
DROP TRIGGER IF EXISTS trg_horario_visita_minimo_uno_deferred          ON horario_visita;
DROP TRIGGER IF EXISTS trg_parada_via_solo_habilitada                  ON parada_via;
DROP TRIGGER IF EXISTS trg_parada_activa_requiere_via_habilitada_def   ON parada_transporte;
DROP TRIGGER IF EXISTS trg_parada_via_delete_mantiene_operativa_def    ON parada_via;
DROP TRIGGER IF EXISTS trg_via_cierre_total_paradas_mantenimiento      ON via;
DROP TRIGGER IF EXISTS trg_incidencia_prorroga_coherencia              ON incidencia_prorroga;

DROP FUNCTION IF EXISTS fn_trg_hito_requiere_categoria_deferred()          CASCADE;
DROP FUNCTION IF EXISTS fn_trg_hito_categoria_minimo_una_deferred()        CASCADE;
DROP FUNCTION IF EXISTS fn_trg_horario_visita_minimo_uno_deferred()        CASCADE;
DROP FUNCTION IF EXISTS fn_trg_parada_via_solo_habilitada()                CASCADE;
DROP FUNCTION IF EXISTS fn_trg_parada_activa_requiere_via_habilitada_def() CASCADE;
DROP FUNCTION IF EXISTS fn_trg_parada_via_delete_mantiene_operativa_def()  CASCADE;
DROP FUNCTION IF EXISTS fn_trg_via_cierre_total_paradas_mantenimiento()    CASCADE;
DROP FUNCTION IF EXISTS fn_trg_incidencia_prorroga_coherencia()            CASCADE;


-- ============================================================================
-- §1. REGLAS DE HITOS: MÍNIMO UNA CATEGORÍA Y PROTECCIÓN DEL ÚLTIMO HORARIO
-- ============================================================================

-- ----------------------------------------------------------------------------
-- §1.1. Todo hito recién creado debe tener al menos una categoría al COMMIT
--       (DEFERRABLE INITIALLY DEFERRED para crear hito + hito_categoria en tx)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_hito_requiere_categoria_deferred()
RETURNS TRIGGER AS $$
BEGIN
    -- Si el hito fue eliminado antes de confirmar la transacción, omitir
    IF NOT EXISTS (
        SELECT 1 FROM hito
        WHERE nombre_hito      = NEW.nombre_hito
          AND nombre_parroquia = NEW.nombre_parroquia
          AND nombre_municipio = NEW.nombre_municipio
          AND nombre_estado    = NEW.nombre_estado
    ) THEN
        RETURN NULL;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM hito_categoria
        WHERE nombre_hito      = NEW.nombre_hito
          AND nombre_parroquia = NEW.nombre_parroquia
          AND nombre_municipio = NEW.nombre_municipio
          AND nombre_estado    = NEW.nombre_estado
    ) THEN
        RAISE EXCEPTION 'El hito "%" (%, %, %) debe pertenecer al menos a una categoría',
            NEW.nombre_hito, NEW.nombre_parroquia, NEW.nombre_municipio, NEW.nombre_estado;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_hito_requiere_categoria_deferred
    AFTER INSERT ON hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_hito_requiere_categoria_deferred();


-- ----------------------------------------------------------------------------
-- §1.2. No se puede eliminar la última categoría de un hito existente
--       (permite ON DELETE CASCADE al borrar el hito y reemplazo dentro de tx)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_hito_categoria_minimo_una_deferred()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM hito
        WHERE nombre_hito      = OLD.nombre_hito
          AND nombre_parroquia = OLD.nombre_parroquia
          AND nombre_municipio = OLD.nombre_municipio
          AND nombre_estado    = OLD.nombre_estado
    ) AND NOT EXISTS (
        SELECT 1 FROM hito_categoria
        WHERE nombre_hito      = OLD.nombre_hito
          AND nombre_parroquia = OLD.nombre_parroquia
          AND nombre_municipio = OLD.nombre_municipio
          AND nombre_estado    = OLD.nombre_estado
    ) THEN
        RAISE EXCEPTION 'No se puede dejar al hito "%" sin categorías asignadas (mínimo 1)',
            OLD.nombre_hito;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_hito_categoria_minimo_una_deferred
    AFTER DELETE ON hito_categoria
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_hito_categoria_minimo_una_deferred();


-- ----------------------------------------------------------------------------
-- §1.3. Complemento R-G: no se puede eliminar el último horario de un hito
--       que permanezca con libre_acceso = FALSE al COMMIT
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_horario_visita_minimo_uno_deferred()
RETURNS TRIGGER AS $$
DECLARE
    v_libre BOOLEAN;
BEGIN
    SELECT libre_acceso INTO v_libre
    FROM hito
    WHERE nombre_hito      = OLD.nombre_hito
      AND nombre_parroquia = OLD.nombre_parroquia
      AND nombre_municipio = OLD.nombre_municipio
      AND nombre_estado    = OLD.nombre_estado;

    -- Si el hito ya no existe (borrado en cascada) o pasó a libre_acceso = TRUE, permitir
    IF NOT FOUND OR v_libre = TRUE THEN
        RETURN NULL;
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM horario_visita
        WHERE nombre_hito      = OLD.nombre_hito
          AND nombre_parroquia = OLD.nombre_parroquia
          AND nombre_municipio = OLD.nombre_municipio
          AND nombre_estado    = OLD.nombre_estado
    ) THEN
        RAISE EXCEPTION 'No se puede eliminar el último horario del hito "%" mientras libre_acceso = FALSE',
            OLD.nombre_hito;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_horario_visita_minimo_uno_deferred
    AFTER DELETE ON horario_visita
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_horario_visita_minimo_uno_deferred();


-- ============================================================================
-- §2. REGLAS DE PARADAS DE TRANSPORTE Y VÍAS HABILITADAS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- §2.1. Una parada solo puede asociarse a una vía habilitada (no cierre_total)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_parada_via_solo_habilitada()
RETURNS TRIGGER AS $$
DECLARE
    v_estado_via VARCHAR(30);
BEGIN
    SELECT estado_operativo INTO v_estado_via
    FROM via
    WHERE nombre_via       = NEW.nombre_via
      AND nombre_municipio = NEW.nombre_municipio
      AND nombre_estado    = NEW.nombre_estado;

    IF v_estado_via = 'cierre_total' THEN
        RAISE EXCEPTION 'No se puede asociar la parada "%" a la vía "%" (%, %) porque presenta cierre_total',
            NEW.cod_terminal, NEW.nombre_via, NEW.nombre_municipio, NEW.nombre_estado;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_parada_via_solo_habilitada
    BEFORE INSERT OR UPDATE ON parada_via
    FOR EACH ROW EXECUTE FUNCTION fn_trg_parada_via_solo_habilitada();


-- ----------------------------------------------------------------------------
-- §2.2. Toda parada en estado 'activa' debe tener al menos una vía habilitada
--       (DEFERRABLE INITIALLY DEFERRED para crear parada + parada_via en tx)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_parada_activa_requiere_via_habilitada_def()
RETURNS TRIGGER AS $$
DECLARE
    v_estado_actual VARCHAR(25);
BEGIN
    SELECT estado_disponibilidad INTO v_estado_actual
    FROM parada_transporte
    WHERE cod_terminal = NEW.cod_terminal;

    IF NOT FOUND OR v_estado_actual <> 'activa' THEN
        RETURN NULL;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM parada_via pv
        JOIN via v
          ON v.nombre_via       = pv.nombre_via
         AND v.nombre_municipio = pv.nombre_municipio
         AND v.nombre_estado    = pv.nombre_estado
        WHERE pv.cod_terminal = NEW.cod_terminal
          AND v.estado_operativo <> 'cierre_total'
    ) THEN
        RAISE EXCEPTION 'La parada "%" en estado activa requiere estar asociada al menos a una vía habilitada',
            NEW.cod_terminal;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_parada_activa_requiere_via_habilitada_def
    AFTER INSERT OR UPDATE ON parada_transporte
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_parada_activa_requiere_via_habilitada_def();


-- ----------------------------------------------------------------------------
-- §2.3. Al desasociar una vía de una parada, si la parada sigue 'activa'
--       debe conservar al menos otra vía habilitada al COMMIT
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_parada_via_delete_mantiene_operativa_def()
RETURNS TRIGGER AS $$
DECLARE
    v_estado_actual VARCHAR(25);
BEGIN
    SELECT estado_disponibilidad INTO v_estado_actual
    FROM parada_transporte
    WHERE cod_terminal = OLD.cod_terminal;

    IF NOT FOUND OR v_estado_actual <> 'activa' THEN
        RETURN NULL;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM parada_via pv
        JOIN via v
          ON v.nombre_via       = pv.nombre_via
         AND v.nombre_municipio = pv.nombre_municipio
         AND v.nombre_estado    = pv.nombre_estado
        WHERE pv.cod_terminal = OLD.cod_terminal
          AND v.estado_operativo <> 'cierre_total'
    ) THEN
        RAISE EXCEPTION 'No se puede desasociar la última vía habilitada de la parada activa "%"',
            OLD.cod_terminal;
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_parada_via_delete_mantiene_operativa_def
    AFTER DELETE ON parada_via
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_parada_via_delete_mantiene_operativa_def();


-- ----------------------------------------------------------------------------
-- §2.4. Si una vía pasa a 'cierre_total', toda parada 'activa' asociada que
--       quede sin otra vía habilitada pasa automáticamente a 'en_mantenimiento'
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_via_cierre_total_paradas_mantenimiento()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE parada_transporte pt
       SET estado_disponibilidad = 'en_mantenimiento'
     WHERE pt.estado_disponibilidad = 'activa'
       AND EXISTS (
           SELECT 1
           FROM parada_via pv
           WHERE pv.cod_terminal     = pt.cod_terminal
             AND pv.nombre_via       = NEW.nombre_via
             AND pv.nombre_municipio = NEW.nombre_municipio
             AND pv.nombre_estado    = NEW.nombre_estado
       )
       AND NOT EXISTS (
           SELECT 1
           FROM parada_via pv2
           JOIN via v2
             ON v2.nombre_via       = pv2.nombre_via
            AND v2.nombre_municipio = pv2.nombre_municipio
            AND v2.nombre_estado    = pv2.nombre_estado
           WHERE pv2.cod_terminal = pt.cod_terminal
             AND v2.estado_operativo <> 'cierre_total'
       );

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_via_cierre_total_paradas_mantenimiento
    AFTER UPDATE OF estado_operativo ON via
    FOR EACH ROW
    WHEN (NEW.estado_operativo = 'cierre_total' AND OLD.estado_operativo IS DISTINCT FROM 'cierre_total')
    EXECUTE FUNCTION fn_trg_via_cierre_total_paradas_mantenimiento();


-- ============================================================================
-- §3. REGLA DE COHERENCIA TEMPORAL EN PRÓRROGAS DE INCIDENCIAS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- §3.1. Toda prórroga debe corresponder a una incidencia abierta, llevar
--       justificación no vacía y extender estrictamente la fecha previa
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_incidencia_prorroga_coherencia()
RETURNS TRIGGER AS $$
DECLARE
    v_estado          VARCHAR(15);
    v_fecha_estimada  DATE;
    v_ultima_prorroga DATE;
BEGIN
    IF NEW.justificacion IS NULL OR length(trim(NEW.justificacion)) = 0 THEN
        RAISE EXCEPTION 'La prórroga de la incidencia % requiere una justificación no vacía',
            NEW.numero_reporte;
    END IF;

    SELECT estado_reporte, fecha_estimada_resolucion
      INTO v_estado, v_fecha_estimada
      FROM incidencia
     WHERE numero_reporte = NEW.numero_reporte;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Incidencia % no encontrada', NEW.numero_reporte;
    END IF;

    IF v_estado NOT IN ('preliminar', 'activo') THEN
        RAISE EXCEPTION 'No se puede registrar prórroga sobre la incidencia % en estado "%"',
            NEW.numero_reporte, v_estado;
    END IF;

    IF NEW.nueva_fecha_resolucion <= v_fecha_estimada THEN
        RAISE EXCEPTION 'La nueva fecha de resolución (%) debe ser posterior a la fecha estimada original (%)',
            NEW.nueva_fecha_resolucion, v_fecha_estimada;
    END IF;

    SELECT MAX(nueva_fecha_resolucion)
      INTO v_ultima_prorroga
      FROM incidencia_prorroga
     WHERE numero_reporte = NEW.numero_reporte
       AND (TG_OP = 'INSERT' OR nueva_fecha_resolucion <> OLD.nueva_fecha_resolucion);

    IF v_ultima_prorroga IS NOT NULL AND NEW.nueva_fecha_resolucion <= v_ultima_prorroga THEN
        RAISE EXCEPTION 'La nueva fecha de prórroga (%) debe ser posterior a la última prórroga registrada (%)',
            NEW.nueva_fecha_resolucion, v_ultima_prorroga;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_incidencia_prorroga_coherencia
    BEFORE INSERT OR UPDATE ON incidencia_prorroga
    FOR EACH ROW EXECUTE FUNCTION fn_trg_incidencia_prorroga_coherencia();


-- ============================================================================
-- §4. CASOS DE VERIFICACIÓN MANUAL (EJECUTAR EN psql / pgAdmin PARA DEFENSA)
-- ============================================================================
-- 1) Hito sin categoría (DEBE FALLAR al hacer COMMIT):
--    BEGIN;
--      SELECT sp_hito_crear('Hito Prueba', 'Catedral', 'Libertador', 'Distrito Capital',
--                           'Prueba', 'disponible', TRUE, 'bueno', 10.506, -66.914, 900);
--    COMMIT;
--
-- 2) Parada activa sin vía habilitada (DEBE FALLAR al hacer COMMIT):
--    BEGIN;
--      INSERT INTO parada_transporte (...) VALUES ('TERM-TEST', ..., 'activa', ...);
--    COMMIT;
--
-- 3) Cierre total de vía con parada activa asociada (DEBE PASAR parada a 'en_mantenimiento'):
--    UPDATE via SET estado_operativo = 'cierre_total'
--    WHERE nombre_via = '<via_prueba>' AND nombre_municipio = '...' AND nombre_estado = '...';
--    SELECT cod_terminal, estado_disponibilidad FROM parada_transporte WHERE cod_terminal = '<term>';
--
-- 4) Prórroga con fecha <= fecha_estimada_resolucion (DEBE FALLAR):
--    SELECT sp_incidencia_prorroga_registrar(1, '2020-01-01', 'Fecha inválida');
-- ============================================================================

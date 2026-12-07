-- =====================================================================
-- RutasVenezuela — 10_integrity_rutas.sql
-- Funciones y triggers de integridad para el módulo Rutas Turísticas.
-- Ejecutar DESPUÉS de 09_schema_rutas.sql.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DROP TRIGGER IF EXISTS trg_ruta_secuencia_pasos ON ruta_paso;
DROP FUNCTION IF EXISTS fn_trg_ruta_secuencia_pasos() CASCADE;


-- =====================================================================
-- §1. FUNCIÓN TRIGGER: validar secuencia de pasos de ruta (RN-02, RN-03)
-- =====================================================================
-- RN-02: Una ruta debe tener al menos 2 pasos (hitos o paradas de transporte).
-- RN-03: La secuencia de paradas es ordenada (nro_orden). No puede haber saltos.
--
-- Es un trigger a nivel de SENTENCIA (FOR EACH STATEMENT) que usa tablas de
-- transición (NEW_TABLE / OLD_TABLE) para poder validar TODAS las filas
-- insertadas/actualizadas de una sola sentencia INSERT multi-fila.
-- Esto permite insertar varios pasos en una misma sentencia y que la
-- validación vea la secuencia completa.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_ruta_secuencia_pasos()
RETURNS TRIGGER AS $$
DECLARE
    v_ruta_id INTEGER;
    v_total_pasos INTEGER;
    v_max_orden INTEGER;
    v_min_orden INTEGER;
BEGIN
    -- Recopilar las rutas afectadas (filas nuevas y previas de un UPDATE)
    FOR v_ruta_id IN
        SELECT DISTINCT ruta_id FROM NEW_TABLE
        UNION
        SELECT DISTINCT ruta_id FROM OLD_TABLE
    LOOP
        -- Contar pasos y verificar continuidad del nro_orden para la ruta
        SELECT COUNT(*), MAX(nro_orden), MIN(nro_orden)
        INTO v_total_pasos, v_max_orden, v_min_orden
        FROM ruta_paso
        WHERE ruta_id = v_ruta_id;

        -- RN-02: al menos 2 pasos
        IF v_total_pasos < 2 THEN
            RAISE EXCEPTION
                'La ruta % debe tener al menos 2 pasos (RN-02). Actualmente tiene %.',
                v_ruta_id, v_total_pasos;
        END IF;

        -- RN-03: no saltos en el orden. El nro_orden debe ser 1..n sin interrupciones.
        -- Es decir: min = 1 y max = cantidad de pasos.
        IF v_max_orden <> v_total_pasos OR v_min_orden <> 1 THEN
            RAISE EXCEPTION
                'La ruta % tiene saltos en nro_orden (RN-03). La secuencia debe ser 1..% sin interrupciones (min=%, max=%).',
                v_ruta_id, v_total_pasos, v_min_orden, v_max_orden;
        END IF;
    END LOOP;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_ruta_secuencia_pasos
    AFTER INSERT OR UPDATE ON ruta_paso
    REFERENCING NEW TABLE AS new_table OLD TABLE AS old_table
    FOR EACH STATEMENT
    EXECUTE FUNCTION fn_trg_ruta_secuencia_pasos();


-- =====================================================================
-- §2. VERIFICACIÓN
-- =====================================================================
SELECT 'Trigger de secuencia de pasos de ruta creado:' AS status;
SELECT tgname, tgtype, tgenabled
FROM pg_trigger
WHERE tgrelid = 'ruta_paso'::regclass AND tgname = 'trg_ruta_secuencia_pasos';

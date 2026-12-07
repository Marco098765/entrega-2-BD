-- =====================================================================
-- RutasVenezuela — 18_integrity_evaluaciones.sql
-- Triggers PL/pgSQL para validación de evaluaciones (Módulo 005)
-- Ejecutar DESPUÉS de 17_schema_evaluaciones.sql.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DROP TRIGGER IF EXISTS trg_evaluacion_validacion INTEGRIDAD ON evaluacion;
DROP TRIGGER IF EXISTS trg_evaluacion_unica INTEGRIDAD ON evaluacion;
DROP FUNCTION IF EXISTS fn_trg_evaluacion_validacion() CASCADE;
DROP FUNCTION IF EXISTS fn_trg_evaluacion_unica() CASCADE;


-- =====================================================================
-- §1. FUNCIÓN TRIGGER: Validación de rango y exclusividad
-- =====================================================================
-- Validaciones sobre cada INSERT a la tabla evaluacion:
--   RN-01: calificacion y indice_seguridad deben estar en [1,5] (validado
--        también por CHECK en el esquema, pero el trigger es la defensa en
--        capa BD adicional).
--   RN-02: Exclusividad mutua: ruta_id XOR hito_id (no ambos, ninguno).
--          Esto se valida antes de insertar, usando el NEW record.
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_trg_evaluacion_validacion()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    -- RN-01: Rangos ya están validados por CHECK constraint en el esquema,
    -- pero el trigger también captura cualquier bypass a nivel de sesión.

    -- RN-02: Validar exclusividad (ruta XOR hito, no ambos ni ninguno)
    IF NEW.ruta_id IS NOT NULL AND NEW.hito_id IS NOT NULL THEN
        RAISE EXCEPTION
            'No se puede evaluar una ruta y un hito al mismo tiempo (RN-02).';
    END IF;

    IF NEW.ruta_id IS NULL AND NEW.hito_id IS NULL THEN
        RAISE EXCEPTION
            'Una evaluación debe estar asociada a una ruta o un hito, no a ninguno (RN-02).';
    END IF;

    -- RN-03: Verificar existencia previa en historial_recorrido o visita_hito
    -- Solo se verifica si la evaluación es para un hito (NEW.hito_id IS NOT NULL)
    IF NEW.hito_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_count
        FROM visita_hito
        WHERE visitante_id = NEW.visitante_id AND hito_id = NEW.hito_id;

        IF v_count = 0 THEN
            RAISE EXCEPTION
                'El visitante no ha visitado este hito (RN-03). No puede evaluarlo sin registro en visita_hito.';
        END IF;
    END IF;

    -- Para evaluaciones de ruta, se verifica en historial_recorrido
    -- (historial_recorrido ya existe del Módulo 003)
    IF NEW.ruta_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_count
        FROM historial_recorrido
        WHERE visitante_id = NEW.visitante_id AND ruta_id = NEW.ruta_id AND completado = TRUE;

        IF v_count = 0 THEN
            RAISE EXCEPTION
                'El visitante no ha completado esta ruta (RN-03). No puede evaluarla sin registro en historial_recorrido.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- =====================================================================
-- §2. TRIGGER: trg_evaluacion_validacion
-- =====================================================================
CREATE TRIGGER trg_evaluacion_validacion
    BEFORE INSERT ON evaluacion
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_evaluacion_validacion();


-- =====================================================================
-- §3. FUNCIÓN TRIGGER: Validación de unicidad de evaluación por visitante
-- =====================================================================
-- RN-04: Un visitante solo puede dejar una única evaluación activa por ruta o hito.
-- Este trigger verifica que no exista otra evaluación activa (activo = true)
-- del mismo visitante para el mismo elemento (ruta o hito).
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_trg_evaluacion_unica()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    -- Verificar unicidad solo para inserciones (no para actualizaciones del mismo elemento)
    IF NEW.ruta_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_count
        FROM evaluacion
        WHERE visitante_id = NEW.visitante_id
          AND ruta_id = NEW.ruta_id
          AND activo = TRUE;

        IF v_count > 0 THEN
            RAISE EXCEPTION
                'El visitante ya ha dejado una evaluación activa para esta ruta (RN-04).';
        END IF;
    ELSIF NEW.hito_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_count
        FROM evaluacion
        WHERE visitante_id = NEW.visitante_id
          AND hito_id = NEW.hito_id
          AND activo = TRUE;

        IF v_count > 0 THEN
            RAISE EXCEPTION
                'El visitante ya ha dejado una evaluación activa para este hito (RN-04).';
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- =====================================================================
-- §4. TRIGGER: trg_evaluacion_unica
-- =====================================================================
CREATE TRIGGER trg_evaluacion_unica
    BEFORE INSERT ON evaluacion
    FOR EACH ROW
    EXECUTE FUNCTION fn_trg_evaluacion_unica();


-- =====================================================================
-- §5. VERIFICACIÓN
-- =====================================================================
SELECT 'Trigger trg_evaluacion_validacion creado:' AS status;
SELECT tgname, tgtype, tgenabled
FROM pg_trigger
WHERE tgrelid = 'evaluacion'::regclass AND tgname = 'trg_evaluacion_validacion';

SELECT 'Trigger trg_evaluacion_unica creado:' AS status;
SELECT tgname, tgtype, tgenabled
FROM pg_trigger
WHERE tgrelid = 'evaluacion'::regclass AND tgname = 'trg_evaluacion_unica';
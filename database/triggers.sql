-- =====================================================================
-- RutasVenezuela — triggers.sql
-- Triggers de negocio (R-E, R-F, R-G, R-H, R-J, R-K,
--                     P1, P1b, P2, P3, canje en horario,
--                     regla 4 cierre inmutable, regla 5 vigencia,
--                     RN-02/RN-03 secuencia de ruta,
--                     gamificación XP automático)
-- Requiere: ddl.sql + constraints.sql + functions.sql
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
-- P1 / P1b / P2 / P3
DROP TRIGGER IF EXISTS trg_visitante_tipo_cuenta           ON visitante;
DROP TRIGGER IF EXISTS trg_guia_tipo_cuenta                ON guia;
DROP TRIGGER IF EXISTS trg_comercio_tipo_cuenta            ON comercio;
DROP TRIGGER IF EXISTS trg_institucion_tipo_cuenta         ON institucion;
DROP TRIGGER IF EXISTS trg_guia_tipo_prestador             ON guia;
DROP TRIGGER IF EXISTS trg_comercio_tipo_prestador         ON comercio;
DROP TRIGGER IF EXISTS trg_incidencia_cuenta_valida        ON incidencia;
DROP TRIGGER IF EXISTS trg_incidencia_estado_preliminar    ON incidencia;

-- R-E
DROP TRIGGER IF EXISTS trg_evaluacion_requiere_visita      ON evaluacion;

-- R-F
DROP TRIGGER IF EXISTS trg_paso_ruta_parada_operativa      ON paso_ruta;

-- R-G
DROP TRIGGER IF EXISTS trg_horario_visita_no_libre_acceso  ON horario_visita;
DROP TRIGGER IF EXISTS trg_hito_libre_acceso_sin_horarios  ON hito;
DROP TRIGGER IF EXISTS trg_hito_requiere_horario_deferred  ON hito;

-- R-K
DROP TRIGGER IF EXISTS trg_cuenta_tiene_subrow             ON cuenta;
DROP TRIGGER IF EXISTS trg_prestador_tiene_subrow          ON prestador;

-- R-J
DROP TRIGGER IF EXISTS trg_via_tiene_tramo_1               ON tramo_via;
DROP TRIGGER IF EXISTS trg_tramo_via_proteger_tramo_1      ON tramo_via;

-- RN-02/RN-03 Secuencia de pasos de ruta
DROP TRIGGER IF EXISTS trg_ruta_secuencia_pasos            ON paso_ruta;

-- Reglas 4, 5 y 9
DROP TRIGGER IF EXISTS trg_validar_canje_credencial        ON credencial_digital;
DROP TRIGGER IF EXISTS trg_incidencia_activa_vigente       ON incidencia;
DROP TRIGGER IF EXISTS trg_incidencia_cierre_inmutable     ON incidencia;

-- Gamificación
DROP TRIGGER IF EXISTS trg_recorrido_completado_xp         ON recorrido;
DROP TRIGGER IF EXISTS trg_visita_hito_completada_xp       ON visita_hito;

-- Funciones de trigger
DROP FUNCTION IF EXISTS fn_trg_validar_subtipo_cuenta()           CASCADE;
DROP FUNCTION IF EXISTS fn_trg_validar_subtipo_prestador()        CASCADE;
DROP FUNCTION IF EXISTS fn_trg_ruta_secuencia_pasos()             CASCADE;
DROP FUNCTION IF EXISTS fn_trg_recorrido_completado_xp()          CASCADE;
DROP FUNCTION IF EXISTS fn_trg_visita_hito_completada_xp()        CASCADE;

-- §0.1: P1 — Subtipos de cuenta coinciden con el discriminador
CREATE OR REPLACE FUNCTION fn_trg_validar_subtipo_cuenta()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo_esperado VARCHAR(15) := TG_ARGV[0];
    v_tipo_real     VARCHAR(15);
BEGIN
    SELECT tipo_miembro INTO v_tipo_real
    FROM cuenta
    WHERE id_cuenta = NEW.id_cuenta;

    IF v_tipo_real IS NULL THEN
        RAISE EXCEPTION 'Cuenta % no existe', NEW.id_cuenta;
    END IF;

    IF v_tipo_real <> v_tipo_esperado THEN
        RAISE EXCEPTION
            'Cuenta % es de tipo %, se esperaba % para la tabla %',
            NEW.id_cuenta, v_tipo_real, v_tipo_esperado, TG_TABLE_NAME;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;
DROP FUNCTION IF EXISTS fn_trg_cuenta_genera_incidencia()         CASCADE;
DROP FUNCTION IF EXISTS fn_trg_incidencia_estado_preliminar()     CASCADE;
DROP FUNCTION IF EXISTS fn_trg_evaluacion_requiere_visita()       CASCADE;
DROP FUNCTION IF EXISTS fn_trg_paso_ruta_parada_operativa()       CASCADE;
DROP FUNCTION IF EXISTS fn_trg_horario_visita_no_libre_acceso()   CASCADE;
DROP FUNCTION IF EXISTS fn_trg_hito_libre_acceso_sin_horarios()   CASCADE;
DROP FUNCTION IF EXISTS fn_trg_hito_requiere_horario_deferred()   CASCADE;
DROP FUNCTION IF EXISTS fn_trg_cuenta_tiene_subrow()              CASCADE;
DROP FUNCTION IF EXISTS fn_trg_prestador_tiene_subrow()           CASCADE;
DROP FUNCTION IF EXISTS fn_trg_via_tiene_tramo_1()                CASCADE;
DROP FUNCTION IF EXISTS fn_trg_tramo_via_proteger_tramo_1()       CASCADE;


-- =====================================================================
-- T-02: Regla RN-05 y RN-06 — Validación de horario de canje
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_trg_validar_canje_credencial()
RETURNS TRIGGER AS $$
DECLARE
    v_dia   VARCHAR(10);
    v_hora  TIME;
    v_libre BOOLEAN;
BEGIN
    -- 1. Verificar que el estado actual sea 'emitido' (RN-06)
    IF NEW.estado = 'canjeado' AND OLD.estado = 'emitido' THEN
        -- Determinar día y hora a validar (usar NOW() si fecha_hora_canje es NULL)
        v_dia := CASE EXTRACT(DOW FROM COALESCE(NEW.fecha_hora_canje, NOW()))::int
            WHEN 0 THEN 'domingo' WHEN 1 THEN 'lunes' WHEN 2 THEN 'martes'
            WHEN 3 THEN 'miercoles' WHEN 4 THEN 'jueves' WHEN 5 THEN 'viernes'
            WHEN 6 THEN 'sabado' END;
        v_hora := COALESCE(NEW.fecha_hora_canje, NOW())::time;

        -- Verificar si es hito con libre_acceso
        IF NEW.hito_id IS NOT NULL THEN
            SELECT libre_acceso INTO v_libre FROM hito
            WHERE nombre_hito = NEW.hito_id;

            IF v_libre THEN
                -- Hito de libre acceso: asignar NOW() y retornar
                NEW.fecha_hora_canje := NOW();
                RETURN NEW;
            END IF;

            -- Validar horario_visita
            IF NOT EXISTS (
                SELECT 1 FROM horario_visita
                WHERE nombre_hito = NEW.hito_id
                  AND dia_semana = v_dia
                  AND v_hora BETWEEN hora_apertura AND hora_cierre
            ) THEN
                RAISE EXCEPTION 'Canje fuera del horario de visita del hito % (dia %, hora %)', NEW.hito_id, v_dia, v_hora;
            END IF;

            -- Asignar fecha_hora_canje después de validar
            NEW.fecha_hora_canje := NOW();
            RETURN NEW;

        ELSIF NEW.rif_comercio IS NOT NULL THEN
            -- Validar horario_comercio
            IF NOT EXISTS (
                SELECT 1 FROM comercio_horario
                WHERE rif = NEW.rif_comercio
                  AND dia_semana = v_dia
                  AND v_hora BETWEEN hora_apertura AND hora_cierre
            ) THEN
                RAISE EXCEPTION 'Canje fuera del horario de atencion del comercio % (dia %, hora %)', NEW.rif_comercio, v_dia, v_hora;
            END IF;
            NEW.fecha_hora_canje := NOW();
            RETURN NEW;
        END IF;
    END IF;

    -- Si el estado no es 'canjeado', asegurar que fecha_hora_canje sea NULL
    IF NEW.estado != 'canjeado' THEN
        NEW.fecha_hora_canje := NULL;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp;

CREATE TRIGGER trg_validar_canje_credencial
    BEFORE INSERT OR UPDATE ON credencial_digital
    FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_canje_credencial();

CREATE TRIGGER trg_visitante_tipo_cuenta
    BEFORE INSERT OR UPDATE OF id_cuenta ON visitante
    FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_subtipo_cuenta('VISITANTE');

CREATE TRIGGER trg_guia_tipo_cuenta
    BEFORE INSERT OR UPDATE OF id_cuenta ON guia
    FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_subtipo_cuenta('GUIA');

CREATE TRIGGER trg_comercio_tipo_cuenta
    BEFORE INSERT OR UPDATE OF id_cuenta ON comercio
    FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_subtipo_cuenta('COMERCIO');

CREATE TRIGGER trg_institucion_tipo_cuenta
    BEFORE INSERT OR UPDATE OF id_cuenta ON institucion
    FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_subtipo_cuenta('INSTITUCION');


-- ---------------------------------------------------------------------
-- §1.2. P1b — El subtipo de prestador debe coincidir con prestador.tipo_miembro
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_validar_subtipo_prestador()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo_esperado VARCHAR(15) := TG_ARGV[0];
    v_tipo_real     VARCHAR(15);
BEGIN
    SELECT tipo_miembro INTO v_tipo_real
    FROM prestador
    WHERE id_prestador = NEW.id_prestador;

    IF v_tipo_real IS NULL THEN
        RAISE EXCEPTION 'Prestador % no existe', NEW.id_prestador;
    END IF;

    IF v_tipo_real <> v_tipo_esperado THEN
        RAISE EXCEPTION
            'Prestador % es de tipo %, se esperaba % para la tabla %',
            NEW.id_prestador, v_tipo_real, v_tipo_esperado, TG_TABLE_NAME;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_guia_tipo_prestador
    BEFORE INSERT OR UPDATE OF id_prestador ON guia
    FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_subtipo_prestador('GUIA');

CREATE TRIGGER trg_comercio_tipo_prestador
    BEFORE INSERT OR UPDATE OF id_prestador ON comercio
    FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_subtipo_prestador('COMERCIO');


-- =====================================================================
-- §2. P2 / P3 / R-H — Validaciones de incidencias
-- =====================================================================

-- ---------------------------------------------------------------------
-- §2.1. P2 — Solo visitante, guía o institución pueden generar incidencias
--            (RF-CRUD-13)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_cuenta_genera_incidencia()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM visitante   WHERE id_cuenta = NEW.id_cuenta_genera
        UNION ALL
        SELECT 1 FROM guia        WHERE id_cuenta = NEW.id_cuenta_genera
        UNION ALL
        SELECT 1 FROM institucion WHERE id_cuenta = NEW.id_cuenta_genera
    ) THEN
        RAISE EXCEPTION
            'Cuenta % no es un usuario reportante válido (visitante, guía o institución)',
            NEW.id_cuenta_genera;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_incidencia_cuenta_valida
    BEFORE INSERT OR UPDATE OF id_cuenta_genera ON incidencia
    FOR EACH ROW EXECUTE FUNCTION fn_trg_cuenta_genera_incidencia();


-- ---------------------------------------------------------------------
-- §2.2. P3 / R-H — Incidencia generada por visitante o guía inicia
--            obligatoriamente en estado 'preliminar'
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_incidencia_estado_preliminar()
RETURNS TRIGGER AS $$
DECLARE
    v_es_regular BOOLEAN;
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM visitante WHERE id_cuenta = NEW.id_cuenta_genera
        UNION ALL
        SELECT 1 FROM guia      WHERE id_cuenta = NEW.id_cuenta_genera
    ) INTO v_es_regular;

    IF v_es_regular AND NEW.estado_reporte <> 'preliminar' THEN
        RAISE EXCEPTION
            'Incidencia generada por visitante o guía debe iniciar en estado preliminar (recibido: %)',
            NEW.estado_reporte;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_incidencia_estado_preliminar
    BEFORE INSERT ON incidencia
    FOR EACH ROW EXECUTE FUNCTION fn_trg_incidencia_estado_preliminar();


-- =====================================================================
-- §3. R-E — Evaluación exige recorrido completado o visita registrada
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_trg_evaluacion_requiere_visita()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.nombre_ruta IS NOT NULL THEN
        IF NOT fn_puede_evaluar_ruta(
            NEW.tipo_documento, NEW.numero_documento,
            NEW.nombre_ruta, NEW.nombre_municipio_ruta, NEW.nombre_estado_ruta
        ) THEN
            RAISE EXCEPTION
                'El visitante %-% debe haber completado la ruta % para poder evaluarla',
                NEW.tipo_documento, NEW.numero_documento, NEW.nombre_ruta;
        END IF;
    ELSE
        IF NOT fn_puede_evaluar_hito(
            NEW.tipo_documento, NEW.numero_documento,
            NEW.nombre_hito, NEW.nombre_parroquia_hito,
            NEW.nombre_municipio_hito, NEW.nombre_estado_hito
        ) THEN
            RAISE EXCEPTION
                'El visitante %-% debe haber visitado el hito % para poder evaluarlo',
                NEW.tipo_documento, NEW.numero_documento, NEW.nombre_hito;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_evaluacion_requiere_visita
    BEFORE INSERT OR UPDATE ON evaluacion
    FOR EACH ROW EXECUTE FUNCTION fn_trg_evaluacion_requiere_visita();


-- =====================================================================
-- §4. R-F — Una parada solo se ofrece si tiene una vía no cerrada
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_trg_paso_ruta_parada_operativa()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.cod_terminal IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1 FROM parada_via pv
            JOIN via v ON v.nombre_via       = pv.nombre_via
                      AND v.nombre_municipio = pv.nombre_municipio
                      AND v.nombre_estado    = pv.nombre_estado
            WHERE pv.cod_terminal = NEW.cod_terminal
              AND v.estado_operativo <> 'cierre_total'
        ) THEN
            RAISE EXCEPTION
                'La parada % no puede incluirse en la ruta: todas sus vías están en cierre_total',
                NEW.cod_terminal;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_paso_ruta_parada_operativa
    BEFORE INSERT OR UPDATE ON paso_ruta
    FOR EACH ROW EXECUTE FUNCTION fn_trg_paso_ruta_parada_operativa();


-- =====================================================================
-- §5. R-G — Libre acceso ⟺ sin horarios (mutuamente excluyentes)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §5.1. No se puede agregar horario a un hito con libre_acceso = TRUE
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_horario_visita_no_libre_acceso()
RETURNS TRIGGER AS $$
DECLARE
    v_libre BOOLEAN;
BEGIN
    SELECT libre_acceso INTO v_libre
    FROM hito
    WHERE nombre_hito      = NEW.nombre_hito
      AND nombre_parroquia = NEW.nombre_parroquia
      AND nombre_municipio = NEW.nombre_municipio
      AND nombre_estado    = NEW.nombre_estado;

    IF v_libre THEN
        RAISE EXCEPTION
            'No se puede agregar horario al hito % porque tiene libre_acceso = TRUE',
            NEW.nombre_hito;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_horario_visita_no_libre_acceso
    BEFORE INSERT OR UPDATE ON horario_visita
    FOR EACH ROW EXECUTE FUNCTION fn_trg_horario_visita_no_libre_acceso();


-- ---------------------------------------------------------------------
-- §5.2. No se puede marcar libre_acceso = TRUE si el hito tiene horarios
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_hito_libre_acceso_sin_horarios()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.libre_acceso = TRUE
       AND (TG_OP = 'INSERT' OR OLD.libre_acceso = FALSE) THEN
        IF EXISTS (
            SELECT 1 FROM horario_visita
            WHERE nombre_hito      = NEW.nombre_hito
              AND nombre_parroquia = NEW.nombre_parroquia
              AND nombre_municipio = NEW.nombre_municipio
              AND nombre_estado    = NEW.nombre_estado
        ) THEN
            RAISE EXCEPTION
                'No se puede marcar el hito % como libre_acceso si tiene horarios definidos',
                NEW.nombre_hito;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_hito_libre_acceso_sin_horarios
    BEFORE INSERT OR UPDATE ON hito
    FOR EACH ROW EXECUTE FUNCTION fn_trg_hito_libre_acceso_sin_horarios();


-- ---------------------------------------------------------------------
-- §5.3. Diferido: todo hito con libre_acceso = FALSE debe tener al menos
--        un horario definido al final de la transacción
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_hito_requiere_horario_deferred()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.libre_acceso = FALSE THEN
        IF NOT EXISTS (
            SELECT 1 FROM horario_visita
            WHERE nombre_hito      = NEW.nombre_hito
              AND nombre_parroquia = NEW.nombre_parroquia
              AND nombre_municipio = NEW.nombre_municipio
              AND nombre_estado    = NEW.nombre_estado
        ) THEN
            RAISE EXCEPTION
                'El hito % con libre_acceso = FALSE requiere al menos un horario definido',
                NEW.nombre_hito;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE CONSTRAINT TRIGGER trg_hito_requiere_horario_deferred
    AFTER INSERT OR UPDATE ON hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_hito_requiere_horario_deferred();


-- =====================================================================
-- §6. R-K — Cuenta y Prestador tienen exactamente UN subtipo
-- =====================================================================

-- ---------------------------------------------------------------------
-- §6.1. Cada cuenta tiene exactamente una fila en su subtipo
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_cuenta_tiene_subrow()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    CASE NEW.tipo_miembro
        WHEN 'VISITANTE'   THEN
            SELECT COUNT(*) INTO v_count FROM visitante   WHERE id_cuenta = NEW.id_cuenta;
        WHEN 'GUIA'        THEN
            SELECT COUNT(*) INTO v_count FROM guia        WHERE id_cuenta = NEW.id_cuenta;
        WHEN 'COMERCIO'    THEN
            SELECT COUNT(*) INTO v_count FROM comercio    WHERE id_cuenta = NEW.id_cuenta;
        WHEN 'INSTITUCION' THEN
            SELECT COUNT(*) INTO v_count FROM institucion WHERE id_cuenta = NEW.id_cuenta;
    END CASE;

    IF v_count <> 1 THEN
        RAISE EXCEPTION
            'Cuenta % de tipo % debe tener exactamente una fila subtipo (encontradas: %)',
            NEW.id_cuenta, NEW.tipo_miembro, v_count;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE CONSTRAINT TRIGGER trg_cuenta_tiene_subrow
    AFTER INSERT OR UPDATE ON cuenta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_cuenta_tiene_subrow();


-- ---------------------------------------------------------------------
-- §6.2. Cada prestador tiene exactamente una fila en su subtipo
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_prestador_tiene_subrow()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    CASE NEW.tipo_miembro
        WHEN 'GUIA'     THEN
            SELECT COUNT(*) INTO v_count FROM guia     WHERE id_prestador = NEW.id_prestador;
        WHEN 'COMERCIO' THEN
            SELECT COUNT(*) INTO v_count FROM comercio WHERE id_prestador = NEW.id_prestador;
    END CASE;

    IF v_count <> 1 THEN
        RAISE EXCEPTION
            'Prestador % de tipo % debe tener exactamente una fila subtipo (encontradas: %)',
            NEW.id_prestador, NEW.tipo_miembro, v_count;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE CONSTRAINT TRIGGER trg_prestador_tiene_subrow
    AFTER INSERT OR UPDATE ON prestador
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_prestador_tiene_subrow();


-- =====================================================================
-- §7. R-J — Toda vía debe tener un tramo nro_tramo = 1
-- =====================================================================

-- ---------------------------------------------------------------------
-- §7.1. Deferred: cualquier tramo insertado/modificado obliga a que la
--        vía afectada tenga tramo 1 (si la vía aún existe)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_via_tiene_tramo_1()
RETURNS TRIGGER AS $$
DECLARE
    v_nombre_via      VARCHAR(150);
    v_municipio_via   VARCHAR(80);
    v_estado_via      VARCHAR(60);
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_nombre_via    := OLD.nombre_via;
        v_municipio_via := OLD.nombre_municipio_via;
        v_estado_via    := OLD.nombre_estado_via;
    ELSE
        v_nombre_via    := NEW.nombre_via;
        v_municipio_via := NEW.nombre_municipio_via;
        v_estado_via    := NEW.nombre_estado_via;
    END IF;

    -- Solo validar si la vía aún existe (puede haberse eliminado en cascada)
    IF NOT EXISTS (
        SELECT 1 FROM via
        WHERE nombre_via       = v_nombre_via
          AND nombre_municipio = v_municipio_via
          AND nombre_estado    = v_estado_via
    ) THEN
        RETURN COALESCE(NEW, OLD);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM tramo_via
        WHERE nombre_via           = v_nombre_via
          AND nombre_municipio_via = v_municipio_via
          AND nombre_estado_via    = v_estado_via
          AND nro_tramo = 1
    ) THEN
        RAISE EXCEPTION
            'La vía % debe tener un tramo con nro_tramo = 1', v_nombre_via;
    END IF;

    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE CONSTRAINT TRIGGER trg_via_tiene_tramo_1
    AFTER INSERT OR UPDATE OR DELETE ON tramo_via
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_via_tiene_tramo_1();


-- ---------------------------------------------------------------------
-- §7.2. Protección del tramo 1 contra DELETE (mensaje claro y temprano)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_tramo_via_proteger_tramo_1()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.nro_tramo = 1 AND EXISTS (
        SELECT 1 FROM tramo_via
        WHERE nombre_via           = OLD.nombre_via
          AND nombre_municipio_via = OLD.nombre_municipio_via
          AND nombre_estado_via    = OLD.nombre_estado_via
          AND nro_tramo <> 1
    ) THEN
        RAISE EXCEPTION
            'No se puede eliminar el tramo 1 de la vía % porque tiene otros tramos',
            OLD.nombre_via;
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_tramo_via_proteger_tramo_1
    BEFORE DELETE ON tramo_via
    FOR EACH ROW EXECUTE FUNCTION fn_trg_tramo_via_proteger_tramo_1();


-- =====================================================================
-- §9. Regla 5 — Incidencia 'activo' requiere fecha vigente o prórroga
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_trg_incidencia_activa_vigente()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.estado_reporte = 'activo' THEN
        IF NEW.fecha_estimada_resolucion < CURRENT_DATE
           AND NOT EXISTS (
               SELECT 1 FROM incidencia_prorroga
               WHERE numero_reporte = NEW.numero_reporte
                 AND nueva_fecha_resolucion >= CURRENT_DATE
           ) THEN
            RAISE EXCEPTION
                'Incidencia % activa tiene fecha estimada vencida sin prórroga vigente',
                NEW.numero_reporte;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_incidencia_activa_vigente
    BEFORE INSERT OR UPDATE ON incidencia
    FOR EACH ROW EXECUTE FUNCTION fn_trg_incidencia_activa_vigente();


-- =====================================================================
-- §10. Regla 4 — Cierre único e inmutable por institución
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_trg_incidencia_cierre_inmutable()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF OLD.rif_institucion_confirma IS NOT NULL
           AND NEW.rif_institucion_confirma IS DISTINCT FROM OLD.rif_institucion_confirma THEN
            RAISE EXCEPTION
                'No se puede cambiar la institución que confirmó la incidencia %',
                OLD.numero_reporte;
        END IF;
        IF OLD.fecha_hora_confirmacion IS NOT NULL
           AND NEW.fecha_hora_confirmacion IS DISTINCT FROM OLD.fecha_hora_confirmacion THEN
            RAISE EXCEPTION
                'No se puede cambiar la fecha de confirmación de la incidencia %',
                OLD.numero_reporte;
        END IF;
        IF OLD.rif_institucion_cierra IS NOT NULL
           AND NEW.rif_institucion_cierra IS DISTINCT FROM OLD.rif_institucion_cierra THEN
            RAISE EXCEPTION
                'No se puede cambiar la institución que cerró la incidencia %',
                OLD.numero_reporte;
        END IF;
        IF OLD.fecha_hora_cierre IS NOT NULL
           AND NEW.fecha_hora_cierre IS DISTINCT FROM OLD.fecha_hora_cierre THEN
            RAISE EXCEPTION
                'No se puede cambiar la fecha de cierre de la incidencia %',
                OLD.numero_reporte;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_incidencia_cierre_inmutable
    BEFORE UPDATE ON incidencia
    FOR EACH ROW EXECUTE FUNCTION fn_trg_incidencia_cierre_inmutable();


-- =====================================================================
-- §12. RN-02/RN-03 — Secuencia de pasos de ruta
--        RN-02: Una ruta debe tener al menos 2 pasos.
--        RN-03: La secuencia nro_orden debe ser 1..n sin saltos.
--        Trigger a nivel de SENTENCIA (FOR EACH STATEMENT) con
--        tablas de transición para validar multi-fila.
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_trg_ruta_secuencia_pasos()
RETURNS TRIGGER AS $$
DECLARE
    v_ruta_nombre        VARCHAR(150);
    v_ruta_municipio     VARCHAR(80);
    v_ruta_estado        VARCHAR(60);
    v_total_pasos        INTEGER;
    v_max_orden          INTEGER;
    v_min_orden          INTEGER;
    v_has_old_table      BOOLEAN := FALSE;
    v_sql                TEXT;
BEGIN
    -- Check if OLD_TABLE is available (only for UPDATE trigger)
    BEGIN
        PERFORM 1 FROM old_table LIMIT 1;
        v_has_old_table := TRUE;
    EXCEPTION WHEN undefined_table THEN
        v_has_old_table := FALSE;
    END;

    -- Recopilar las rutas afectadas (filas nuevas y previas de un UPDATE)
    -- Usar SQL dinámico porque old_table solo existe en UPDATE
    v_sql := 'SELECT DISTINCT nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta FROM new_table';
    IF v_has_old_table THEN
        v_sql := v_sql || ' UNION SELECT DISTINCT nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta FROM old_table';
    END IF;

    FOR v_ruta_nombre, v_ruta_municipio, v_ruta_estado IN EXECUTE v_sql
    LOOP
        -- Contar pasos y verificar continuidad del nro_orden para la ruta
        SELECT COUNT(*), MAX(nro_orden), MIN(nro_orden)
        INTO v_total_pasos, v_max_orden, v_min_orden
        FROM paso_ruta
        WHERE nombre_ruta = v_ruta_nombre
          AND nombre_municipio_ruta = v_ruta_municipio
          AND nombre_estado_ruta = v_ruta_estado;

        -- RN-02: al menos 2 pasos
        IF v_total_pasos < 2 THEN
            RAISE EXCEPTION
                'La ruta % debe tener al menos 2 pasos (RN-02). Actualmente tiene %.',
                v_ruta_nombre, v_total_pasos;
        END IF;

        -- RN-03: no saltos en el orden. El nro_orden debe ser 1..n sin interrupciones.
        IF v_max_orden <> v_total_pasos OR v_min_orden <> 1 THEN
            RAISE EXCEPTION
                'La ruta % tiene saltos en nro_orden (RN-03). La secuencia debe ser 1..% sin interrupciones (min=%, max=%).',
                v_ruta_nombre, v_total_pasos, v_min_orden, v_max_orden;
        END IF;
    END LOOP;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_ruta_secuencia_pasos_insert
    AFTER INSERT ON paso_ruta
    REFERENCING NEW TABLE AS new_table
    FOR EACH STATEMENT
    EXECUTE FUNCTION fn_trg_ruta_secuencia_pasos();

CREATE TRIGGER trg_ruta_secuencia_pasos_update
    AFTER UPDATE ON paso_ruta
    REFERENCING NEW TABLE AS new_table OLD TABLE AS old_table
    FOR EACH STATEMENT
    EXECUTE FUNCTION fn_trg_ruta_secuencia_pasos();


-- =====================================================================
-- §13. GAMIFICACIÓN — XP automático por recorrido y visita completados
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
-- §14. VERIFICACIÓN
-- =====================================================================
SELECT
    trigger_name,
    event_object_table AS tabla,
    action_timing      AS momento,
    event_manipulation AS evento,
    CASE
        WHEN action_timing = 'AFTER'
         AND action_orientation = 'ROW' THEN 'INMEDIATO'
        WHEN action_timing = 'AFTER'
         AND action_orientation = 'STATEMENT' THEN 'DEFERRED'
        ELSE 'BEFORE'
    END AS timing
FROM information_schema.triggers
WHERE trigger_schema = 'public'
  AND trigger_name LIKE 'trg_%'
ORDER BY event_object_table, trigger_name;


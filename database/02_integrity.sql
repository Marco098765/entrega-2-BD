-- =====================================================================
-- RutasVenezuela — 02_integrity.sql
-- Funciones y triggers de integridad para el módulo Hitos.
-- Ejecutar DESPUÉS de ddl.sql y constraints.sql.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DROP FUNCTION IF EXISTS calcular_distancia_haversine(NUMERIC, NUMERIC, NUMERIC, NUMERIC) CASCADE;
DROP TRIGGER IF EXISTS trg_validar_categorias ON hito;
DROP FUNCTION IF EXISTS fn_trg_validar_categorias() CASCADE;
DROP TRIGGER IF EXISTS trg_horario_visita_no_libre_acceso ON horario_visita;
DROP FUNCTION IF EXISTS fn_trg_horario_visita_no_libre_acceso() CASCADE;
DROP TRIGGER IF EXISTS trg_hito_libre_acceso_sin_horarios ON hito;
DROP FUNCTION IF EXISTS fn_trg_hito_libre_acceso_sin_horarios() CASCADE;
DROP TRIGGER IF EXISTS trg_hito_requiere_horario_deferred ON hito;
DROP FUNCTION IF EXISTS fn_trg_hito_requiere_horario_deferred() CASCADE;

-- =====================================================================
-- §1. FUNCIÓN HAVERSINE
-- =====================================================================

-- ---------------------------------------------------------------------
-- §1.1. calcular_distancia_haversine
--       Calcula la distancia en metros entre dos puntos geográficos
--       usando la fórmula de Haversine (WGS-84, radio terrestre 6371 km).
--       Parámetros: lat1, lon1, lat2, lon2 (grados decimales).
--       Retorna: distancia en metros (NUMERIC).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION calcular_distancia_haversine(
    p_lat1 NUMERIC, p_lon1 NUMERIC,
    p_lat2 NUMERIC, p_lon2 NUMERIC
) RETURNS NUMERIC AS $$
DECLARE
    v_radio CONSTANT NUMERIC := 6371000;   -- radio terrestre en metros
    v_lat1r NUMERIC := radians(p_lat1);
    v_lat2r NUMERIC := radians(p_lat2);
    v_dlat  NUMERIC := radians(p_lat2 - p_lat1);
    v_dlon  NUMERIC := radians(p_lon2 - p_lon1);
    v_a     NUMERIC;
BEGIN
    -- Validar rangos de coordenadas
    IF p_lat1 < -90 OR p_lat1 > 90 OR p_lat2 < -90 OR p_lat2 > 90 THEN
        RAISE EXCEPTION 'Latitud fuera de rango válido [-90, 90]: %, %', p_lat1, p_lat2;
    END IF;
    IF p_lon1 < -180 OR p_lon1 > 180 OR p_lon2 < -180 OR p_lon2 > 180 THEN
        RAISE EXCEPTION 'Longitud fuera de rango válido [-180, 180]: %, %', p_lat1, p_lon2;
    END IF;

    v_a := power(sin(v_dlat / 2), 2)
         + cos(v_lat1r) * cos(v_lat2r) * power(sin(v_dlon / 2), 2);
    RETURN v_radio * 2 * asin(sqrt(v_a));
END;
$$ LANGUAGE plpgsql IMMUTABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;

-- ---------------------------------------------------------------------
-- §1.2. fn_haversine_distancia_m
--       Alias/función compatibilidad para roles de consulta.
--       Se crea aquí para asegurar que esté disponible después de
--       ejecutar 02_integrity.sql, antes de que 03_security.sql
--      intente conceder privilegios sobre ella.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_haversine_distancia_m(
    p_lat1 NUMERIC, p_lon1 NUMERIC,
    p_lat2 NUMERIC, p_lon2 NUMERIC
) RETURNS NUMERIC AS $$
BEGIN
    RETURN calcular_distancia_haversine(p_lat1, p_lon1, p_lat2, p_lon2);
END;
$$ LANGUAGE plpgsql IMMUTABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;

-- =====================================================================
-- §2. TRIGGERS DE INTEGRIDAD (RN-05, RN-07)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §2.1. RN-05: Todo hito debe tener al menos una categoría activa.
--       Trigger: trg_validar_categorias
--       Se ejecuta AFTER INSERT OR UPDATE ON hito_categoria (deferred)
--       y AFTER DELETE ON hito_categoria (deferred)
--       para verificar que el hito quede con >= 1 categoría.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_validar_categorias()
RETURNS TRIGGER AS $$
DECLARE
    v_hito_nombre VARCHAR(150);
    v_hito_parroquia VARCHAR(80);
    v_hito_municipio VARCHAR(80);
    v_hito_estado VARCHAR(60);
    v_count INTEGER;
BEGIN
    -- Determinar el hito afectado según la operación
    IF TG_OP = 'DELETE' THEN
        v_hito_nombre := OLD.nombre_hito;
        v_hito_parroquia := OLD.nombre_parroquia;
        v_hito_municipio := OLD.nombre_municipio;
        v_hito_estado := OLD.nombre_estado;
    ELSE
        v_hito_nombre := NEW.nombre_hito;
        v_hito_parroquia := NEW.nombre_parroquia;
        v_hito_municipio := NEW.nombre_municipio;
        v_hito_estado := NEW.nombre_estado;
    END IF;

    -- Contar categorías activas del hito
    SELECT COUNT(*) INTO v_count
    FROM hito_categoria
    WHERE nombre_hito = v_hito_nombre
      AND nombre_parroquia = v_hito_parroquia
      AND nombre_municipio = v_hito_municipio
      AND nombre_estado = v_hito_estado;

    IF v_count = 0 THEN
        RAISE EXCEPTION
            'El hito % debe tener al menos una categoría asignada (RN-05)',
            v_hito_nombre;
    END IF;

    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

-- Trigger deferred para permitir transacciones multi-sentencia
CREATE CONSTRAINT TRIGGER trg_validar_categorias
    AFTER INSERT OR UPDATE OR DELETE ON hito_categoria
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_validar_categorias();

-- ---------------------------------------------------------------------
-- §2.2. RN-07: libre_acceso y horarios son mutuamente excluyentes.
--       2.2.1 No se puede agregar horario a hito con libre_acceso = TRUE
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
            'No se puede agregar horario al hito % porque tiene libre_acceso = TRUE (RN-07)',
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
-- §2.3. RN-07: No se puede marcar libre_acceso = TRUE si el hito tiene horarios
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
                'No se puede marcar el hito % como libre_acceso si tiene horarios definidos (RN-07)',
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
-- §2.4. RN-07: Diferido - todo hito con libre_acceso = FALSE debe tener
--       al menos un horario definido al final de la transacción
--       También asegura que al marcar libre_acceso = TRUE, si hay horarios
--       definidos, se rechaza el cambio (validado por el trigger diferido
--       que lee el estado actual de NEW al commit).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_hito_requiere_horario_deferred()
RETURNS TRIGGER AS $$
BEGIN
    -- Caso especial: transición de FALSE a TRUE con horarios existentes
    -- Esto atrapa el UPDATE que intenta poner libre_acceso=TRUE cuando ya hay horarios
    IF OLD.libre_acceso = FALSE AND NEW.libre_acceso = TRUE THEN
        IF EXISTS (
            SELECT 1 FROM horario_visita
            WHERE nombre_hito      = NEW.nombre_hito
              AND nombre_parroquia = NEW.nombre_parroquia
              AND nombre_municipio = NEW.nombre_municipio
              AND nombre_estado    = NEW.nombre_estado
        ) THEN
            RAISE EXCEPTION
                'El hito % no puede tener libre_acceso = TRUE si tiene horarios definidos (RN-07)',
                NEW.nombre_hito;
        END IF;
    END IF;

    -- Si al final de la transacción queda libre_acceso = FALSE, exigir horario
    IF NEW.libre_acceso = FALSE THEN
        IF NOT EXISTS (
            SELECT 1 FROM horario_visita
            WHERE nombre_hito      = NEW.nombre_hito
              AND nombre_parroquia = NEW.nombre_parroquia
              AND nombre_municipio = NEW.nombre_municipio
              AND nombre_estado    = NEW.nombre_estado
        ) THEN
            RAISE EXCEPTION
                'El hito % con libre_acceso = FALSE requiere al menos un horario definido (RN-07)',
                NEW.nombre_hito;
        END IF;
    END IF;

    -- Si al final de la transacción queda libre_acceso = TRUE, asegurar que no hay horarios
    IF NEW.libre_acceso = TRUE THEN
        IF EXISTS (
            SELECT 1 FROM horario_visita
            WHERE nombre_hito      = NEW.nombre_hito
              AND nombre_parroquia = NEW.nombre_parroquia
              AND nombre_municipio = NEW.nombre_municipio
              AND nombre_estado    = NEW.nombre_estado
        ) THEN
            RAISE EXCEPTION
                'El hito % con libre_acceso = TRUE no puede tener horarios definidos (RN-07)',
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
-- §3. VERIFICACIÓN
-- =====================================================================
SELECT 'Función calcular_distancia_haversine creada' AS status;
SELECT proname FROM pg_proc WHERE proname = 'calcular_distancia_haversine';
SELECT trigger_name FROM information_schema.triggers 
WHERE trigger_name IN ('trg_validar_categorias', 'trg_horario_visita_no_libre_acceso', 'trg_hito_libre_acceso_sin_horarios', 'trg_hito_requiere_horario_deferred')
ORDER BY trigger_name;

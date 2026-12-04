-- ============================================================================
-- functions.sql
-- Funciones.
-- Aquí van: CREATE FUNCTION ... (cálculos, validaciones, etc. reutilizables).
-- ============================================================================

-- =====================================================================
-- RutasVenezuela — Fase 2 — Funciones y Triggers de Negocio
-- Requiere: DDL v5 ya ejecutado (49 tablas + triggers de validación)
-- =====================================================================


-- =====================================================================
-- §0. DROP re-ejecutable (funciones y triggers de esta fase)
-- =====================================================================
DROP TRIGGER IF EXISTS trg_evaluacion_requiere_visita ON evaluacion;
DROP TRIGGER IF EXISTS trg_paso_ruta_parada_operativa ON paso_ruta;
DROP TRIGGER IF EXISTS trg_horario_visita_no_libre_acceso ON horario_visita;
DROP TRIGGER IF EXISTS trg_hito_libre_acceso_sin_horarios ON hito;
DROP TRIGGER IF EXISTS trg_hito_requiere_horario_deferred ON hito;
DROP TRIGGER IF EXISTS trg_cuenta_tiene_subrow ON cuenta;
DROP TRIGGER IF EXISTS trg_prestador_tiene_subrow ON prestador;
DROP TRIGGER IF EXISTS trg_via_tiene_tramo_1 ON tramo_via;
DROP TRIGGER IF EXISTS trg_tramo_via_proteger_tramo_1 ON tramo_via;
DROP TRIGGER IF EXISTS trg_credencial_canje_horario ON credencial_digital;
DROP TRIGGER IF EXISTS trg_incidencia_activa_vigente ON incidencia;
DROP TRIGGER IF EXISTS trg_incidencia_cierre_inmutable ON incidencia;

DROP FUNCTION IF EXISTS fn_haversine_distancia_m CASCADE;
DROP FUNCTION IF EXISTS fn_eta_ruta_hito CASCADE;
DROP FUNCTION IF EXISTS fn_promedio_calificacion_ruta CASCADE;
DROP FUNCTION IF EXISTS fn_promedio_calificacion_hito CASCADE;
DROP FUNCTION IF EXISTS fn_indice_seguridad_promedio_ruta CASCADE;
DROP FUNCTION IF EXISTS fn_indice_seguridad_promedio_hito CASCADE;
DROP FUNCTION IF EXISTS fn_verificar_credencial CASCADE;
DROP FUNCTION IF EXISTS fn_puede_evaluar_ruta CASCADE;
DROP FUNCTION IF EXISTS fn_puede_evaluar_hito CASCADE;
DROP FUNCTION IF EXISTS fn_anclajes_ra_cercanos CASCADE;
DROP FUNCTION IF EXISTS fn_reporte_afluencia_parroquia CASCADE;
DROP FUNCTION IF EXISTS fn_reporte_incidencias_por_severidad CASCADE;
DROP FUNCTION IF EXISTS fn_reporte_calidad_ruta CASCADE;
DROP FUNCTION IF EXISTS fn_reporte_calidad_hito CASCADE;
DROP FUNCTION IF EXISTS fn_contar_incidencias_activas_vencidas CASCADE;
DROP FUNCTION IF EXISTS fn_trg_evaluacion_requiere_visita CASCADE;
DROP FUNCTION IF EXISTS fn_trg_paso_ruta_parada_operativa CASCADE;
DROP FUNCTION IF EXISTS fn_trg_horario_visita_no_libre_acceso CASCADE;
DROP FUNCTION IF EXISTS fn_trg_hito_libre_acceso_sin_horarios CASCADE;
DROP FUNCTION IF EXISTS fn_trg_hito_requiere_horario_deferred CASCADE;
DROP FUNCTION IF EXISTS fn_trg_cuenta_tiene_subrow CASCADE;
DROP FUNCTION IF EXISTS fn_trg_prestador_tiene_subrow CASCADE;
DROP FUNCTION IF EXISTS fn_trg_via_tiene_tramo_1 CASCADE;
DROP FUNCTION IF EXISTS fn_trg_tramo_via_proteger_tramo_1 CASCADE;
DROP FUNCTION IF EXISTS fn_trg_credencial_canje_horario CASCADE;
DROP FUNCTION IF EXISTS fn_trg_incidencia_activa_vigente CASCADE;
DROP FUNCTION IF EXISTS fn_trg_incidencia_cierre_inmutable CASCADE;


-- =====================================================================
-- §1. FUNCIONES UTILITARIAS
-- =====================================================================

-- ---------------------------------------------------------------------
-- §1.1. Distancia haversine en metros entre dos coordenadas
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_haversine_distancia_m(
    p_lat1 NUMERIC, p_lon1 NUMERIC,
    p_lat2 NUMERIC, p_lon2 NUMERIC
) RETURNS NUMERIC AS $$
DECLARE
    v_radio CONSTANT NUMERIC := 6371000;    -- radio terrestre en metros
    v_lat1r NUMERIC := radians(p_lat1);
    v_lat2r NUMERIC := radians(p_lat2);
    v_dlat  NUMERIC := radians(p_lat2 - p_lat1);
    v_dlon  NUMERIC := radians(p_lon2 - p_lon1);
    v_a NUMERIC;
BEGIN
    v_a := power(sin(v_dlat / 2), 2)
         + cos(v_lat1r) * cos(v_lat2r) * power(sin(v_dlon / 2), 2);
    RETURN v_radio * 2 * asin(sqrt(v_a));
END;
$$ LANGUAGE plpgsql IMMUTABLE;


-- ---------------------------------------------------------------------
-- §1.2. ETA (minutos) desde el inicio de la ruta hasta un hito
--       Suma los tiempos estimados de los pasos hasta el hito,
--       excluyendo pasos cuyos tramos estén todos en cierre_total.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_eta_ruta_hito(
    p_nombre_ruta      VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_nombre_hito      VARCHAR,
    p_parroquia_hito   VARCHAR,
    p_municipio_hito   VARCHAR,
    p_estado_hito      VARCHAR
) RETURNS NUMERIC AS $$
DECLARE
    v_orden_hito INTEGER;
    v_eta        NUMERIC;
BEGIN
    SELECT MIN(nro_orden) INTO v_orden_hito
    FROM paso_ruta
    WHERE nombre_ruta           = p_nombre_ruta
      AND nombre_municipio_ruta = p_nombre_municipio
      AND nombre_estado_ruta    = p_nombre_estado
      AND nombre_hito           = p_nombre_hito
      AND nombre_parroquia_hito = p_parroquia_hito
      AND nombre_municipio_hito = p_municipio_hito
      AND nombre_estado_hito    = p_estado_hito;

    IF v_orden_hito IS NULL THEN
        RETURN NULL;  -- el hito no pertenece a esta ruta
    END IF;

    SELECT COALESCE(SUM(pr.tiempo_estimado_min), 0) INTO v_eta
    FROM paso_ruta pr
    WHERE pr.nombre_ruta           = p_nombre_ruta
      AND pr.nombre_municipio_ruta = p_nombre_municipio
      AND pr.nombre_estado_ruta    = p_nombre_estado
      AND pr.nro_orden <= v_orden_hito
      AND NOT (
          -- excluir pasos cuyos TODOS sus tramos están cerrados
          EXISTS (
              SELECT 1 FROM paso_ruta_tramo prt
              WHERE prt.nombre_ruta           = pr.nombre_ruta
                AND prt.nombre_municipio_ruta = pr.nombre_municipio_ruta
                AND prt.nombre_estado_ruta    = pr.nombre_estado_ruta
                AND prt.nro_orden             = pr.nro_orden
          )
          AND NOT EXISTS (
              SELECT 1 FROM paso_ruta_tramo prt
              JOIN via v ON v.nombre_via       = prt.nombre_via
                        AND v.nombre_municipio = prt.nombre_municipio_via
                        AND v.nombre_estado    = prt.nombre_estado_via
              WHERE prt.nombre_ruta           = pr.nombre_ruta
                AND prt.nombre_municipio_ruta = pr.nombre_municipio_ruta
                AND prt.nombre_estado_ruta    = pr.nombre_estado_ruta
                AND prt.nro_orden             = pr.nro_orden
                AND v.estado_operativo <> 'cierre_total'
          )
      );

    RETURN v_eta;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §1.3. Promedios de calificación y seguridad por ruta / hito
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_promedio_calificacion_ruta(
    p_nombre_ruta VARCHAR, p_nombre_municipio VARCHAR, p_nombre_estado VARCHAR
) RETURNS NUMERIC AS $$
    SELECT COALESCE(ROUND(AVG(calificacion)::NUMERIC, 2), 0)
    FROM evaluacion
    WHERE nombre_ruta = p_nombre_ruta
      AND nombre_municipio_ruta = p_nombre_municipio
      AND nombre_estado_ruta = p_nombre_estado;
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_promedio_calificacion_hito(
    p_nombre_hito VARCHAR, p_parroquia VARCHAR, p_municipio VARCHAR, p_estado VARCHAR
) RETURNS NUMERIC AS $$
    SELECT COALESCE(ROUND(AVG(calificacion)::NUMERIC, 2), 0)
    FROM evaluacion
    WHERE nombre_hito = p_nombre_hito
      AND nombre_parroquia_hito = p_parroquia
      AND nombre_municipio_hito = p_municipio
      AND nombre_estado_hito = p_estado;
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_indice_seguridad_promedio_ruta(
    p_nombre_ruta VARCHAR, p_nombre_municipio VARCHAR, p_nombre_estado VARCHAR
) RETURNS NUMERIC AS $$
    SELECT COALESCE(ROUND(AVG(indice_seguridad)::NUMERIC, 2), 0)
    FROM evaluacion
    WHERE nombre_ruta = p_nombre_ruta
      AND nombre_municipio_ruta = p_nombre_municipio
      AND nombre_estado_ruta = p_nombre_estado;
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_indice_seguridad_promedio_hito(
    p_nombre_hito VARCHAR, p_parroquia VARCHAR, p_municipio VARCHAR, p_estado VARCHAR
) RETURNS NUMERIC AS $$
    SELECT COALESCE(ROUND(AVG(indice_seguridad)::NUMERIC, 2), 0)
    FROM evaluacion
    WHERE nombre_hito = p_nombre_hito
      AND nombre_parroquia_hito = p_parroquia
      AND nombre_municipio_hito = p_municipio
      AND nombre_estado_hito = p_estado;
$$ LANGUAGE sql STABLE;


-- ---------------------------------------------------------------------
-- §1.4. Validación de credencial (consulta de negocio)
--       Devuelve (es_valida, motivo) para un código dado
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_verificar_credencial(
    p_codigo  VARCHAR,
    p_momento TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) RETURNS TABLE(es_valida BOOLEAN, motivo TEXT) AS $$
DECLARE
    v_cred   credencial_digital%ROWTYPE;
    v_dia    VARCHAR(10);
    v_hora   TIME;
    v_libre  BOOLEAN;
    v_en_horario BOOLEAN := FALSE;
BEGIN
    SELECT * INTO v_cred FROM credencial_digital WHERE codigo_verificacion = p_codigo;
    IF NOT FOUND THEN
        RETURN QUERY SELECT FALSE, 'Credencial no encontrada'::TEXT;
        RETURN;
    END IF;

    IF v_cred.estado_pase <> 'emitido' THEN
        RETURN QUERY SELECT FALSE,
            ('Credencial no está en estado emitido: ' || v_cred.estado_pase)::TEXT;
        RETURN;
    END IF;

    IF v_cred.fecha_hora_visita::date <> p_momento::date THEN
        RETURN QUERY SELECT FALSE,
            'La fecha de visita programada no coincide con la fecha de consulta'::TEXT;
        RETURN;
    END IF;

    v_dia := CASE EXTRACT(DOW FROM v_cred.fecha_hora_visita)::int
        WHEN 0 THEN 'domingo' WHEN 1 THEN 'lunes'    WHEN 2 THEN 'martes'
        WHEN 3 THEN 'miercoles' WHEN 4 THEN 'jueves' WHEN 5 THEN 'viernes'
        WHEN 6 THEN 'sabado' END;
    v_hora := v_cred.fecha_hora_visita::time;

    IF v_cred.nombre_hito IS NOT NULL THEN
        SELECT libre_acceso INTO v_libre FROM hito
        WHERE nombre_hito      = v_cred.nombre_hito
          AND nombre_parroquia = v_cred.nombre_parroquia
          AND nombre_municipio = v_cred.nombre_municipio
          AND nombre_estado    = v_cred.nombre_estado;

        IF v_libre THEN
            RETURN QUERY SELECT TRUE, 'Credencial válida (hito de libre acceso)'::TEXT;
            RETURN;
        END IF;

        SELECT EXISTS(
            SELECT 1 FROM horario_visita
            WHERE nombre_hito      = v_cred.nombre_hito
              AND nombre_parroquia = v_cred.nombre_parroquia
              AND nombre_municipio = v_cred.nombre_municipio
              AND nombre_estado    = v_cred.nombre_estado
              AND dia_semana       = v_dia
              AND v_hora BETWEEN hora_apertura AND hora_cierre
        ) INTO v_en_horario;

    ELSIF v_cred.rif_comercio IS NOT NULL THEN
        SELECT EXISTS(
            SELECT 1 FROM comercio_horario
            WHERE rif = v_cred.rif_comercio
              AND dia_semana = v_dia
              AND v_hora BETWEEN hora_apertura AND hora_cierre
        ) INTO v_en_horario;
    END IF;

    IF NOT v_en_horario THEN
        RETURN QUERY SELECT FALSE,
            'La visita programada está fuera del horario operativo'::TEXT;
        RETURN;
    END IF;

    RETURN QUERY SELECT TRUE, 'Credencial válida'::TEXT;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §1.5. ¿Puede un visitante evaluar una ruta / un hito?
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_puede_evaluar_ruta(
    p_tipo_doc VARCHAR, p_num_doc VARCHAR,
    p_nombre_ruta VARCHAR, p_municipio VARCHAR, p_estado VARCHAR
) RETURNS BOOLEAN AS $$
    SELECT EXISTS(
        SELECT 1 FROM recorrido
        WHERE tipo_documento   = p_tipo_doc
          AND numero_documento = p_num_doc
          AND nombre_ruta      = p_nombre_ruta
          AND nombre_municipio = p_municipio
          AND nombre_estado    = p_estado
          AND completado       = TRUE
    );
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION fn_puede_evaluar_hito(
    p_tipo_doc VARCHAR, p_num_doc VARCHAR,
    p_nombre_hito VARCHAR, p_parroquia VARCHAR,
    p_municipio VARCHAR, p_estado VARCHAR
) RETURNS BOOLEAN AS $$
    SELECT EXISTS(
        SELECT 1 FROM visita_hito
        WHERE tipo_documento   = p_tipo_doc
          AND numero_documento = p_num_doc
          AND nombre_hito      = p_nombre_hito
          AND nombre_parroquia = p_parroquia
          AND nombre_municipio = p_municipio
          AND nombre_estado    = p_estado
    );
$$ LANGUAGE sql STABLE;


-- ---------------------------------------------------------------------
-- §1.6. Búsqueda de Anclajes RA cercanos en radio 3D (Módulo 3)
--       Autor: Azael Charco (Grupo 7)
--       Calcula distancia 3D (Haversine horizontal + diferencia vertical)
--       usando únicamente valores numéricos decimales primitivos (sin PostGIS).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_anclajes_ra_cercanos(
    p_latitud   NUMERIC,
    p_longitud  NUMERIC,
    p_elevacion NUMERIC,
    p_radio_m   NUMERIC DEFAULT 50
) RETURNS TABLE(
    nombre_hito             VARCHAR,
    nombre_parroquia        VARCHAR,
    nombre_municipio        VARCHAR,
    nombre_estado           VARCHAR,
    estado_operativo        VARCHAR,
    nro_anclaje             INT,
    id_recurso_3d           VARCHAR,
    latitud                 NUMERIC,
    longitud                NUMERIC,
    altitud                 NUMERIC,
    azimut                  NUMERIC,
    inclinacion             NUMERIC,
    rotacion                NUMERIC,
    radio_activacion_m      NUMERIC,
    escala                  NUMERIC,
    distancia_horizontal_m  NUMERIC,
    diferencia_altitud_m    NUMERIC,
    distancia_3d_m          NUMERIC,
    dentro_radio_activacion BOOLEAN
) AS $$
BEGIN
    IF p_latitud < -90 OR p_latitud > 90 OR p_longitud < -180 OR p_longitud > 180 THEN
        RAISE EXCEPTION 'Coordenadas de origen fuera de rango válido (latitud: %, longitud: %)',
            p_latitud, p_longitud;
    END IF;

    IF p_radio_m IS NULL OR p_radio_m <= 0 THEN
        RAISE EXCEPTION 'El radio de búsqueda debe ser mayor a 0 metros';
    END IF;

    RETURN QUERY
    WITH distancias AS (
        SELECT
            a.nombre_hito,
            a.nombre_parroquia,
            a.nombre_municipio,
            a.nombre_estado,
            h.estado_operativo,
            a.nro_anclaje,
            a.id_recurso_3d,
            a.latitud,
            a.longitud,
            a.altitud,
            a.azimut,
            a.inclinacion,
            a.rotacion,
            a.radio_activacion_m,
            a.escala,
            fn_haversine_distancia_m(p_latitud, p_longitud, a.latitud, a.longitud) AS dist_h,
            ABS(a.altitud - p_elevacion) AS delta_z
        FROM anclaje_ra a
        JOIN hito h
          ON h.nombre_hito      = a.nombre_hito
         AND h.nombre_parroquia = a.nombre_parroquia
         AND h.nombre_municipio = a.nombre_municipio
         AND h.nombre_estado    = a.nombre_estado
    ),
    con_3d AS (
        SELECT
            d.*,
            SQRT(POWER(d.dist_h, 2) + POWER(d.delta_z, 2)) AS dist_3d
        FROM distancias d
    )
    SELECT
        c.nombre_hito,
        c.nombre_parroquia,
        c.nombre_municipio,
        c.nombre_estado,
        c.estado_operativo,
        c.nro_anclaje,
        c.id_recurso_3d,
        c.latitud,
        c.longitud,
        c.altitud,
        c.azimut,
        c.inclinacion,
        c.rotacion,
        c.radio_activacion_m,
        c.escala,
        ROUND(c.dist_h::NUMERIC, 2)  AS distancia_horizontal_m,
        ROUND(c.delta_z::NUMERIC, 2) AS diferencia_altitud_m,
        ROUND(c.dist_3d::NUMERIC, 2) AS distancia_3d_m,
        (c.dist_3d <= c.radio_activacion_m) AS dentro_radio_activacion
    FROM con_3d c
    WHERE c.dist_3d <= p_radio_m
    ORDER BY c.dist_3d ASC, c.nombre_hito ASC, c.nro_anclaje ASC;
END;
$$ LANGUAGE plpgsql STABLE;


-- =====================================================================
-- §2. FUNCIONES DE REPORTE
-- =====================================================================

-- ---------------------------------------------------------------------
-- §2.1. Reporte 1 — Afluencia y Demanda por parroquia
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_reporte_afluencia_parroquia(
    p_desde DATE, p_hasta DATE
) RETURNS TABLE(
    nombre_parroquia  VARCHAR,
    nombre_municipio  VARCHAR,
    nombre_estado     VARCHAR,
    total_visitas     BIGINT,
    nivel_demanda     TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        h.nombre_parroquia,
        h.nombre_municipio,
        h.nombre_estado,
        COUNT(vh.fecha_hora_visita) AS total_visitas,
        CASE
            WHEN COUNT(vh.fecha_hora_visita) >= 100 THEN 'Alto'::TEXT
            WHEN COUNT(vh.fecha_hora_visita) >= 30  THEN 'Medio'::TEXT
            ELSE 'Bajo'::TEXT
        END AS nivel_demanda
    FROM hito h
    LEFT JOIN visita_hito vh
        ON vh.nombre_hito      = h.nombre_hito
       AND vh.nombre_parroquia = h.nombre_parroquia
       AND vh.nombre_municipio = h.nombre_municipio
       AND vh.nombre_estado    = h.nombre_estado
       AND vh.fecha_hora_visita::date BETWEEN p_desde AND p_hasta
    GROUP BY h.nombre_parroquia, h.nombre_municipio, h.nombre_estado
    ORDER BY total_visitas DESC;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §2.2. Reporte 2 — Incidencias por severidad + tiempo promedio
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_reporte_incidencias_por_severidad()
RETURNS TABLE(
    nivel_severidad           VARCHAR,
    total_incidencias         BIGINT,
    total_resueltas           BIGINT,
    tiempo_promedio_resolucion INTERVAL
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        i.nivel_severidad,
        COUNT(*) FILTER (WHERE TRUE) AS total_incidencias,
        COUNT(*) FILTER (WHERE i.estado_reporte = 'resuelto') AS total_resueltas,
        AVG(i.fecha_hora_cierre - i.fecha_hora_deteccion)
            FILTER (WHERE i.estado_reporte = 'resuelto'
                      AND i.fecha_hora_cierre IS NOT NULL)
            AS tiempo_promedio_resolucion
    FROM incidencia i
    GROUP BY i.nivel_severidad
    ORDER BY CASE i.nivel_severidad
                WHEN 'critico' THEN 1
                WHEN 'medio'   THEN 2
                ELSE 3 END;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §2.3. Reporte 3 — Calidad turística por ruta / hito
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_reporte_calidad_ruta(
    p_nombre_ruta VARCHAR, p_municipio VARCHAR, p_estado VARCHAR
) RETURNS TABLE(
    codigo_resena    VARCHAR,
    calificacion     SMALLINT,
    indice_seguridad SMALLINT,
    opinion          TEXT,
    fecha_emision    DATE
) AS $$
BEGIN
    RETURN QUERY
    SELECT e.codigo_resena, e.calificacion, e.indice_seguridad,
           e.opinion, e.fecha_emision
    FROM evaluacion e
    WHERE e.nombre_ruta           = p_nombre_ruta
      AND e.nombre_municipio_ruta = p_municipio
      AND e.nombre_estado_ruta    = p_estado
    ORDER BY e.fecha_emision DESC;
END;
$$ LANGUAGE plpgsql STABLE;

CREATE OR REPLACE FUNCTION fn_reporte_calidad_hito(
    p_nombre_hito VARCHAR, p_parroquia VARCHAR,
    p_municipio VARCHAR, p_estado VARCHAR
) RETURNS TABLE(
    codigo_resena    VARCHAR,
    calificacion     SMALLINT,
    indice_seguridad SMALLINT,
    opinion          TEXT,
    fecha_emision    DATE
) AS $$
BEGIN
    RETURN QUERY
    SELECT e.codigo_resena, e.calificacion, e.indice_seguridad,
           e.opinion, e.fecha_emision
    FROM evaluacion e
    WHERE e.nombre_hito           = p_nombre_hito
      AND e.nombre_parroquia_hito = p_parroquia
      AND e.nombre_municipio_hito = p_municipio
      AND e.nombre_estado_hito    = p_estado
    ORDER BY e.fecha_emision DESC;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §2.4. Diagnóstico — incidencias activas vencidas sin prórroga
--       (para llamar desde un job programado o alerta)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_contar_incidencias_activas_vencidas()
RETURNS INTEGER AS $$
    SELECT COUNT(*)::INTEGER
    FROM incidencia i
    WHERE i.estado_reporte = 'activo'
      AND i.fecha_estimada_resolucion < CURRENT_DATE
      AND NOT EXISTS (
          SELECT 1 FROM incidencia_prorroga p
          WHERE p.numero_reporte = i.numero_reporte
            AND p.nueva_fecha_resolucion >= CURRENT_DATE
      );
$$ LANGUAGE sql STABLE;


-- =====================================================================
-- §3. TRIGGERS DE NEGOCIO
-- =====================================================================

-- ---------------------------------------------------------------------
-- §3.1. R-E — Evaluación exige haber recorrido la ruta o visitado el hito
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_evaluacion_requiere_visita()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.nombre_ruta IS NOT NULL THEN
        IF NOT fn_puede_evaluar_ruta(
            NEW.tipo_documento, NEW.numero_documento,
            NEW.nombre_ruta, NEW.nombre_municipio_ruta, NEW.nombre_estado_ruta
        ) THEN
            RAISE EXCEPTION 'El visitante %-% debe haber completado la ruta % para poder evaluarla',
                NEW.tipo_documento, NEW.numero_documento, NEW.nombre_ruta;
        END IF;
    ELSE
        IF NOT fn_puede_evaluar_hito(
            NEW.tipo_documento, NEW.numero_documento,
            NEW.nombre_hito, NEW.nombre_parroquia_hito,
            NEW.nombre_municipio_hito, NEW.nombre_estado_hito
        ) THEN
            RAISE EXCEPTION 'El visitante %-% debe haber visitado el hito % para poder evaluarlo',
                NEW.tipo_documento, NEW.numero_documento, NEW.nombre_hito;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_evaluacion_requiere_visita
    BEFORE INSERT OR UPDATE ON evaluacion
    FOR EACH ROW EXECUTE FUNCTION fn_trg_evaluacion_requiere_visita();


-- ---------------------------------------------------------------------
-- §3.2. R-F — Parada en paso_ruta debe tener al menos una vía no cerrada
-- ---------------------------------------------------------------------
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
            RAISE EXCEPTION 'La parada % no puede incluirse en la ruta: todas sus vías están en cierre_total',
                NEW.cod_terminal;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_paso_ruta_parada_operativa
    BEFORE INSERT OR UPDATE ON paso_ruta
    FOR EACH ROW EXECUTE FUNCTION fn_trg_paso_ruta_parada_operativa();


-- ---------------------------------------------------------------------
-- §3.3. R-G — Libre acceso y horarios son excluyentes (4 disparadores)
-- ---------------------------------------------------------------------

-- (a) No se puede agregar horario a un hito con libre_acceso = TRUE
CREATE OR REPLACE FUNCTION fn_trg_horario_visita_no_libre_acceso()
RETURNS TRIGGER AS $$
DECLARE
    v_libre BOOLEAN;
BEGIN
    SELECT libre_acceso INTO v_libre FROM hito
    WHERE nombre_hito      = NEW.nombre_hito
      AND nombre_parroquia = NEW.nombre_parroquia
      AND nombre_municipio = NEW.nombre_municipio
      AND nombre_estado    = NEW.nombre_estado;
    IF v_libre THEN
        RAISE EXCEPTION 'No se puede agregar horario al hito % porque tiene libre_acceso = TRUE',
            NEW.nombre_hito;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_horario_visita_no_libre_acceso
    BEFORE INSERT OR UPDATE ON horario_visita
    FOR EACH ROW EXECUTE FUNCTION fn_trg_horario_visita_no_libre_acceso();

-- (b) No se puede marcar libre_acceso = TRUE si el hito ya tiene horarios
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
            RAISE EXCEPTION 'No se puede marcar el hito % como libre_acceso si tiene horarios definidos',
                NEW.nombre_hito;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_hito_libre_acceso_sin_horarios
    BEFORE INSERT OR UPDATE ON hito
    FOR EACH ROW EXECUTE FUNCTION fn_trg_hito_libre_acceso_sin_horarios();

-- (c) Diferido: un hito con libre_acceso = FALSE debe tener al menos un horario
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
            RAISE EXCEPTION 'El hito % con libre_acceso = FALSE requiere al menos un horario definido',
                NEW.nombre_hito;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_hito_requiere_horario_deferred
    AFTER INSERT OR UPDATE ON hito
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_hito_requiere_horario_deferred();


-- ---------------------------------------------------------------------
-- §3.4. R-K — Cuenta y Prestador deben tener EXACTAMENTE una fila subtipo
--       (diferido para permitir insertar cuenta y subtipo en la misma tx)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_cuenta_tiene_subrow()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    CASE NEW.tipo_miembro
        WHEN 'VISITANTE'   THEN SELECT COUNT(*) INTO v_count FROM visitante   WHERE id_cuenta = NEW.id_cuenta;
        WHEN 'GUIA'        THEN SELECT COUNT(*) INTO v_count FROM guia        WHERE id_cuenta = NEW.id_cuenta;
        WHEN 'COMERCIO'    THEN SELECT COUNT(*) INTO v_count FROM comercio    WHERE id_cuenta = NEW.id_cuenta;
        WHEN 'INSTITUCION' THEN SELECT COUNT(*) INTO v_count FROM institucion WHERE id_cuenta = NEW.id_cuenta;
    END CASE;
    IF v_count <> 1 THEN
        RAISE EXCEPTION 'Cuenta % de tipo % debe tener exactamente una fila subtipo (encontradas: %)',
            NEW.id_cuenta, NEW.tipo_miembro, v_count;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_cuenta_tiene_subrow
    AFTER INSERT OR UPDATE ON cuenta
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_cuenta_tiene_subrow();

CREATE OR REPLACE FUNCTION fn_trg_prestador_tiene_subrow()
RETURNS TRIGGER AS $$
DECLARE
    v_count INTEGER;
BEGIN
    CASE NEW.tipo_miembro
        WHEN 'GUIA'     THEN SELECT COUNT(*) INTO v_count FROM guia     WHERE id_prestador = NEW.id_prestador;
        WHEN 'COMERCIO' THEN SELECT COUNT(*) INTO v_count FROM comercio WHERE id_prestador = NEW.id_prestador;
    END CASE;
    IF v_count <> 1 THEN
        RAISE EXCEPTION 'Prestador % de tipo % debe tener exactamente una fila subtipo (encontradas: %)',
            NEW.id_prestador, NEW.tipo_miembro, v_count;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_prestador_tiene_subrow
    AFTER INSERT OR UPDATE ON prestador
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_prestador_tiene_subrow();


-- ---------------------------------------------------------------------
-- §3.5. R-J — Toda vía debe tener un tramo nro_tramo = 1
--       (deferred existence + protección del tramo 1 contra DELETE)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_via_tiene_tramo_1()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM tramo_via
        WHERE nombre_via           = NEW.nombre_via
          AND nombre_municipio_via = NEW.nombre_municipio_via
          AND nombre_estado_via    = NEW.nombre_estado_via
          AND nro_tramo = 1
    ) THEN
        RAISE EXCEPTION 'La vía % debe tener un tramo con nro_tramo = 1', NEW.nombre_via;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE CONSTRAINT TRIGGER trg_via_tiene_tramo_1
    AFTER INSERT OR UPDATE ON tramo_via
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_trg_via_tiene_tramo_1();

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
        RAISE EXCEPTION 'No se puede eliminar el tramo 1 de la vía % porque tiene otros tramos',
            OLD.nombre_via;
    END IF;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_tramo_via_proteger_tramo_1
    BEFORE DELETE ON tramo_via
    FOR EACH ROW EXECUTE FUNCTION fn_trg_tramo_via_proteger_tramo_1();


-- ---------------------------------------------------------------------
-- §3.6. R9 — Canje de credencial solo dentro del horario autorizado
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_credencial_canje_horario()
RETURNS TRIGGER AS $$
DECLARE
    v_dia  VARCHAR(10);
    v_hora TIME;
    v_libre BOOLEAN;
BEGIN
    IF NEW.estado_pase <> 'canjeado' THEN
        RETURN NEW;
    END IF;
    IF NEW.fecha_hora_canje IS NULL THEN
        RAISE EXCEPTION 'Credencial canjeada debe tener fecha_hora_canje';
    END IF;

    v_dia := CASE EXTRACT(DOW FROM NEW.fecha_hora_canje)::int
        WHEN 0 THEN 'domingo'   WHEN 1 THEN 'lunes'    WHEN 2 THEN 'martes'
        WHEN 3 THEN 'miercoles' WHEN 4 THEN 'jueves'   WHEN 5 THEN 'viernes'
        WHEN 6 THEN 'sabado' END;
    v_hora := NEW.fecha_hora_canje::time;

    IF NEW.nombre_hito IS NOT NULL THEN
        SELECT libre_acceso INTO v_libre FROM hito
        WHERE nombre_hito      = NEW.nombre_hito
          AND nombre_parroquia = NEW.nombre_parroquia
          AND nombre_municipio = NEW.nombre_municipio
          AND nombre_estado    = NEW.nombre_estado;

        IF v_libre THEN
            RETURN NEW;   -- hito de libre acceso: sin restricción horaria
        END IF;

        IF NOT EXISTS (
            SELECT 1 FROM horario_visita
            WHERE nombre_hito      = NEW.nombre_hito
              AND nombre_parroquia = NEW.nombre_parroquia
              AND nombre_municipio = NEW.nombre_municipio
              AND nombre_estado    = NEW.nombre_estado
              AND dia_semana       = v_dia
              AND v_hora BETWEEN hora_apertura AND hora_cierre
        ) THEN
            RAISE EXCEPTION 'Canje fuera del horario de visita del hito % (día %, hora %)',
                NEW.nombre_hito, v_dia, v_hora;
        END IF;

    ELSIF NEW.rif_comercio IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1 FROM comercio_horario
            WHERE rif = NEW.rif_comercio
              AND dia_semana = v_dia
              AND v_hora BETWEEN hora_apertura AND hora_cierre
        ) THEN
            RAISE EXCEPTION 'Canje fuera del horario de atención del comercio % (día %, hora %)',
                NEW.rif_comercio, v_dia, v_hora;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_credencial_canje_horario
    BEFORE INSERT OR UPDATE ON credencial_digital
    FOR EACH ROW EXECUTE FUNCTION fn_trg_credencial_canje_horario();


-- ---------------------------------------------------------------------
-- §3.7. Regla 5 — Incidencia 'activo' requiere fecha vigente o prórroga
-- ---------------------------------------------------------------------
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
            RAISE EXCEPTION 'Incidencia % activa tiene fecha estimada vencida sin prórroga vigente',
                NEW.numero_reporte;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_incidencia_activa_vigente
    BEFORE INSERT OR UPDATE ON incidencia
    FOR EACH ROW EXECUTE FUNCTION fn_trg_incidencia_activa_vigente();


-- ---------------------------------------------------------------------
-- §3.8. Regla 4 — Cierre único e inmutable por institución
--       (una vez confirmada/cerrada, no se puede cambiar quién ni cuándo)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_incidencia_cierre_inmutable()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF OLD.rif_institucion_confirma IS NOT NULL
           AND NEW.rif_institucion_confirma IS DISTINCT FROM OLD.rif_institucion_confirma THEN
            RAISE EXCEPTION 'No se puede cambiar la institución que confirmó la incidencia %',
                OLD.numero_reporte;
        END IF;
        IF OLD.fecha_hora_confirmacion IS NOT NULL
           AND NEW.fecha_hora_confirmacion IS DISTINCT FROM OLD.fecha_hora_confirmacion THEN
            RAISE EXCEPTION 'No se puede cambiar la fecha de confirmación de la incidencia %',
                OLD.numero_reporte;
        END IF;
        IF OLD.rif_institucion_cierra IS NOT NULL
           AND NEW.rif_institucion_cierra IS DISTINCT FROM OLD.rif_institucion_cierra THEN
            RAISE EXCEPTION 'No se puede cambiar la institución que cerró la incidencia %',
                OLD.numero_reporte;
        END IF;
        IF OLD.fecha_hora_cierre IS NOT NULL
           AND NEW.fecha_hora_cierre IS DISTINCT FROM OLD.fecha_hora_cierre THEN
            RAISE EXCEPTION 'No se puede cambiar la fecha de cierre de la incidencia %',
                OLD.numero_reporte;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_incidencia_cierre_inmutable
    BEFORE UPDATE ON incidencia
    FOR EACH ROW EXECUTE FUNCTION fn_trg_incidencia_cierre_inmutable();


-- =====================================================================
-- FIN DE LA FASE 2
-- =====================================================================
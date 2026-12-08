-- =====================================================================
-- RutasVenezuela — functions.sql
-- Funciones utilitarias de cálculo y verificación.
-- Ejecutar DESPUÉS de ddl.sql y constraints.sql.
-- Antes de triggers.sql, procedures.sql y reportes.sql.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DROP FUNCTION IF EXISTS fn_haversine_distancia_m(NUMERIC, NUMERIC, NUMERIC, NUMERIC) CASCADE;
DROP FUNCTION IF EXISTS fn_eta_ruta_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS fn_promedio_calificacion_ruta(VARCHAR, VARCHAR, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS fn_promedio_calificacion_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS fn_indice_seguridad_promedio_ruta(VARCHAR, VARCHAR, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS fn_indice_seguridad_promedio_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS fn_verificar_credencial(VARCHAR, TIMESTAMP) CASCADE;
DROP FUNCTION IF EXISTS fn_puede_evaluar_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS fn_puede_evaluar_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) CASCADE;
DROP FUNCTION IF EXISTS fn_contar_incidencias_activas_vencidas() CASCADE;


-- =====================================================================
-- §1. GEOMETRÍA Y TIEMPO
-- =====================================================================

-- ---------------------------------------------------------------------
-- §1.1. Distancia haversine en metros entre dos coordenadas (WGS-84)
--       Usada para: Búsqueda Espacial (Realidad Aumentada) y ETA.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_haversine_distancia_m(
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
    v_a := power(sin(v_dlat / 2), 2)
         + cos(v_lat1r) * cos(v_lat2r) * power(sin(v_dlon / 2), 2);
    RETURN v_radio * 2 * asin(sqrt(v_a));
END;
$$ LANGUAGE plpgsql IMMUTABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- ---------------------------------------------------------------------
-- §1.2. ETA (minutos) desde el inicio de la ruta hasta un hito.
--       Suma los tiempos estimados de los pasos hasta el hito,
--       excluyendo pasos cuyos tramos estén todos en cierre_total.
--       Devuelve NULL si el hito no pertenece a la ruta.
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
        RETURN NULL;   -- el hito no pertenece a esta ruta
    END IF;

    SELECT COALESCE(SUM(pr.tiempo_estimado_min), 0) INTO v_eta
    FROM paso_ruta pr
    WHERE pr.nombre_ruta           = p_nombre_ruta
      AND pr.nombre_municipio_ruta = p_nombre_municipio
      AND pr.nombre_estado_ruta    = p_nombre_estado
      AND pr.nro_orden <= v_orden_hito
      AND NOT (
          -- excluir el paso si TODOS sus tramos están cerrados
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
$$ LANGUAGE plpgsql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- =====================================================================
-- §2. PROMEDIOS DE CALIDAD
-- =====================================================================

-- ---------------------------------------------------------------------
-- §2.1. Promedio de calificación (1-5) de una ruta
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_promedio_calificacion_ruta(
    p_nombre_ruta      VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS NUMERIC AS $$
    SELECT COALESCE(ROUND(AVG(calificacion)::NUMERIC, 2), 0)
    FROM evaluacion
    WHERE nombre_ruta           = p_nombre_ruta
      AND nombre_municipio_ruta = p_nombre_municipio
      AND nombre_estado_ruta    = p_nombre_estado;
$$ LANGUAGE sql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- ---------------------------------------------------------------------
-- §2.2. Promedio de calificación de un hito
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_promedio_calificacion_hito(
    p_nombre_hito  VARCHAR,
    p_parroquia    VARCHAR,
    p_municipio    VARCHAR,
    p_estado       VARCHAR
) RETURNS NUMERIC AS $$
    SELECT COALESCE(ROUND(AVG(calificacion)::NUMERIC, 2), 0)
    FROM evaluacion
    WHERE nombre_hito           = p_nombre_hito
      AND nombre_parroquia_hito = p_parroquia
      AND nombre_municipio_hito = p_municipio
      AND nombre_estado_hito    = p_estado;
$$ LANGUAGE sql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- ---------------------------------------------------------------------
-- §2.3. Promedio de índice de seguridad de una ruta
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_indice_seguridad_promedio_ruta(
    p_nombre_ruta      VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS NUMERIC AS $$
    SELECT COALESCE(ROUND(AVG(indice_seguridad)::NUMERIC, 2), 0)
    FROM evaluacion
    WHERE nombre_ruta           = p_nombre_ruta
      AND nombre_municipio_ruta = p_nombre_municipio
      AND nombre_estado_ruta    = p_nombre_estado;
$$ LANGUAGE sql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- ---------------------------------------------------------------------
-- §2.4. Promedio de índice de seguridad de un hito
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_indice_seguridad_promedio_hito(
    p_nombre_hito  VARCHAR,
    p_parroquia    VARCHAR,
    p_municipio    VARCHAR,
    p_estado       VARCHAR
) RETURNS NUMERIC AS $$
    SELECT COALESCE(ROUND(AVG(indice_seguridad)::NUMERIC, 2), 0)
    FROM evaluacion
    WHERE nombre_hito           = p_nombre_hito
      AND nombre_parroquia_hito = p_parroquia
      AND nombre_municipio_hito = p_municipio
      AND nombre_estado_hito    = p_estado;
$$ LANGUAGE sql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- =====================================================================
-- §3. VALIDACIÓN DE CREDENCIAL
-- =====================================================================

-- ---------------------------------------------------------------------
-- §3.1. Valida si una credencial puede usarse en el momento dado.
--       Devuelve (es_valida, motivo). Implementa:
--         - estado 'emitido'
--         - fecha de visita = día de consulta
--         - dentro del horario operativo del hito o comercio
--         - hitos de libre_acceso saltan la validación horaria
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_verificar_credencial(
    p_codigo  VARCHAR,
    p_momento TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) RETURNS TABLE(es_valida BOOLEAN, motivo TEXT) AS $$
DECLARE
    v_cred      credencial_digital%ROWTYPE;
    v_dia       VARCHAR(10);
    v_hora      TIME;
    v_libre     BOOLEAN;
    v_en_horario BOOLEAN := FALSE;
BEGIN
    SELECT * INTO v_cred
    FROM credencial_digital
    WHERE codigo_verificacion = p_codigo;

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
        WHEN 0 THEN 'domingo'   WHEN 1 THEN 'lunes'    WHEN 2 THEN 'martes'
        WHEN 3 THEN 'miercoles' WHEN 4 THEN 'jueves'   WHEN 5 THEN 'viernes'
        WHEN 6 THEN 'sabado'    END;
    v_hora := v_cred.fecha_hora_visita::time;

    IF v_cred.nombre_hito IS NOT NULL THEN
        SELECT libre_acceso INTO v_libre FROM hito
        WHERE nombre_hito      = v_cred.nombre_hito
          AND nombre_parroquia = v_cred.nombre_parroquia
          AND nombre_municipio = v_cred.nombre_municipio
          AND nombre_estado    = v_cred.nombre_estado;

        IF v_libre THEN
            RETURN QUERY SELECT TRUE,
                'Credencial válida (hito de libre acceso)'::TEXT;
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
            WHERE rif        = v_cred.rif_comercio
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
$$ LANGUAGE plpgsql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- =====================================================================
-- §4. VERIFICACIÓN PREVIA DE EVALUACIÓN (RF-CRUD-16 / R-E)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §4.1. ¿El visitante completó la ruta? (necesario para evaluarla)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_puede_evaluar_ruta(
    p_tipo_doc     VARCHAR,
    p_num_doc      VARCHAR,
    p_nombre_ruta  VARCHAR,
    p_municipio    VARCHAR,
    p_estado       VARCHAR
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
$$ LANGUAGE sql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- ---------------------------------------------------------------------
-- §4.2. ¿El visitante visitó el hito? (necesario para evaluarlo)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_puede_evaluar_hito(
    p_tipo_doc     VARCHAR,
    p_num_doc      VARCHAR,
    p_nombre_hito  VARCHAR,
    p_parroquia    VARCHAR,
    p_municipio    VARCHAR,
    p_estado       VARCHAR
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
$$ LANGUAGE sql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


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
-- §5. DIAGNÓSTICO DE INCIDENCIAS
-- =====================================================================

-- ---------------------------------------------------------------------
-- §5.1. Cuenta incidencias 'activo' cuya fecha estimada venció
--       sin prórroga vigente. Usada por jobs programados o alertas
--       (Regla 5).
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
$$ LANGUAGE sql STABLE
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- =====================================================================
-- §6. GAMIFICACIÓN — Función auxiliar centralizada
-- =====================================================================
-- Actualiza puntos totales del visitante, evalúa insignias cruzadas
-- y actualiza el nivel basado en el mayor umbral alcanzado.
-- ---------------------------------------------------------------------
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
    INSERT INTO visitante_nivel (tipo_documento, numero_documento, nombre_nivel, fecha_obtencion)
    SELECT v.tipo_documento, v.numero_documento, 'Viajero', CURRENT_TIMESTAMP
    FROM visitante v
    WHERE v.id_cuenta = p_visitante_id
    ON CONFLICT DO NOTHING;

    -- Actualizar puntos_experiencia en visitante
    UPDATE visitante
       SET puntos_experiencia = puntos_experiencia + p_puntos_ganados
     WHERE id_cuenta = p_visitante_id
     RETURNING puntos_experiencia INTO v_puntos_nuevos;

    v_puntos_anteriores := v_puntos_nuevos - p_puntos_ganados;

    -- 2. Evaluar insignias: buscar insignias cuyo umbral se cruzó
    --    (puntos_anteriores < puntos_requeridos <= puntos_nuevos)
    FOR v_nueva_insignia IN
        SELECT i.nombre_insignia
        FROM insignia i
        WHERE i.nombre_insignia IN (
            SELECT nombre_nivel FROM nivel
            WHERE puntos_requeridos > v_puntos_anteriores
              AND puntos_requeridos <= v_puntos_nuevos
        )
          AND NOT EXISTS (
              SELECT 1 FROM visitante_insignia ui
              JOIN visitante v ON v.tipo_documento = ui.tipo_documento
                                AND v.numero_documento = ui.numero_documento
              WHERE v.id_cuenta = p_visitante_id
                AND ui.nombre_insignia = i.nombre_insignia
          )
        ORDER BY (
            SELECT puntos_requeridos FROM nivel n WHERE n.nombre_nivel = i.nombre_insignia
        ) ASC
    LOOP
        -- Insertar insignia ganada (usar visitante real, no id_cuenta)
        INSERT INTO visitante_insignia (tipo_documento, numero_documento, nombre_insignia, fecha_obtencion)
        SELECT v.tipo_documento, v.numero_documento, v_nueva_insignia.nombre_insignia, CURRENT_TIMESTAMP
        FROM visitante v
        WHERE v.id_cuenta = p_visitante_id;
    END LOOP;

    -- 3. Actualizar nivel en visitante_nivel basado en el mayor umbral alcanzado
    UPDATE visitante_nivel vn
       SET nombre_nivel = COALESCE((
           SELECT n.nombre_nivel
           FROM nivel n
           JOIN visitante v ON v.id_cuenta = p_visitante_id
           WHERE n.puntos_requeridos <= v.puntos_experiencia
           ORDER BY n.puntos_requeridos DESC
           LIMIT 1
       ), 'Viajero')
     WHERE vn.tipo_documento = (SELECT tipo_documento FROM visitante WHERE id_cuenta = p_visitante_id)
       AND vn.numero_documento = (SELECT numero_documento FROM visitante WHERE id_cuenta = p_visitante_id)
       AND vn.nombre_nivel = (
           SELECT nombre_nivel FROM visitante_nivel
           WHERE tipo_documento = (SELECT tipo_documento FROM visitante WHERE id_cuenta = p_visitante_id)
             AND numero_documento = (SELECT numero_documento FROM visitante WHERE id_cuenta = p_visitante_id)
           ORDER BY fecha_obtencion DESC LIMIT 1
       );
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;


-- =====================================================================
-- §7. VERIFICACIÓN
-- =====================================================================
-- Listar todas las funciones utilitarias
SELECT
    proname,
    pg_get_function_arguments(p.oid) AS argumentos,
    pg_get_function_result(p.oid)    AS retorno,
    CASE WHEN prosecdef THEN 'DEFINER' ELSE 'INVOKER' END AS seguridad,
    array_to_string(proconfig, ', ') AS config
FROM pg_proc p
WHERE pronamespace = 'public'::regnamespace
  AND proname IN (
    'fn_haversine_distancia_m',
    'fn_eta_ruta_hito',
    'fn_promedio_calificacion_ruta',
    'fn_promedio_calificacion_hito',
    'fn_indice_seguridad_promedio_ruta',
    'fn_indice_seguridad_promedio_hito',
    'fn_verificar_credencial',
    'fn_puede_evaluar_ruta',
    'fn_puede_evaluar_hito',
    'fn_contar_incidencias_activas_vencidas',
    'fn_gamificacion_actualizar_puntos_y_insignias'
  )
ORDER BY proname;

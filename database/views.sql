-- database/views.sql
-- Vistas y funciones para Reportes Estratégicos (Módulo 009)
-- Referenciadas en security_roles.sql para permisos de rutas_consulta

-- ============================================================
-- VISTAS DE REPORTES
-- ============================================================

-- Vista 1: Afluencia por parroquia (base para reporte)
CREATE OR REPLACE VIEW v_reporte_afluencia_parroquia AS
SELECT 
    p.nombre_parroquia,
    p.nombre_municipio,
    p.nombre_estado,
    COUNT(vh.*) AS total_visitas,
    CASE 
        WHEN COUNT(vh.*) > 50 THEN 'Alto'
        WHEN COUNT(vh.*) >= 20 THEN 'Medio'
        ELSE 'Bajo'
    END AS nivel_demanda
FROM parroquia p
LEFT JOIN visita_hito vh 
    ON vh.nombre_parroquia = p.nombre_parroquia
    AND vh.nombre_municipio = p.nombre_municipio
    AND vh.nombre_estado = p.nombre_estado
    AND vh.completada = TRUE
LEFT JOIN hito h
    ON h.nombre_hito = vh.nombre_hito
    AND h.nombre_parroquia = vh.nombre_parroquia
    AND h.nombre_municipio = vh.nombre_municipio
    AND h.nombre_estado = vh.nombre_estado
    AND h.activo = TRUE
WHERE h.nombre_hito IS NOT NULL OR vh.nombre_hito IS NULL
GROUP BY p.nombre_parroquia, p.nombre_municipio, p.nombre_estado;

-- Vista 2: Incidencias agrupadas por severidad (solo resueltas con fecha cierre)
CREATE OR REPLACE VIEW v_reporte_incidencias_por_severidad AS
SELECT 
    i.nivel_severidad,
    COUNT(i.*) AS total_incidencias,
    ROUND(AVG(
        EXTRACT(EPOCH FROM (i.fecha_hora_cierre - i.fecha_hora_deteccion)) / 3600.0
    )::numeric, 2) AS tiempo_promedio_resolucion_horas
FROM incidencia i
WHERE i.estado_reporte = 'resuelto'
  AND i.fecha_hora_cierre IS NOT NULL
  AND i.activo = TRUE
GROUP BY i.nivel_severidad;

-- Vista 3: Detalle de incidencias para reporte
CREATE OR REPLACE VIEW v_reporte_incidencias_detalle AS
SELECT 
    i.numero_reporte,
    i.fecha_hora_deteccion,
    i.fecha_hora_cierre,
    i.nivel_severidad,
    i.estado_reporte,
    i.tipo_incidencia,
    i.descripcion,
    EXTRACT(EPOCH FROM (i.fecha_hora_cierre - i.fecha_hora_deteccion)) / 3600.0 AS tiempo_resolucion_horas,
    COALESCE(i.nombre_hito, i.nombre_via || ' Tramo ' || i.nro_tramo) AS ubicacion
FROM incidencia i
WHERE i.estado_reporte = 'resuelto'
  AND i.fecha_hora_cierre IS NOT NULL
  AND i.activo = TRUE
ORDER BY i.fecha_hora_deteccion DESC;

-- Vista 4: Calidad por ruta
CREATE OR REPLACE VIEW v_reporte_calidad_rutas AS
SELECT 
    r.nombre_ruta,
    r.nombre_municipio,
    r.nombre_estado,
    ROUND(AVG(e.calificacion)::numeric, 2) AS promedio_calificacion,
    ROUND(AVG(e.indice_seguridad)::numeric, 2) AS indice_seguridad_promedio,
    COUNT(e.*) AS total_evaluaciones
FROM evaluacion e
JOIN ruta r 
    ON e.nombre_ruta = r.nombre_ruta 
    AND e.nombre_municipio_ruta = r.nombre_municipio 
    AND e.nombre_estado_ruta = r.nombre_estado
    AND r.activo = TRUE
WHERE e.verificada = TRUE
  AND e.activo = TRUE
GROUP BY r.nombre_ruta, r.nombre_municipio, r.nombre_estado;

-- Vista 5: Calidad por hito
CREATE OR REPLACE VIEW v_reporte_calidad_hitos AS
SELECT 
    h.nombre_hito,
    h.nombre_parroquia,
    h.nombre_municipio,
    h.nombre_estado,
    ROUND(AVG(e.calificacion)::numeric, 2) AS promedio_calificacion,
    ROUND(AVG(e.indice_seguridad)::numeric, 2) AS indice_seguridad_promedio,
    COUNT(e.*) AS total_evaluaciones
FROM evaluacion e
JOIN hito h 
    ON e.nombre_hito = h.nombre_hito 
    AND e.nombre_parroquia_hito = h.nombre_parroquia 
    AND e.nombre_municipio_hito = h.nombre_municipio 
    AND e.nombre_estado_hito = h.nombre_estado
    AND h.activo = TRUE
WHERE e.verificada = TRUE
  AND e.activo = TRUE
GROUP BY h.nombre_hito, h.nombre_parroquia, h.nombre_municipio, h.nombre_estado;

-- ============================================================
-- FUNCIONES PARA REPORTES CON PARÁMETROS
-- ============================================================

-- Función 1: Afluencia por rango de fechas
CREATE OR REPLACE FUNCTION fn_reporte_afluencia_parroquia(
    p_fecha_inicio DATE,
    p_fecha_fin DATE
)
RETURNS TABLE (
    nombre_parroquia VARCHAR(80),
    nombre_municipio VARCHAR(80),
    nombre_estado VARCHAR(60),
    total_visitas BIGINT,
    nivel_demanda VARCHAR(10)
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_fecha_inicio > p_fecha_fin THEN
        RAISE EXCEPTION 'La fecha de inicio no puede ser mayor a la fecha de fin';
    END IF;

    RETURN QUERY
    SELECT 
        p.nombre_parroquia,
        p.nombre_municipio,
        p.nombre_estado,
        COUNT(vh.*) AS total_visitas,
        CASE 
            WHEN COUNT(vh.*) > 50 THEN 'Alto'
            WHEN COUNT(vh.*) >= 20 THEN 'Medio'
            ELSE 'Bajo'
        END AS nivel_demanda
    FROM parroquia p
    LEFT JOIN visita_hito vh 
        ON vh.nombre_parroquia = p.nombre_parroquia
        AND vh.nombre_municipio = p.nombre_municipio
        AND vh.nombre_estado = p.nombre_estado
        AND vh.fecha_hora_visita >= p_fecha_inicio
        AND vh.fecha_hora_visita <= p_fecha_fin
        AND vh.completada = TRUE
    LEFT JOIN hito h
        ON h.nombre_hito = vh.nombre_hito
        AND h.nombre_parroquia = vh.nombre_parroquia
        AND h.nombre_municipio = vh.nombre_municipio
        AND h.nombre_estado = vh.nombre_estado
        AND h.activo = TRUE
    WHERE h.nombre_hito IS NOT NULL OR vh.nombre_hito IS NULL
    GROUP BY p.nombre_parroquia, p.nombre_municipio, p.nombre_estado
    ORDER BY total_visitas DESC, p.nombre_parroquia;
END;
$$;

-- Función 2: Incidencias por severidad (sin parámetros, usa vista)
CREATE OR REPLACE FUNCTION fn_reporte_incidencias_por_severidad()
RETURNS TABLE (
    nivel_severidad VARCHAR(10),
    total_incidencias BIGINT,
    tiempo_promedio_resolucion_horas NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        i.nivel_severidad,
        COUNT(i.*) AS total_incidencias,
        ROUND(AVG(
            EXTRACT(EPOCH FROM (i.fecha_hora_cierre - i.fecha_hora_deteccion)) / 3600.0
        )::numeric, 2) AS tiempo_promedio_resolucion_horas
    FROM incidencia i
    WHERE i.estado_reporte = 'resuelto'
      AND i.fecha_hora_cierre IS NOT NULL
      AND i.activo = TRUE
    GROUP BY i.nivel_severidad
    ORDER BY 
        CASE i.nivel_severidad 
            WHEN 'critico' THEN 1 
            WHEN 'alto' THEN 2 
            WHEN 'medio' THEN 3 
            WHEN 'bajo' THEN 4 
            ELSE 5 
        END;
END;
$$;

-- Función 3: Calidad por ruta con filtro de prestador
CREATE OR REPLACE FUNCTION fn_reporte_calidad_ruta(
    p_tipo_documento VARCHAR(10),
    p_numero_documento VARCHAR(20),
    p_nombre_ruta VARCHAR(150),
    p_nombre_municipio VARCHAR(80),
    p_nombre_estado VARCHAR(60)
)
RETURNS TABLE (
    entidad VARCHAR(150),
    promedio_calificacion NUMERIC,
    indice_seguridad_promedio NUMERIC,
    total_evaluaciones BIGINT
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        r.nombre_ruta AS entidad,
        ROUND(AVG(e.calificacion)::numeric, 2) AS promedio_calificacion,
        ROUND(AVG(e.indice_seguridad)::numeric, 2) AS indice_seguridad_promedio,
        COUNT(e.*) AS total_evaluaciones
    FROM evaluacion e
    JOIN ruta r 
        ON e.nombre_ruta = r.nombre_ruta 
        AND e.nombre_municipio_ruta = r.nombre_municipio 
        AND e.nombre_estado_ruta = r.nombre_estado
        AND r.activo = TRUE
    WHERE e.verificada = TRUE
      AND e.activo = TRUE
      AND (p_tipo_documento IS NULL OR e.tipo_documento = p_tipo_documento)
      AND (p_numero_documento IS NULL OR e.numero_documento = p_numero_documento)
      AND (p_nombre_ruta IS NULL OR r.nombre_ruta = p_nombre_ruta)
      AND (p_nombre_municipio IS NULL OR r.nombre_municipio = p_nombre_municipio)
      AND (p_nombre_estado IS NULL OR r.nombre_estado = p_nombre_estado)
    GROUP BY r.nombre_ruta
    ORDER BY promedio_calificacion DESC NULLS LAST;
END;
$$;

-- Función 4: Calidad por hito con filtro de prestador
CREATE OR REPLACE FUNCTION fn_reporte_calidad_hito(
    p_tipo_documento VARCHAR(10),
    p_numero_documento VARCHAR(20),
    p_nombre_hito VARCHAR(150),
    p_nombre_parroquia VARCHAR(80),
    p_nombre_municipio VARCHAR(80),
    p_nombre_estado VARCHAR(60)
)
RETURNS TABLE (
    entidad VARCHAR(150),
    promedio_calificacion NUMERIC,
    indice_seguridad_promedio NUMERIC,
    total_evaluaciones BIGINT
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        h.nombre_hito AS entidad,
        ROUND(AVG(e.calificacion)::numeric, 2) AS promedio_calificacion,
        ROUND(AVG(e.indice_seguridad)::numeric, 2) AS indice_seguridad_promedio,
        COUNT(e.*) AS total_evaluaciones
    FROM evaluacion e
    JOIN hito h 
        ON e.nombre_hito = h.nombre_hito 
        AND e.nombre_parroquia_hito = h.nombre_parroquia 
        AND e.nombre_municipio_hito = h.nombre_municipio 
        AND e.nombre_estado_hito = h.nombre_estado
        AND h.activo = TRUE
    WHERE e.verificada = TRUE
      AND e.activo = TRUE
      AND (p_tipo_documento IS NULL OR e.tipo_documento = p_tipo_documento)
      AND (p_numero_documento IS NULL OR e.numero_documento = p_numero_documento)
      AND (p_nombre_hito IS NULL OR h.nombre_hito = p_nombre_hito)
      AND (p_nombre_parroquia IS NULL OR h.nombre_parroquia = p_nombre_parroquia)
      AND (p_nombre_municipio IS NULL OR h.nombre_municipio = p_nombre_municipio)
      AND (p_nombre_estado IS NULL OR h.nombre_estado = p_nombre_estado)
    GROUP BY h.nombre_hito
    ORDER BY promedio_calificacion DESC NULLS LAST;
END;
$$;

-- ============================================================
-- FUNCIONES WRAPPER (para compatibilidad con procedimientos)
-- ============================================================

-- Función 1: Reporte de afluencia
CREATE OR REPLACE FUNCTION sp_reporte_afluencia(
    p_fecha_inicio DATE,
    p_fecha_fin DATE
)
RETURNS TABLE (
    nombre_parroquia VARCHAR(80),
    nombre_municipio VARCHAR(80),
    nombre_estado VARCHAR(60),
    total_visitas BIGINT,
    nivel_demanda VARCHAR(10)
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Validación
    IF p_fecha_inicio > p_fecha_fin THEN
        RAISE EXCEPTION 'La fecha de inicio no puede ser mayor a la fecha de fin';
    END IF;

    -- Retornar resultados
    RETURN QUERY
    SELECT * FROM fn_reporte_afluencia_parroquia(p_fecha_inicio, p_fecha_fin);
END;
$$;

-- Función 2: Reporte de incidencias
CREATE OR REPLACE FUNCTION sp_reporte_incidencias()
RETURNS TABLE (
    nivel_severidad VARCHAR(10),
    total_incidencias BIGINT,
    tiempo_promedio_resolucion_horas NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT * FROM fn_reporte_incidencias_por_severidad();
END;
$$;

-- Función 3: Reporte de calidad (parámetros opcionales para filtros)
CREATE OR REPLACE FUNCTION sp_reporte_calidad(
    p_tipo_documento VARCHAR(10) DEFAULT NULL,
    p_numero_documento VARCHAR(20) DEFAULT NULL,
    p_nombre_ruta VARCHAR(150) DEFAULT NULL,
    p_nombre_municipio_ruta VARCHAR(80) DEFAULT NULL,
    p_nombre_estado_ruta VARCHAR(60) DEFAULT NULL,
    p_nombre_hito VARCHAR(150) DEFAULT NULL,
    p_nombre_parroquia_hito VARCHAR(80) DEFAULT NULL,
    p_nombre_estado_hito VARCHAR(60) DEFAULT NULL
)
RETURNS TABLE (
    entidad VARCHAR(150),
    promedio_calificacion NUMERIC,
    indice_seguridad_promedio NUMERIC,
    total_evaluaciones BIGINT
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Combinar resultados de rutas y hitos
    RETURN QUERY
    SELECT * FROM fn_reporte_calidad_ruta(
        p_tipo_documento, p_numero_documento, 
        p_nombre_ruta, p_nombre_municipio_ruta, p_nombre_estado_ruta
    )
    UNION ALL
    SELECT * FROM fn_reporte_calidad_hito(
        p_tipo_documento, p_numero_documento,
        p_nombre_hito, p_nombre_parroquia_hito, p_nombre_municipio_hito, p_nombre_estado_hito
    )
    ORDER BY promedio_calificacion DESC NULLS LAST;
END;
$$;

-- ============================================================
-- PERMISOS (ya definidos en security_roles.sql, aquí solo referencia)
-- GRANT SELECT ON v_reporte_afluencia_parroquia TO rutas_consulta;
-- GRANT SELECT ON v_reporte_incidencias_por_severidad TO rutas_consulta;
-- GRANT SELECT ON v_reporte_incidencias_detalle TO rutas_consulta;
-- GRANT SELECT ON v_reporte_calidad_rutas TO rutas_consulta;
-- GRANT SELECT ON v_reporte_calidad_hitos TO rutas_consulta;
-- GRANT EXECUTE ON FUNCTION fn_reporte_afluencia_parroquia(DATE, DATE) TO rutas_consulta;
-- GRANT EXECUTE ON FUNCTION fn_reporte_incidencias_por_severidad() TO rutas_consulta;
-- GRANT EXECUTE ON FUNCTION fn_reporte_calidad_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rutas_consulta;
-- GRANT EXECUTE ON FUNCTION fn_reporte_calidad_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR) TO rutas_consulta;
-- GRANT EXECUTE ON PROCEDURE sp_reporte_afluencia(DATE, DATE) TO rutas_consulta;
-- GRANT EXECUTE ON PROCEDURE sp_reporte_incidencias() TO rutas_consulta;
-- GRANT EXECUTE ON PROCEDURE sp_reporte_calidad(...) TO rutas_consulta;

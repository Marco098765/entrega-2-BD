-- ============================================================================
-- reportes.sql
-- Vistas para los 3 reportes.
-- Aquí van: CREATE VIEW ... (una vista por cada uno de los 3 reportes).
-- ============================================================================

-- =====================================================================
-- RutasVenezuela — Fase 4 — Vistas de Reportes y Dashboard
-- Requiere: DDL v5 + Fases 2 y 3
-- =====================================================================

-- =====================================================================
-- §A.0. DROP re-ejecutable
-- =====================================================================
DROP VIEW IF EXISTS v_dashboard_kpis CASCADE;
DROP VIEW IF EXISTS v_incidencia_panel CASCADE;
DROP VIEW IF EXISTS v_reporte_afluencia_parroquia CASCADE;
DROP VIEW IF EXISTS v_reporte_incidencias_por_severidad CASCADE;
DROP VIEW IF EXISTS v_reporte_incidencias_detalle CASCADE;
DROP VIEW IF EXISTS v_incidencias_activas_vencidas CASCADE;
DROP VIEW IF EXISTS v_reporte_calidad_rutas CASCADE;
DROP VIEW IF EXISTS v_reporte_calidad_hitos CASCADE;
DROP VIEW IF EXISTS v_hito_con_metricas CASCADE;
DROP VIEW IF EXISTS v_ruta_con_metricas CASCADE;
DROP VIEW IF EXISTS v_credenciales_detalle CASCADE;
DROP VIEW IF EXISTS v_experiencias_vigentes CASCADE;
DROP VIEW IF EXISTS v_eta_ruta_hito CASCADE;


-- =====================================================================
-- §A.1. Reporte 1 — Afluencia y Demanda por Parroquia
--        (Para rangos de fechas usar fn_reporte_afluencia_parroquia)
-- =====================================================================
CREATE OR REPLACE VIEW v_reporte_afluencia_parroquia AS
SELECT
    h.nombre_parroquia,
    h.nombre_municipio,
    h.nombre_estado,
    COUNT(vh.fecha_hora_visita) AS total_visitas,
    COUNT(DISTINCT vh.tipo_documento || '-' || vh.numero_documento) AS visitantes_distintos,
    CASE
        WHEN COUNT(vh.fecha_hora_visita) >= 100 THEN 'Alto'
        WHEN COUNT(vh.fecha_hora_visita) >= 30  THEN 'Medio'
        ELSE 'Bajo'
    END AS nivel_demanda
FROM hito h
LEFT JOIN visita_hito vh
    ON vh.nombre_hito      = h.nombre_hito
   AND vh.nombre_parroquia = h.nombre_parroquia
   AND vh.nombre_municipio = h.nombre_municipio
   AND vh.nombre_estado    = h.nombre_estado
GROUP BY h.nombre_parroquia, h.nombre_municipio, h.nombre_estado;


-- =====================================================================
-- §A.2. Reporte 2 — Incidencias y Tiempos de Respuesta
-- =====================================================================
CREATE OR REPLACE VIEW v_reporte_incidencias_por_severidad AS
SELECT
    nivel_severidad,
    COUNT(*)                                                           AS total_incidencias,
    COUNT(*) FILTER (WHERE estado_reporte = 'preliminar')              AS preliminares,
    COUNT(*) FILTER (WHERE estado_reporte = 'activo')                  AS activas,
    COUNT(*) FILTER (WHERE estado_reporte = 'resuelto')                AS resueltas,
    COUNT(*) FILTER (WHERE estado_reporte = 'rechazado')               AS rechazadas,
    AVG(fecha_hora_cierre - fecha_hora_deteccion)
        FILTER (WHERE estado_reporte = 'resuelto' AND fecha_hora_cierre IS NOT NULL)
                                                                       AS tiempo_promedio_resolucion
FROM incidencia
GROUP BY nivel_severidad;

CREATE OR REPLACE VIEW v_reporte_incidencias_detalle AS
SELECT
    i.numero_reporte,
    i.nivel_severidad,
    i.estado_reporte,
    i.tipo_incidencia,
    i.descripcion,
    i.fecha_hora_deteccion,
    i.fecha_estimada_resolucion,
    i.fecha_hora_confirmacion,
    i.fecha_hora_cierre,
    (i.fecha_hora_cierre - i.fecha_hora_deteccion) AS tiempo_resolucion,
    COALESCE(
        i.nombre_hito,
        i.nombre_via || ' (tramo ' || i.nro_tramo || ')'
    ) AS destino,
    i.rif_institucion_confirma,
    i.rif_institucion_cierra,
    (SELECT COUNT(*) FROM incidencia_prorroga p
     WHERE p.numero_reporte = i.numero_reporte) AS cantidad_prorrogas
FROM incidencia i;

CREATE OR REPLACE VIEW v_incidencias_activas_vencidas AS
SELECT
    i.numero_reporte,
    i.nivel_severidad,
    i.fecha_estimada_resolucion,
    (CURRENT_DATE - i.fecha_estimada_resolucion) AS dias_vencida,
    i.descripcion,
    COALESCE(i.nombre_hito, i.nombre_via) AS destino
FROM incidencia i
WHERE i.estado_reporte = 'activo'
  AND i.fecha_estimada_resolucion < CURRENT_DATE
  AND NOT EXISTS (
      SELECT 1 FROM incidencia_prorroga p
      WHERE p.numero_reporte = i.numero_reporte
        AND p.nueva_fecha_resolucion >= CURRENT_DATE
  );


-- =====================================================================
-- §A.3. Reporte 3 — Calidad Turística
-- =====================================================================
CREATE OR REPLACE VIEW v_reporte_calidad_rutas AS
SELECT
    r.nombre_ruta,
    r.nombre_municipio,
    r.nombre_estado,
    r.nivel_dificultad,
    COUNT(e.codigo_resena)                                                AS cantidad_evaluaciones,
    COALESCE(ROUND(AVG(e.calificacion)::NUMERIC, 2), 0)                   AS promedio_calificacion,
    COALESCE(ROUND(AVG(e.indice_seguridad)::NUMERIC, 2), 0)               AS promedio_seguridad,
    COUNT(e.codigo_resena) FILTER (WHERE e.calificacion = 5)              AS resenas_5_estrellas,
    COUNT(e.codigo_resena) FILTER (WHERE e.calificacion <= 2)             AS resenas_bajas
FROM ruta r
LEFT JOIN evaluacion e
    ON e.nombre_ruta           = r.nombre_ruta
   AND e.nombre_municipio_ruta = r.nombre_municipio
   AND e.nombre_estado_ruta    = r.nombre_estado
GROUP BY r.nombre_ruta, r.nombre_municipio, r.nombre_estado, r.nivel_dificultad;

CREATE OR REPLACE VIEW v_reporte_calidad_hitos AS
SELECT
    h.nombre_hito,
    h.nombre_parroquia,
    h.nombre_municipio,
    h.nombre_estado,
    h.estado_operativo,
    COUNT(e.codigo_resena)                                                AS cantidad_evaluaciones,
    COALESCE(ROUND(AVG(e.calificacion)::NUMERIC, 2), 0)                   AS promedio_calificacion,
    COALESCE(ROUND(AVG(e.indice_seguridad)::NUMERIC, 2), 0)               AS promedio_seguridad,
    COUNT(e.codigo_resena) FILTER (WHERE e.calificacion = 5)              AS resenas_5_estrellas,
    COUNT(e.codigo_resena) FILTER (WHERE e.calificacion <= 2)             AS resenas_bajas
FROM hito h
LEFT JOIN evaluacion e
    ON e.nombre_hito           = h.nombre_hito
   AND e.nombre_parroquia_hito = h.nombre_parroquia
   AND e.nombre_municipio_hito = h.nombre_municipio
   AND e.nombre_estado_hito    = h.nombre_estado
GROUP BY h.nombre_hito, h.nombre_parroquia, h.nombre_municipio,
         h.nombre_estado, h.estado_operativo;


-- =====================================================================
-- §A.4. Vistas enriquecidas por entidad
-- =====================================================================
CREATE OR REPLACE VIEW v_hito_con_metricas AS
SELECT
    h.nombre_hito,
    h.nombre_parroquia,
    h.nombre_municipio,
    h.nombre_estado,
    h.estado_operativo,
    h.libre_acceso,
    h.latitud,
    h.longitud,
    h.elevacion,
    COALESCE(ROUND(AVG(e.calificacion)::NUMERIC, 2), 0) AS promedio_calificacion,
    COALESCE(ROUND(AVG(e.indice_seguridad)::NUMERIC, 2), 0) AS promedio_seguridad,
    (SELECT COUNT(*) FROM visita_hito vh
     WHERE vh.nombre_hito = h.nombre_hito
       AND vh.nombre_parroquia = h.nombre_parroquia
       AND vh.nombre_municipio = h.nombre_municipio
       AND vh.nombre_estado = h.nombre_estado) AS total_visitas,
    (SELECT COUNT(*) FROM incidencia i
     WHERE i.nombre_hito = h.nombre_hito
       AND i.nombre_parroquia_hito = h.nombre_parroquia
       AND i.nombre_municipio_hito = h.nombre_municipio
       AND i.nombre_estado_hito = h.nombre_estado
       AND i.estado_reporte IN ('preliminar','activo')) AS incidencias_abiertas,
    (SELECT COUNT(*) FROM anclaje_ra a
     WHERE a.nombre_hito = h.nombre_hito
       AND a.nombre_parroquia = h.nombre_parroquia
       AND a.nombre_municipio = h.nombre_municipio
       AND a.nombre_estado = h.nombre_estado) AS total_anclajes_ra
FROM hito h
LEFT JOIN evaluacion e
    ON e.nombre_hito = h.nombre_hito
   AND e.nombre_parroquia_hito = h.nombre_parroquia
   AND e.nombre_municipio_hito = h.nombre_municipio
   AND e.nombre_estado_hito = h.nombre_estado
GROUP BY h.nombre_hito, h.nombre_parroquia, h.nombre_municipio,
         h.nombre_estado, h.estado_operativo, h.libre_acceso,
         h.latitud, h.longitud, h.elevacion;

CREATE OR REPLACE VIEW v_ruta_con_metricas AS
SELECT
    r.nombre_ruta,
    r.nombre_municipio,
    r.nombre_estado,
    r.descripcion,
    r.mejor_horario_inicio,
    r.nivel_dificultad,
    EXISTS (SELECT 1 FROM ruta_fija rf
            WHERE rf.nombre_ruta = r.nombre_ruta
              AND rf.nombre_municipio = r.nombre_municipio
              AND rf.nombre_estado = r.nombre_estado)                AS es_fija,
    (SELECT COUNT(*) FROM paso_ruta pr
     WHERE pr.nombre_ruta = r.nombre_ruta
       AND pr.nombre_municipio_ruta = r.nombre_municipio
       AND pr.nombre_estado_ruta = r.nombre_estado)                  AS total_pasos,
    (SELECT COUNT(*) FROM recorrido rc
     WHERE rc.nombre_ruta = r.nombre_ruta
       AND rc.nombre_municipio = r.nombre_municipio
       AND rc.nombre_estado = r.nombre_estado)                       AS total_recorridos,
    (SELECT COUNT(*) FROM recorrido rc
     WHERE rc.nombre_ruta = r.nombre_ruta
       AND rc.nombre_municipio = r.nombre_municipio
       AND rc.nombre_estado = r.nombre_estado
       AND rc.completado)                                             AS recorridos_completados,
    COALESCE(ROUND(AVG(e.calificacion)::NUMERIC, 2), 0)               AS promedio_calificacion,
    COALESCE(ROUND(AVG(e.indice_seguridad)::NUMERIC, 2), 0)           AS promedio_seguridad
FROM ruta r
LEFT JOIN evaluacion e
    ON e.nombre_ruta = r.nombre_ruta
   AND e.nombre_municipio_ruta = r.nombre_municipio
   AND e.nombre_estado_ruta = r.nombre_estado
GROUP BY r.nombre_ruta, r.nombre_municipio, r.nombre_estado,
         r.descripcion, r.mejor_horario_inicio, r.nivel_dificultad;

CREATE OR REPLACE VIEW v_credenciales_detalle AS
SELECT
    c.codigo_verificacion,
    c.tipo_documento,
    c.numero_documento,
    c.fecha_hora_visita,
    c.monto_abonado,
    c.cantidad_beneficiarios,
    c.estado_pase,
    c.fecha_hora_canje,
    COALESCE(
        'HITO: ' || c.nombre_hito,
        'COMERCIO: ' || c.rif_comercio
    ) AS destino,
    c.id_prestador,
    CASE
        WHEN c.estado_pase = 'emitido' AND c.fecha_hora_visita < CURRENT_TIMESTAMP
            THEN 'expirada_por_usar'
        WHEN c.estado_pase = 'emitido' AND c.fecha_hora_visita::date = CURRENT_DATE
            THEN 'para_hoy'
        WHEN c.estado_pase = 'emitido'
            THEN 'futura'
        ELSE c.estado_pase
    END AS situacion
FROM credencial_digital c;

CREATE OR REPLACE VIEW v_experiencias_vigentes AS
SELECT
    e.titulo,
    e.fecha_activacion,
    e.fecha_vencimiento,
    e.descripcion,
    e.precio_total,
    e.cupo_maximo,
    e.porcentaje_descuento,
    e.codigo_promocional,
    e.rif_comercio,
    e.nro_rtn_guia,
    e.nombre_ruta,
    e.nombre_municipio,
    e.nombre_estado,
    (CURRENT_DATE - e.fecha_activacion) AS dias_activa,
    (e.fecha_vencimiento - CURRENT_DATE) AS dias_restantes
FROM experiencia_promocional e
WHERE CURRENT_DATE BETWEEN e.fecha_activacion AND e.fecha_vencimiento;


-- =====================================================================
-- §A.5. ETA por Ruta-Hito (usa la función de Fase 2)
-- =====================================================================
CREATE OR REPLACE VIEW v_eta_ruta_hito AS
SELECT
    pr.nombre_ruta,
    pr.nombre_municipio_ruta,
    pr.nombre_estado_ruta,
    pr.nro_orden,
    pr.nombre_hito,
    pr.nombre_parroquia_hito,
    pr.nombre_municipio_hito,
    pr.nombre_estado_hito,
    fn_eta_ruta_hito(
        pr.nombre_ruta, pr.nombre_municipio_ruta, pr.nombre_estado_ruta,
        pr.nombre_hito, pr.nombre_parroquia_hito,
        pr.nombre_municipio_hito, pr.nombre_estado_hito
    ) AS eta_minutos
FROM paso_ruta pr
WHERE pr.nombre_hito IS NOT NULL;


-- =====================================================================
-- §A.6. Dashboard consolidado (una fila)
-- =====================================================================
CREATE OR REPLACE VIEW v_dashboard_kpis AS
SELECT
    (SELECT COUNT(*) FROM hito)                                                          AS total_hitos,
    (SELECT COUNT(*) FROM hito WHERE estado_operativo = 'disponible')                    AS hitos_disponibles,
    (SELECT COUNT(*) FROM ruta)                                                          AS total_rutas,
    (SELECT COUNT(*) FROM visitante)                                                     AS total_visitantes,
    (SELECT COUNT(*) FROM guia)                                                          AS total_guias,
    (SELECT COUNT(*) FROM comercio)                                                      AS total_comercios,
    (SELECT COUNT(*) FROM institucion)                                                   AS total_instituciones,
    (SELECT COUNT(*) FROM incidencia WHERE estado_reporte = 'preliminar')                AS incidencias_preliminares,
    (SELECT COUNT(*) FROM incidencia WHERE estado_reporte = 'activo')                    AS incidencias_activas,
    (SELECT COUNT(*) FROM incidencia WHERE estado_reporte = 'resuelto')                  AS incidencias_resueltas,
    (SELECT COUNT(*) FROM incidencia
     WHERE estado_reporte = 'activo' AND fecha_estimada_resolucion < CURRENT_DATE
       AND NOT EXISTS (SELECT 1 FROM incidencia_prorroga p
                       WHERE p.numero_reporte = incidencia.numero_reporte
                         AND p.nueva_fecha_resolucion >= CURRENT_DATE))                  AS incidencias_vencidas,
    (SELECT COALESCE(ROUND(AVG(calificacion)::NUMERIC, 2), 0) FROM evaluacion)           AS promedio_calificacion_global,
    (SELECT COALESCE(ROUND(AVG(indice_seguridad)::NUMERIC, 2), 0) FROM evaluacion)       AS promedio_seguridad_global,
    (SELECT COUNT(*) FROM credencial_digital WHERE estado_pase = 'emitido')              AS credenciales_emitidas,
    (SELECT COUNT(*) FROM credencial_digital WHERE estado_pase = 'canjeado')             AS credenciales_canjeadas,
    (SELECT COUNT(*) FROM credencial_digital WHERE estado_pase = 'vencido')              AS credenciales_vencidas,
    (SELECT COUNT(*) FROM experiencia_promocional
     WHERE CURRENT_DATE BETWEEN fecha_activacion AND fecha_vencimiento)                  AS experiencias_vigentes;


-- =====================================================================
-- §A.7. Vista de apoyo al Panel de Incidencias (W-05)
--        Expone destino, reportante, prórrogas y estado de vencimiento
--        sin requerir privilegios extra sobre guia/comercio.
-- =====================================================================
CREATE OR REPLACE VIEW v_incidencia_panel AS
SELECT
    i.numero_reporte,
    i.descripcion,
    i.tipo_incidencia,
    i.estado_reporte,
    i.nivel_severidad,
    i.fecha_hora_deteccion,
    i.fecha_estimada_resolucion,
    i.fecha_hora_confirmacion,
    i.fecha_hora_cierre,
    i.id_cuenta_genera,
    COALESCE(
        (SELECT v.nombres || ' ' || v.apellidos
           FROM visitante v
          WHERE v.id_cuenta = i.id_cuenta_genera),
        (SELECT g.nro_rtn
           FROM guia g
          WHERE g.id_cuenta = i.id_cuenta_genera),
        (SELECT co.razon_social
           FROM comercio co
          WHERE co.id_cuenta = i.id_cuenta_genera),
        (SELECT ins.denominacion_oficial
           FROM institucion ins
          WHERE ins.id_cuenta = i.id_cuenta_genera)
    )::VARCHAR AS reportante,
    (CASE WHEN i.nombre_hito IS NOT NULL THEN 'hito' ELSE 'tramo' END)::VARCHAR AS destino_tipo,
    COALESCE(
        i.nombre_hito::TEXT,
        i.nombre_via || ' (tramo ' || i.nro_tramo || ')'
    ) AS destino,
    i.nombre_hito,
    i.nombre_parroquia_hito,
    i.nombre_municipio_hito,
    i.nombre_estado_hito,
    i.nombre_via,
    i.nombre_municipio_via,
    i.nombre_estado_via,
    i.nro_tramo,
    i.rif_institucion_confirma,
    i.rif_institucion_cierra,
    (SELECT ins.denominacion_oficial
       FROM institucion ins
      WHERE ins.rif_institucional = i.rif_institucion_confirma)::VARCHAR AS institucion_confirma,
    (SELECT ins.denominacion_oficial
       FROM institucion ins
      WHERE ins.rif_institucional = i.rif_institucion_cierra)::VARCHAR  AS institucion_cierra,
    (SELECT COUNT(*)
       FROM incidencia_prorroga p
      WHERE p.numero_reporte = i.numero_reporte) AS cantidad_prorrogas,
    (SELECT MAX(p.nueva_fecha_resolucion)
       FROM incidencia_prorroga p
      WHERE p.numero_reporte = i.numero_reporte) AS ultima_prorroga,
    (i.fecha_estimada_resolucion < CURRENT_DATE) AS fecha_vencida,
    (
        i.estado_reporte = 'activo'
        AND i.fecha_estimada_resolucion < CURRENT_DATE
        AND NOT EXISTS (
            SELECT 1
              FROM incidencia_prorroga p
             WHERE p.numero_reporte = i.numero_reporte
               AND p.nueva_fecha_resolucion >= CURRENT_DATE
        )
    ) AS vencida,
    CASE
        WHEN i.estado_reporte = 'activo'
         AND i.fecha_estimada_resolucion < CURRENT_DATE
         AND NOT EXISTS (
             SELECT 1
               FROM incidencia_prorroga p
              WHERE p.numero_reporte = i.numero_reporte
                AND p.nueva_fecha_resolucion >= CURRENT_DATE
         )
        THEN (CURRENT_DATE - i.fecha_estimada_resolucion)
        ELSE NULL
    END AS dias_vencida,
    (i.fecha_hora_cierre - i.fecha_hora_deteccion) AS tiempo_resolucion
FROM incidencia i;
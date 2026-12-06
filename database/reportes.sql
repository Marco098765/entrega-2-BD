-- Hitos: página 2, 20 por página, ordenados por estado, buscando "museo"
SELECT * FROM fn_hito_listar('museo', 'estado_operativo', 'ASC', 2, 20);

-- Incidencias activas críticas de la primera página
SELECT * FROM fn_incidencia_listar(NULL, 'activo', 'critico', 'fecha_hora_deteccion', 'DESC', 1, 20);

-- Reporte 1 del año 2026
SELECT * FROM sp_reporte_afluencia('2026-01-01', '2026-12-31');

-- Dashboard completo
SELECT * FROM v_dashboard_kpis;
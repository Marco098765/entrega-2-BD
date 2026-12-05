// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';

export async function reporteIncidencias(req, res) {
  const data = await withRole('rol_institucion', async (client) => {
    const kpisRes = await client.query(
      `SELECT
          COUNT(*) AS total,
          COUNT(*) FILTER (WHERE estado_reporte = 'preliminar') AS preliminares,
          COUNT(*) FILTER (WHERE estado_reporte = 'activo')     AS activas,
          COUNT(*) FILTER (WHERE estado_reporte = 'resuelto')   AS resueltas,
          COUNT(*) FILTER (WHERE estado_reporte = 'rechazado')  AS rechazadas,
          COUNT(*) FILTER (
              WHERE estado_reporte = 'activo'
                AND fecha_estimada_resolucion < CURRENT_DATE
                AND NOT EXISTS (
                    SELECT 1
                      FROM incidencia_prorroga p
                     WHERE p.numero_reporte = incidencia.numero_reporte
                       AND p.nueva_fecha_resolucion >= CURRENT_DATE
                )
          ) AS vencidas,
          AVG(fecha_hora_cierre - fecha_hora_deteccion)
              FILTER (WHERE estado_reporte = 'resuelto' AND fecha_hora_cierre IS NOT NULL)
              AS tiempo_promedio_resolucion
        FROM incidencia`
    );

    const severidadRes = await client.query(
      `SELECT *
         FROM v_reporte_incidencias_por_severidad
        ORDER BY CASE nivel_severidad
                   WHEN 'critico' THEN 1
                   WHEN 'medio'   THEN 2
                   ELSE 3
                 END`
    );

    const funcionRes = await client.query('SELECT * FROM sp_reporte_incidencias()');

    const detalleRes = await client.query(
      `SELECT d.*,
              CASE WHEN i.nombre_hito IS NOT NULL THEN 'hito' ELSE 'tramo' END AS destino_tipo,
              (d.fecha_hora_confirmacion - d.fecha_hora_deteccion) AS tiempo_confirmacion,
              (d.fecha_hora_cierre - d.fecha_hora_confirmacion)    AS tiempo_cierre
         FROM v_reporte_incidencias_detalle d
         JOIN incidencia i ON i.numero_reporte = d.numero_reporte
        ORDER BY d.fecha_hora_deteccion DESC`
    );

    const vencidasRes = await client.query(
      `SELECT *
         FROM v_incidencias_activas_vencidas
        ORDER BY dias_vencida DESC, numero_reporte ASC`
    );

    const porTipoRes = await client.query(
      `SELECT tipo_incidencia, COUNT(*) AS total
         FROM incidencia
        GROUP BY tipo_incidencia
        ORDER BY total DESC, tipo_incidencia ASC`
    );

    const institucionesRes = await client.query(
      `SELECT rif_institucional, denominacion_oficial
         FROM institucion`
    );

    const instituciones = new Map(
      institucionesRes.rows.map((row) => [row.rif_institucional, row.denominacion_oficial])
    );

    const detalle = detalleRes.rows.map((row) => ({
      ...row,
      institucion_confirma: row.rif_institucion_confirma
        ? instituciones.get(row.rif_institucion_confirma) || row.rif_institucion_confirma
        : null,
      institucion_cierra: row.rif_institucion_cierra
        ? instituciones.get(row.rif_institucion_cierra) || row.rif_institucion_cierra
        : null,
    }));

    return {
      kpis: kpisRes.rows[0],
      resumenSeveridad: severidadRes.rows,
      resumenFuncion: funcionRes.rows,
      detalle,
      vencidas: vencidasRes.rows,
      porTipo: porTipoRes.rows,
    };
  });

  return res.json(data);
}

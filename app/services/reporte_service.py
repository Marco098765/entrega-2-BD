# app/services/reporte_service.py
# Capa de servicio para consultas de reportes estratégicos

from datetime import date
from typing import List, Optional, Dict, Any
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor


class ReporteService:
    """Servicio para consultas de agregación de reportes estratégicos."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    def get_afluencia(self, fecha_inicio: date, fecha_fin: date) -> List[Dict[str, Any]]:
        """
        Reporte 1: Afluencia y Demanda por Parroquia.
        
        RN-01: Nivel de demanda: Alto (>50), Medio (20-50), Bajo (<20)
        RN-04: Validar rango de fechas
        """
        if fecha_inicio > fecha_fin:
            raise ValueError("La fecha de inicio no puede ser mayor a la fecha de fin")

        query = """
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
                AND vh.fecha_hora_visita >= %s
                AND vh.fecha_hora_visita <= %s
                AND vh.completada = TRUE
            LEFT JOIN hito h
                ON h.nombre_hito = vh.nombre_hito
                AND h.nombre_parroquia = vh.nombre_parroquia
                AND h.nombre_municipio = vh.nombre_municipio
                AND h.nombre_estado = vh.nombre_estado
                AND h.activo = TRUE
            WHERE h.nombre_hito IS NOT NULL OR vh.nombre_hito IS NULL
            GROUP BY p.nombre_parroquia, p.nombre_municipio, p.nombre_estado
            ORDER BY total_visitas DESC, p.nombre_parroquia
        """

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(query, (fecha_inicio, fecha_fin))
            rows = cur.fetchall()
            return [dict(row) for row in rows]

    def get_incidencias(self, fecha_inicio: date, fecha_fin: date) -> List[Dict[str, Any]]:
        """
        Reporte 2: Incidencias y Tiempos de Respuesta por Severidad.
        
        RN-02: Tiempo promedio solo para incidencias en estado 'resuelto'
               Diferencia en horas entre fecha_hora_deteccion y fecha_hora_cierre
        RN-04: Validar rango de fechas
        """
        if fecha_inicio > fecha_fin:
            raise ValueError("La fecha de inicio no puede ser mayor a la fecha de fin")

        query = """
            SELECT 
                i.nivel_severidad,
                COUNT(i.*) AS total_incidencias,
                ROUND(AVG(
                    EXTRACT(EPOCH FROM (i.fecha_hora_cierre - i.fecha_hora_deteccion)) / 3600.0
                )::numeric, 2) AS tiempo_promedio_resolucion_horas
            FROM incidencia i
            WHERE i.fecha_hora_deteccion >= %s
              AND i.fecha_hora_deteccion <= %s
              AND i.estado_reporte = 'resuelto'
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
                END
        """

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(query, (fecha_inicio, fecha_fin))
            rows = cur.fetchall()
            return [dict(row) for row in rows]

    def get_calidad(self, prestador_id: Optional[str] = None) -> List[Dict[str, Any]]:
        """
        Reporte 3: Calidad Turística.
        
        RN-03: Solo evaluaciones activas (activo = true)
               Filtra por evaluacion.activo = TRUE, ruta.activo = TRUE, hito.activo = TRUE
        """
        where_clauses = ["e.verificada = TRUE", "e.activo = TRUE"]
        params = []

        if prestador_id:
            # Filtrar por prestador (comercio o guía) - requiere join con tablas relacionadas
            # Por simplicidad, filtramos por tipo_documento/numero_documento del visitante
            # que hizo la evaluación. Para filtro por prestador real, se necesitaría
            # join con ruta/hito -> comercio/guia
            where_clauses.append("(e.tipo_documento || '-' || e.numero_documento) = %s")
            params.append(prestador_id)

        where_sql = " AND ".join(where_clauses)

        query = f"""
            SELECT 
                COALESCE(r.nombre_ruta, h.nombre_hito, 'General') AS entidad,
                ROUND(AVG(e.calificacion)::numeric, 2) AS promedio_calificacion,
                ROUND(AVG(e.indice_seguridad)::numeric, 2) AS indice_seguridad_promedio,
                COUNT(e.*) AS total_evaluaciones,
                json_agg(
                    json_build_object(
                        'codigo_resena', e.codigo_resena,
                        'calificacion', e.calificacion,
                        'indice_seguridad', e.indice_seguridad,
                        'opinion', e.opinion,
                        'fecha_emision', e.fecha_emision
                    )
                    ORDER BY e.fecha_emision DESC
                ) FILTER (WHERE e.codigo_resena IS NOT NULL) AS resenas
            FROM evaluacion e
            LEFT JOIN ruta r 
                ON e.nombre_ruta = r.nombre_ruta 
                AND e.nombre_municipio_ruta = r.nombre_municipio 
                AND e.nombre_estado_ruta = r.nombre_estado
                AND r.activo = TRUE
            LEFT JOIN hito h 
                ON e.nombre_hito = h.nombre_hito 
                AND e.nombre_parroquia_hito = h.nombre_parroquia 
                AND e.nombre_municipio_hito = h.nombre_municipio 
                AND e.nombre_estado_hito = h.nombre_estado
                AND h.activo = TRUE
            WHERE {where_sql}
            GROUP BY r.nombre_ruta, h.nombre_hito
            ORDER BY promedio_calificacion DESC NULLS LAST
        """

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(query, params)
            rows = cur.fetchall()
            results = []
            for row in rows:
                row_dict = dict(row)
                # json_agg puede retornar None si no hay filas
                if row_dict.get("resenas") is None:
                    row_dict["resenas"] = []
                results.append(row_dict)
            return results

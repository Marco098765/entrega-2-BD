# app/services/recomendacion_service.py
# Servicio para el motor de recomendaciones de rutas.
# Módulo 010 - Valor Agregado (T-03)

from typing import List, Dict, Any
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor


class RecomendacionService:
    """Servicio para obtener recomendaciones de rutas personalizadas."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    def get_recomendaciones(self, tipo_documento: str, numero_documento: str) -> List[Dict[str, Any]]:
        """
        Obtiene rutas recomendadas para un visitante.
        
        Criterios (RF-03):
        1. Rutas fijas activas (activo = true)
        2. No completadas por el visitante
        3. Aptas para su perfil de accesibilidad (ej. silla de ruedas -> sin escalinatas)
        4. No cruzan por hitos con incidencia 'critica' activa
        """
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Consulta SQL compleja con CTEs para legibilidad
            cur.execute("""
                WITH 
                -- 1. Rutas fijas (RN-03: solo rutas activas = las que están en ruta_fija)
                rutas_candidatas AS (
                    SELECT r.nombre_ruta, r.nombre_municipio, r.nombre_estado, r.descripcion,
                           r.mejor_horario_inicio, r.nivel_dificultad
                    FROM ruta r
                    JOIN ruta_fija rf ON r.nombre_ruta = rf.nombre_ruta 
                        AND r.nombre_municipio = rf.nombre_municipio 
                        AND r.nombre_estado = rf.nombre_estado
                ),
                -- 2. Rutas completadas por el visitante
                rutas_completadas AS (
                    SELECT DISTINCT nombre_ruta, nombre_municipio, nombre_estado
                    FROM recorrido
                    WHERE tipo_documento = %s 
                      AND numero_documento = %s
                      AND completado = TRUE
                ),
                -- 3. Rutas con escalinatas (para filtrar accesibilidad)
                -- Usamos paso_ruta_tramo para conectar con tramo_via
                rutas_con_escalinata AS (
                    SELECT DISTINCT prt.nombre_ruta, prt.nombre_municipio_ruta AS nombre_municipio, prt.nombre_estado_ruta AS nombre_estado
                    FROM paso_ruta_tramo prt
                    JOIN tramo_via tv ON prt.nombre_via = tv.nombre_via
                        AND prt.nombre_municipio_via = tv.nombre_municipio_via
                        AND prt.nombre_estado_via = tv.nombre_estado_via
                        AND prt.nro_tramo = tv.nro_tramo
                    WHERE tv.tiene_escalinata = TRUE
                ),
                -- 4. Hitos con incidencia crítica activa
                hitos_con_incidencia_critica AS (
                    SELECT DISTINCT i.nombre_hito, i.nombre_parroquia_hito, i.nombre_municipio_hito, i.nombre_estado_hito
                    FROM incidencia i
                    WHERE i.estado_reporte = 'activo'
                      AND i.nivel_severidad = 'critico'
                      AND i.nombre_hito IS NOT NULL
                ),
                -- 5. Rutas que pasan por hitos con incidencia crítica
                rutas_con_hito_critico AS (
                    SELECT DISTINCT pr.nombre_ruta, pr.nombre_municipio_ruta AS nombre_municipio, pr.nombre_estado_ruta AS nombre_estado
                    FROM paso_ruta pr
                    JOIN hitos_con_incidencia_critica hic 
                        ON pr.nombre_hito = hic.nombre_hito
                        AND pr.nombre_parroquia_hito = hic.nombre_parroquia_hito
                        AND pr.nombre_municipio_hito = hic.nombre_municipio_hito
                        AND pr.nombre_estado_hito = hic.nombre_estado_hito
                    WHERE pr.nombre_hito IS NOT NULL
                ),
                -- 6. Necesidades de accesibilidad del visitante
                accesibilidad_visitante AS (
                    SELECT necesidad_accesibilidad
                    FROM visitante_accesibilidad
                    WHERE tipo_documento = %s AND numero_documento = %s
                )
                -- Consulta final: rutas candidatas menos excluidas
                SELECT rc.nombre_ruta, rc.nombre_municipio, rc.nombre_estado, rc.descripcion,
                       rc.mejor_horario_inicio, rc.nivel_dificultad
                FROM rutas_candidatas rc
                -- Excluir rutas completadas
                WHERE NOT EXISTS (
                    SELECT 1 FROM rutas_completadas rcomp
                    WHERE rcomp.nombre_ruta = rc.nombre_ruta
                      AND rcomp.nombre_municipio = rc.nombre_municipio
                      AND rcomp.nombre_estado = rc.nombre_estado
                )
                -- Excluir rutas con escalinatas si el visitante usa silla de ruedas
                AND NOT (
                    EXISTS (SELECT 1 FROM accesibilidad_visitante av WHERE av.necesidad_accesibilidad = 'silla_de_ruedas')
                    AND EXISTS (
                        SELECT 1 FROM rutas_con_escalinata rce
                        WHERE rce.nombre_ruta = rc.nombre_ruta
                          AND rce.nombre_municipio = rc.nombre_municipio
                          AND rce.nombre_estado = rc.nombre_estado
                    )
                )
                -- Excluir rutas con hitos que tienen incidencia crítica activa
                AND NOT EXISTS (
                    SELECT 1 FROM rutas_con_hito_critico rhc
                    WHERE rhc.nombre_ruta = rc.nombre_ruta
                      AND rhc.nombre_municipio = rc.nombre_municipio
                      AND rhc.nombre_estado = rc.nombre_estado
                )
                ORDER BY rc.nombre_ruta;
            """, (tipo_documento, numero_documento, tipo_documento, numero_documento))
            
            return [dict(row) for row in cur.fetchall()]

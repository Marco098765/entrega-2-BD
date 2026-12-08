# app/services/gamificacion_service.py
# Servicio para gamificación (perfil e insignias).
# Módulo 010 - Valor Agregado (T-04)

from typing import List, Dict, Any, Optional
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor


class GamificacionService:
    """Servicio para operaciones de gamificación."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    def get_perfil(self, visitante_id: int) -> Optional[Dict[str, Any]]:
        """
        Obtiene el perfil completo de gamificación del visitante.
        Incluye puntos, nivel, insignias y progreso al siguiente nivel.
        """
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Obtener perfil base
            cur.execute("""
                SELECT visitante_id, puntos_totales, nivel
                FROM perfil_gamificacion
                WHERE visitante_id = %s
            """, (visitante_id,))
            perfil_row = cur.fetchone()
            
            if not perfil_row:
                # Crear perfil si no existe (para visitantes nuevos)
                cur.execute("""
                    INSERT INTO perfil_gamificacion (visitante_id, puntos_totales, nivel)
                    VALUES (%s, 0, 'Novato')
                    RETURNING visitante_id, puntos_totales, nivel
                """, (visitante_id,))
                perfil_row = cur.fetchone()
            
            perfil = dict(perfil_row)
            
            # Obtener insignias del visitante
            cur.execute("""
                SELECT i.id, i.nombre, i.descripcion, i.puntos_requeridos, ui.fecha_obtencion
                FROM usuario_insignia ui
                JOIN insignia i ON ui.insignia_id = i.id
                WHERE ui.visitante_id = %s
                ORDER BY i.puntos_requeridos ASC
            """, (visitante_id,))
            insignias = [dict(row) for row in cur.fetchall()]
            
            # Calcular progreso al siguiente nivel
            puntos_actuales = perfil["puntos_totales"]
            cur.execute("""
                SELECT id, nombre, puntos_requeridos
                FROM insignia
                WHERE puntos_requeridos > %s
                ORDER BY puntos_requeridos ASC
                LIMIT 1
            """, (puntos_actuales,))
            siguiente_nivel = cur.fetchone()
            
            progreso = None
            if siguiente_nivel:
                puntos_requeridos = siguiente_nivel["puntos_requeridos"]
                puntos_faltantes = puntos_requeridos - puntos_actuales
                # Encontrar el nivel anterior para calcular porcentaje
                cur.execute("""
                    SELECT puntos_requeridos
                    FROM insignia
                    WHERE puntos_requeridos <= %s
                    ORDER BY puntos_requeridos DESC
                    LIMIT 1
                """, (puntos_actuales,))
                nivel_anterior = cur.fetchone()
                puntos_base = nivel_anterior["puntos_requeridos"] if nivel_anterior else 0
                rango = puntos_requeridos - puntos_base
                porcentaje = int(((puntos_actuales - puntos_base) / rango) * 100) if rango > 0 else 0
                
                progreso = {
                    "nombre_siguiente": siguiente_nivel["nombre"],
                    "puntos_requeridos": puntos_requeridos,
                    "puntos_faltantes": puntos_faltantes,
                    "porcentaje": min(porcentaje, 100)
                }
            
            return {
                "visitante_id": perfil["visitante_id"],
                "puntos_totales": perfil["puntos_totales"],
                "nivel": perfil["nivel"],
                "insignias": insignias,
                "progreso_siguiente_nivel": progreso
            }

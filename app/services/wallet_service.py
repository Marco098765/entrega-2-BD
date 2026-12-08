# app/services/wallet_service.py
# Servicio para la billetera digital (Wallet) unificada.
# Módulo 010 - Valor Agregado (T-04)

from typing import Dict, List, Any
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor


class WalletService:
    """Servicio para obtener la wallet unificada del visitante."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    def get_wallet(self, tipo_documento: str, numero_documento: str) -> Dict[str, List[Dict[str, Any]]]:
        """
        Obtiene la wallet del visitante con:
        - Credenciales en estado 'emitido' (RN-05)
        - Experiencias promocionales vigentes (fecha_vencimiento >= hoy) (RN-05)
        """
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Obtener id_cuenta del visitante
            cur.execute("""
                SELECT id_cuenta FROM visitante
                WHERE tipo_documento = %s AND numero_documento = %s
            """, (tipo_documento, numero_documento))
            visitor_row = cur.fetchone()
            
            if not visitor_row:
                return {"credenciales": [], "experiencias_promocionales": []}
            
            visitante_id = visitor_row["id_cuenta"]
            
            # 1. Credenciales en estado 'emitido'
            cur.execute("""
                SELECT 
                    id,
                    codigo_verificacion,
                    fecha_hora_programada,
                    monto,
                    beneficiarios,
                    estado,
                    fecha_hora_canje,
                    hito_id,
                    nombre_parroquia_hito,
                    nombre_municipio_hito,
                    nombre_estado_hito,
                    rif_comercio,
                    nro_rtn_guia,
                    codigo_licencia_guia
                FROM credencial_digital
                WHERE visitante_id = %s
                  AND estado = 'emitido'
                  AND activo = TRUE
                ORDER BY fecha_hora_programada ASC
            """, (visitante_id,))
            credenciales = [dict(row) for row in cur.fetchall()]
            
            # 2. Experiencias promocionales vigentes (fecha_vencimiento >= CURRENT_DATE)
            cur.execute("""
                SELECT 
                    ep.titulo,
                    ep.fecha_activacion,
                    ep.descripcion,
                    ep.precio_total,
                    ep.cupo_maximo,
                    ep.porcentaje_descuento,
                    ep.fecha_vencimiento,
                    ep.codigo_promocional,
                    ep.rif_comercio,
                    ep.nro_rtn_guia,
                    ep.codigo_licencia_guia,
                    ep.nombre_ruta,
                    ep.nombre_municipio,
                    ep.nombre_estado
                FROM experiencia_promocional ep
                WHERE ep.fecha_vencimiento >= CURRENT_DATE
                  AND ep.fecha_activacion <= CURRENT_DATE
                ORDER BY ep.fecha_vencimiento ASC
            """)
            experiencias = [dict(row) for row in cur.fetchall()]
            
            return {
                "credenciales": credenciales,
                "experiencias_promocionales": experiencias
            }

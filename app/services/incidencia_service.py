# backend/app/services/incidencia_service.py
# Capa de servicio para operaciones de incidencias (lógica de negocio + acceso a BD)

from decimal import Decimal
from typing import List, Optional
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.schemas.incidencia import (
    IncidenciaCreate, IncidenciaUpdate, IncidenciaResponse
)


class IncidenciaService:
    """Servicio para operaciones CRUD y consultas de incidencias."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    # ============================================================
    # MÉTODOS AUXILIARES PRIVADOS
    # ============================================================

    def _row_to_incidencia_response(self, row: dict) -> IncidenciaResponse:
        """Convierte una fila de BD a IncidenciaResponse."""
        return IncidenciaResponse(
            numero_reporte=row["numero_reporte"],
            fecha_deteccion=row["fecha_deteccion"],
            fecha_estimada_resolucion=row["fecha_estimada_resolucion"],
            narrativa=row["narrativa"],
            estado_reporte=row["estado_reporte"],
            severidad=row["severidad"],
            fecha_cierre=row.get("fecha_cierre"),
            nombre_hito=row.get("nombre_hito"),
            nombre_parroquia_hito=row.get("nombre_parroquia_hito"),
            nombre_municipio_hito=row.get("nombre_municipio_hito"),
            nombre_estado_hito=row.get("nombre_estado_hito"),
            tramo_via_id=row.get("tramo_via_id"),
            usuario_reporta_id=row["usuario_reporta_id"],
            institucion_cierra_rif=row.get("institucion_cierra_rif"),
            activo=row["activo"],
            fecha_registro=row.get("fecha_registro"),
        )

    # ============================================================
    # CRUD BÁSICO
    # ============================================================

    def create(self, incidencia: IncidenciaCreate) -> IncidenciaResponse:
        """Crea una nueva incidencia."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Insertar incidencia con campos compuestos del hito
            cur.execute("""
                INSERT INTO incidencia (
                    fecha_deteccion, fecha_estimada_resolucion, narrativa,
                    estado_reporte, severidad, nombre_hito, nombre_parroquia_hito,
                    nombre_municipio_hito, nombre_estado_hito, tramo_via_id,
                    usuario_reporta_id, institucion_cierra_rif, activo
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                incidencia.fecha_deteccion,
                incidencia.fecha_estimada_resolucion,
                incidencia.narrativa,
                incidencia.estado_reporte or 'preliminar',
                incidencia.severidad,
                incidencia.nombre_hito,
                incidencia.nombre_parroquia_hito,
                incidencia.nombre_municipio_hito,
                incidencia.nombre_estado_hito,
                incidencia.tramo_via_id,
                incidencia.usuario_reporta_id,
                incidencia.institucion_cierra_rif,
                incidencia.activo
            ))
            row = cur.fetchone()
            return self._row_to_incidencia_response(row)

    def get_by_id(self, numero_reporte: int) -> Optional[IncidenciaResponse]:
        """Obtiene una incidencia por su número de reporte."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM incidencia
                WHERE numero_reporte = %s
            """, (numero_reporte,))
            row = cur.fetchone()
            if not row:
                return None
            return self._row_to_incidencia_response(row)

    def list(
        self,
        search: Optional[str] = None,
        estado: Optional[str] = None,
        severidad: Optional[str] = None,
        activo: Optional[bool] = None,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "numero_reporte",
        order_dir: str = "desc"
    ) -> tuple:
        """Lista incidencias con paginación, búsqueda y ordenamiento."""
        offset = (page - 1) * page_size
        where_clauses = []
        params = []

        if search:
            where_clauses.append("(narrativa ILIKE %s OR severidad = %s)")
            params.extend([f"%{search}%", severidad] if severidad else [f"%{search}%"])
        if estado:
            where_clauses.append("estado_reporte = %s")
            params.append(estado)
        if severidad:
            where_clauses.append("severidad = %s")
            params.append(severidad)
        if activo is not None:
            where_clauses.append("activo = %s")
            params.append(activo)

        # Contar total
        where_sql = " AND ".join(where_clauses) if where_clauses else "TRUE"
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(f"SELECT COUNT(*) as total FROM incidencia WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            # Resultados paginados
            cur.execute(f"""
                SELECT * FROM incidencia
                WHERE {where_sql}
                ORDER BY {order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            results = [self._row_to_incidencia_response(row) for row in rows]
            return results, total

    def update(self, numero_reporte: int, incidencia: IncidenciaUpdate) -> Optional[IncidenciaResponse]:
        """Actualiza una incidencia (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe
            cur.execute("SELECT * FROM incidencia WHERE numero_reporte = %s", (numero_reporte,))
            existing = cur.fetchone()
            if not existing:
                return None

            # Construir UPDATE dinámico
            update_fields = []
            update_values = []

            if incidencia.fecha_deteccion is not None:
                update_fields.append("fecha_deteccion = %s")
                update_values.append(incidencia.fecha_deteccion)
            if incidencia.fecha_estimada_resolucion is not None:
                update_fields.append("fecha_estimada_resolucion = %s")
                update_values.append(incidencia.fecha_estimada_resolucion)
            if incidencia.narrativa is not None:
                update_fields.append("narrativa = %s")
                update_values.append(incidencia.narrativa)
            if incidencia.severidad is not None:
                update_fields.append("severidad = %s")
                update_values.append(incidencia.severidad)
            if incidencia.estado_reporte is not None:
                update_fields.append("estado_reporte = %s")
                update_values.append(incidencia.estado_reporte)
            if incidencia.nombre_hito is not None:
                update_fields.append("nombre_hito = %s")
                update_values.append(incidencia.nombre_hito)
            if incidencia.nombre_parroquia_hito is not None:
                update_fields.append("nombre_parroquia_hito = %s")
                update_values.append(incidencia.nombre_parroquia_hito)
            if incidencia.nombre_municipio_hito is not None:
                update_fields.append("nombre_municipio_hito = %s")
                update_values.append(incidencia.nombre_municipio_hito)
            if incidencia.nombre_estado_hito is not None:
                update_fields.append("nombre_estado_hito = %s")
                update_values.append(incidencia.nombre_estado_hito)
            if incidencia.tramo_via_id is not None:
                update_fields.append("tramo_via_id = %s")
                update_values.append(incidencia.tramo_via_id)
            if incidencia.institucion_cierra_rif is not None:
                update_fields.append("institucion_cierra_rif = %s")
                update_values.append(incidencia.institucion_cierra_rif)
            if incidencia.activo is not None:
                update_fields.append("activo = %s")
                update_values.append(incidencia.activo)

            if not update_fields:
                return existing

            update_values.append(numero_reporte)
            cur.execute(f"""
                UPDATE incidencia SET {', '.join(update_fields)}
                WHERE numero_reporte = %s
            """, update_values)

            return self.get_by_id(numero_reporte)

    def delete(self, numero_reporte: int) -> bool:
        """Borra lógico: setea activo = FALSE."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE incidencia SET activo = FALSE
                WHERE numero_reporte = %s
            """, (numero_reporte,))
            return cur.rowcount > 0

    # ============================================================
    # CONSULTAS ESPECIALES
    # ============================================================

    def list_by_estatus(self, estado: str, activo: bool = True) -> List[IncidenciaResponse]:
        """Lista incidencias por estado y activo."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM incidencia
                WHERE estado_reporte = %s AND activo = %s
            """, (estado, activo))
            rows = cur.fetchall()
            return [self._row_to_incidencia_response(row) for row in rows]

    def list_by_usuario(self, usuario_reporta_id: int) -> List[IncidenciaResponse]:
        """Lista incidencias reportadas por un usuario específico."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM incidencia
                WHERE usuario_reporta_id = %s
            """, (usuario_reporta_id,))
            rows = cur.fetchall()
            return [self._row_to_incidencia_response(row) for row in rows]

    def list_activas_vencidas(self) -> List[IncidenciaResponse]:
        """Lista incidencias activas cuya fecha estimada venció sin prórroga."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM incidencia
                WHERE activo = TRUE
                  AND fecha_estimada_resolucion < CURRENT_DATE
                  AND NOT EXISTS (
                      SELECT 1 FROM incidencia_prorroga
                      WHERE numero_reporte = incidencia.numero_reporte
                        AND nueva_fecha_resolucion >= CURRENT_DATE
                  )
            """)
            rows = cur.fetchall()
            return [self._row_to_incidencia_response(row) for row in rows]
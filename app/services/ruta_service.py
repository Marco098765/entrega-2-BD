# backend/app/services/ruta_service.py
# Capa de servicio para operaciones de Rutas Turísticas (lógica de negocio + acceso a BD)

from typing import List, Optional, Tuple
from datetime import time
from decimal import Decimal
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.schemas.ruta import (
    RutaCreate, RutaUpdate, RutaResponse, RutaListResponse, PasoCreate, PasoResponse
)


class RutaService:
    """Servicio para operaciones CRUD de rutas turísticas."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    # ============================================================
    # MÉTODOS AUXILIARES PRIVADOS
    # ============================================================

    def _row_to_paso_response(self, row: dict) -> PasoResponse:
        """Convierte una fila de BD a PasoResponse."""
        return PasoResponse(
            ruta_id=row["ruta_id"],
            nro_orden=row["nro_orden"],
            hito_id=row["hito_id"],
            parada_id=row["parada_id"]
        )

    def _fetch_pasos(self, cursor, ruta_id: int) -> List[PasoResponse]:
        """Obtiene los pasos ordenados de una ruta."""
        cursor.execute("""
            SELECT ruta_id, nro_orden, hito_id, parada_id
            FROM ruta_paso
            WHERE ruta_id = %s
            ORDER BY nro_orden ASC
        """, (ruta_id,))
        return [self._row_to_paso_response(row) for row in cursor.fetchall()]

    def _row_to_ruta_response(self, row: dict, pasos: Optional[List[PasoResponse]] = None) -> RutaResponse:
        """Convierte una fila de BD a RutaResponse."""
        return RutaResponse(
            id=row["id"],
            nombre=row["nombre"],
            municipio_origen_id=row["municipio_origen_id"],
            tipo=row["tipo"],
            duracion_estimada=row["duracion_estimada"],
            mejor_horario=row["mejor_horario"],
            nivel_dificultad=row["nivel_dificultad"],
            activo=row["activo"],
            pasos=pasos if pasos is not None else []
        )

    # ============================================================
    # CRUD BÁSICO
    # ============================================================

    def create(self, ruta: RutaCreate) -> RutaResponse:
        """Crea una ruta y sus pasos en una sola transacción (atomicidad).

        Si falla cualquier paso, se hace rollback de toda la operación.
        """
        # Desactivar autocommit para manejar la transacción explícita
        autocommit_was = self.db.autocommit
        self.db.autocommit = False
        try:
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                # Insertar ruta
                cur.execute("""
                    INSERT INTO ruta (
                        nombre, municipio_origen_id, tipo, duracion_estimada,
                        mejor_horario, nivel_dificultad, activo
                    ) VALUES (%s, %s, %s, %s, %s, %s, TRUE)
                    RETURNING *
                """, (
                    ruta.nombre, ruta.municipio_origen_id, ruta.tipo,
                    ruta.duracion_estimada, ruta.mejor_horario, ruta.nivel_dificultad
                ))
                row = cur.fetchone()
                ruta_id = row["id"]

                # Insertar pasos (mínimo 2, validado por Pydantic min_length=2)
                for paso in ruta.pasos:
                    cur.execute("""
                        INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
                        VALUES (%s, %s, %s, %s)
                    """, (ruta_id, paso.nro_orden, paso.hito_id, paso.parada_id))

            # Commit de la transacción
            self.db.commit()
            return self.get_by_id(ruta_id)
        except Exception:
            self.db.rollback()
            raise
        finally:
            self.db.autocommit = autocommit_was

    def get_by_id(self, ruta_id: int) -> Optional[RutaResponse]:
        """Obtiene una ruta por su ID con sus pasos ordenados."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM ruta WHERE id = %s", (ruta_id,))
            row = cur.fetchone()
            if not row:
                return None

            pasos = self._fetch_pasos(cur, ruta_id)
            return self._row_to_ruta_response(row, pasos)

    def list(
        self,
        search: Optional[str] = None,
        tipo: Optional[str] = None,
        nivel_dificultad: Optional[str] = None,
        activo: bool = True,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "nombre_ruta",
        order_dir: str = "asc"
    ) -> Tuple[List[RutaResponse], int]:
        """Lista rutas con paginación, búsqueda y ordenamiento."""
        # Validar order_by para prevenir inyección SQL
        allowed_order_fields = {
            "id", "nombre_ruta", "municipio_origen_id", "tipo",
            "duracion_estimada", "mejor_horario", "nivel_dificultad", "activo"
        }
        if order_by not in allowed_order_fields:
            order_by = "nombre_ruta"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = []
        params = []

        if activo:
            where_clauses.append("r.activo = TRUE")
        if search:
            where_clauses.append("r.nombre ILIKE %s")
            params.append(f"%{search}%")
        if tipo:
            where_clauses.append("r.tipo = %s")
            params.append(tipo)
        if nivel_dificultad:
            where_clauses.append("r.nivel_dificultad = %s")
            params.append(nivel_dificultad)

        where_sql = " AND ".join(where_clauses) if where_clauses else "TRUE"

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Total count
            cur.execute(f"SELECT COUNT(*) as total FROM ruta r WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            # Paginated results
            cur.execute(f"""
                SELECT r.* FROM ruta r
                WHERE {where_sql}
                ORDER BY r.{order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            results = []
            for row in rows:
                pasos = self._fetch_pasos(cur, row["id"])
                results.append(self._row_to_ruta_response(row, pasos))

            return results, total

    def update(self, ruta_id: int, ruta_update: RutaUpdate) -> Optional[RutaResponse]:
        """Actualiza una ruta (campos parciales) y opcionalmente reemplaza sus pasos."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe
            cur.execute("SELECT * FROM ruta WHERE id = %s", (ruta_id,))
            existing = cur.fetchone()
            if not existing:
                return None

            # Construir UPDATE dinámico
            update_fields = []
            update_values = []

            if ruta_update.nombre is not None:
                update_fields.append("nombre = %s")
                update_values.append(ruta_update.nombre)
            if ruta_update.municipio_origen_id is not None:
                update_fields.append("municipio_origen_id = %s")
                update_values.append(ruta_update.municipio_origen_id)
            if ruta_update.tipo is not None:
                update_fields.append("tipo = %s")
                update_values.append(ruta_update.tipo)
            if ruta_update.duracion_estimada is not None:
                update_fields.append("duracion_estimada = %s")
                update_values.append(ruta_update.duracion_estimada)
            if ruta_update.mejor_horario is not None:
                update_fields.append("mejor_horario = %s")
                update_values.append(ruta_update.mejor_horario)
            if ruta_update.nivel_dificultad is not None:
                update_fields.append("nivel_dificultad = %s")
                update_values.append(ruta_update.nivel_dificultad)

            if update_fields:
                update_values.append(ruta_id)
                cur.execute(f"""
                    UPDATE ruta SET {', '.join(update_fields)}
                    WHERE id = %s
                """, update_values)

            # Reemplazar pasos si se proporcionaron (reordenar la secuencia)
            if ruta_update.pasos is not None:
                cur.execute("DELETE FROM ruta_paso WHERE ruta_id = %s", (ruta_id,))
                for paso in ruta_update.pasos:
                    cur.execute("""
                        INSERT INTO ruta_paso (ruta_id, nro_orden, hito_id, parada_id)
                        VALUES (%s, %s, %s, %s)
                    """, (ruta_id, paso.nro_orden, paso.hito_id, paso.parada_id))

            return self.get_by_id(ruta_id)

    def delete(self, ruta_id: int) -> bool:
        """Borra lógicamente una ruta (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE ruta SET activo = FALSE
                WHERE id = %s
                RETURNING id
            """, (ruta_id,))
            return cur.fetchone() is not None

    def get_rutas_by_municipio(self, nombre_estado: str, nombre_municipio: str) -> List[dict]:
        """Obtiene nombres de rutas para un municipio/estado (para select cascada)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT nombre_ruta FROM ruta 
                WHERE nombre_municipio = %s AND nombre_estado = %s
                ORDER BY nombre_ruta
            """, (nombre_municipio, nombre_estado))
            return [{"nombre_ruta": row["nombre_ruta"]} for row in cur.fetchall()]

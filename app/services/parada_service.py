# backend/app/services/parada_service.py
# Capa de servicio para operaciones de paradas de transporte (lógica de negocio + acceso a BD)

from typing import List, Optional, Tuple
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.schemas.parada import (
    ParadaCreate, ParadaUpdate, ParadaResponse, EquipamientoBase
)


class ParadaService:
    """Servicio para operaciones CRUD de paradas de transporte."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    def _row_to_parada_response(self, row: dict, equipamiento: Optional[dict] = None, via: Optional[dict] = None) -> ParadaResponse:
        """Convierte una fila de BD a ParadaResponse."""
        return ParadaResponse(
            id=row["id"],
            codigo_oficial=row["codigo_oficial"],
            nombre=row["nombre"],
            modalidad=row["modalidad"],
            tarifa_basica=row["tarifa_basica"],
            accesible=row["accesible"],
            lat=row["lat"],
            long=row["long"],
            elev=row["elev"],
            hora_apertura=row["hora_apertura"],
            hora_cierre=row["hora_cierre"],
            estado_operativo=row["estado_operativo"],
            frecuencia=row["frecuencia"],
            aforo_maximo=row["aforo_maximo"],
            activo=row["activo"],
            via_id=row.get("via_id"),
            equipamiento=equipamiento,
            via=via
        )

    # ============================================================
    # CRUD BÁSICO
    # ============================================================

    def create(self, parada: ParadaCreate) -> ParadaResponse:
        """Crea una nueva parada con su equipamiento opcional."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                INSERT INTO parada_transporte (
                    codigo_oficial, nombre, modalidad, tarifa_basica, accesible,
                    lat, long, elev, hora_apertura, hora_cierre, estado_operativo,
                    frecuencia, aforo_maximo, via_id
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                parada.codigo_oficial, parada.nombre, parada.modalidad, parada.tarifa_basica,
                parada.accesible, parada.lat, parada.long, parada.elev,
                parada.hora_apertura, parada.hora_cierre, parada.estado_operativo,
                parada.frecuencia, parada.aforo_maximo, parada.via_id
            ))
            row = cur.fetchone()

            # Insertar equipamiento si se proporcionó
            equipamiento = None
            if parada.equipamiento is not None:
                cur.execute("""
                    INSERT INTO equipamiento_parada (parada_id, tiene_techo, tiene_iluminacion,
                            tiene_taquilla, tiene_vigilancia, tiene_estacionamiento, tiene_bicicletero)
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    RETURNING *
                """, (row["id"], parada.equipamiento.tiene_techo, parada.equipamiento.tiene_iluminacion,
                      parada.equipamiento.tiene_taquilla, parada.equipamiento.tiene_vigilancia,
                      parada.equipamiento.tiene_estacionamiento, parada.equipamiento.tiene_bicicletero))
                equip_row = cur.fetchone()
                equipamiento = dict(equip_row) if equip_row else None

            # Obtener datos de vía
            cur.execute("SELECT * FROM via WHERE id = %s", (parada.via_id,))
            via_row = cur.fetchone()
            via = dict(via_row) if via_row else None

            return self._row_to_parada_response(row, equipamiento, via)

    def get_by_id(self, parada_id: int) -> Optional[ParadaResponse]:
        """Obtiene una parada por su ID."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM parada_transporte WHERE id = %s AND activo = TRUE", (parada_id,))
            row = cur.fetchone()
            if not row:
                return None

            # Obtener equipamiento
            cur.execute("SELECT * FROM equipamiento_parada WHERE parada_id = %s", (parada_id,))
            equip_row = cur.fetchone()
            equipamiento = dict(equip_row) if equip_row else None

            # Obtener vía
            cur.execute("SELECT * FROM via WHERE id = %s", (row["via_id"],))
            via_row = cur.fetchone()
            via = dict(via_row) if via_row else None

            return self._row_to_parada_response(row, equipamiento, via)

    def list(
        self,
        search: Optional[str] = None,
        estado_operativo: Optional[str] = None,
        modalidad: Optional[str] = None,
        activo: bool = True,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "nombre",
        order_dir: str = "asc"
    ) -> Tuple[List[ParadaResponse], int]:
        """Lista paradas con paginación, búsqueda y ordenamiento."""
        # Validar order_by para prevenir inyección SQL
        allowed_order_fields = {
            "nombre", "codigo_oficial", "modalidad", "estado_operativo",
            "tarifa_basica", "accesible", "lat", "long", "elev",
            "frecuencia", "aforo_maximo", "activo"
        }
        if order_by not in allowed_order_fields:
            order_by = "nombre"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = ["p.activo = TRUE"]
        params = []

        if search:
            where_clauses.append("(p.nombre ILIKE %s OR p.codigo_oficial ILIKE %s)")
            params.extend([f"%{search}%", f"%{search}%"])
        if estado_operativo:
            where_clauses.append("p.estado_operativo = %s")
            params.append(estado_operativo)
        if modalidad:
            where_clauses.append("p.modalidad = %s")
            params.append(modalidad)

        where_sql = " AND ".join(where_clauses)

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Total count
            cur.execute(f"SELECT COUNT(*) as total FROM parada_transporte p WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            # Paginated results
            cur.execute(f"""
                SELECT p.* FROM parada_transporte p
                WHERE {where_sql}
                ORDER BY p.{order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            results = []
            for row in rows:
                cur.execute("SELECT * FROM equipamiento_parada WHERE parada_id = %s", (row["id"],))
                equip_row = cur.fetchone()
                cur.execute("SELECT * FROM via WHERE id = %s", (row["via_id"],))
                via_row = cur.fetchone()

                equipamiento = dict(equip_row) if equip_row else None
                via = dict(via_row) if via_row else None
                results.append(self._row_to_parada_response(row, equipamiento, via))

            return results, total

    def update(self, parada_id: int, parada_update: ParadaUpdate) -> Optional[ParadaResponse]:
        """Actualiza una parada (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe
            cur.execute("SELECT * FROM parada_transporte WHERE id = %s", (parada_id,))
            existing = cur.fetchone()
            if not existing:
                return None

            # Construir UPDATE dinámico
            update_fields = []
            update_values = []

            if parada_update.codigo_oficial is not None:
                update_fields.append("codigo_oficial = %s")
                update_values.append(parada_update.codigo_oficial)
            if parada_update.nombre is not None:
                update_fields.append("nombre = %s")
                update_values.append(parada_update.nombre)
            if parada_update.modalidad is not None:
                update_fields.append("modalidad = %s")
                update_values.append(parada_update.modalidad)
            if parada_update.tarifa_basica is not None:
                update_fields.append("tarifa_basica = %s")
                update_values.append(parada_update.tarifa_basica)
            if parada_update.accesible is not None:
                update_fields.append("accesible = %s")
                update_values.append(parada_update.accesible)
            if parada_update.lat is not None:
                update_fields.append("lat = %s")
                update_values.append(parada_update.lat)
            if parada_update.long is not None:
                update_fields.append("long = %s")
                update_values.append(parada_update.long)
            if parada_update.elev is not None:
                update_fields.append("elev = %s")
                update_values.append(parada_update.elev)
            if parada_update.hora_apertura is not None:
                update_fields.append("hora_apertura = %s")
                update_values.append(parada_update.hora_apertura)
            if parada_update.hora_cierre is not None:
                update_fields.append("hora_cierre = %s")
                update_values.append(parada_update.hora_cierre)
            if parada_update.estado_operativo is not None:
                update_fields.append("estado_operativo = %s")
                update_values.append(parada_update.estado_operativo)
            if parada_update.frecuencia is not None:
                update_fields.append("frecuencia = %s")
                update_values.append(parada_update.frecuencia)
            if parada_update.aforo_maximo is not None:
                update_fields.append("aforo_maximo = %s")
                update_values.append(parada_update.aforo_maximo)
            if parada_update.via_id is not None:
                update_fields.append("via_id = %s")
                update_values.append(parada_update.via_id)

            if update_fields:
                update_values.append(parada_id)
                cur.execute(f"""
                    UPDATE parada_transporte SET {', '.join(update_fields)}
                    WHERE id = %s
                """, update_values)

            # Actualizar equipamiento si se proporcionó
            if parada_update.equipamiento is not None:
                cur.execute("""
                    INSERT INTO equipamiento_parada (parada_id, tiene_techo, tiene_iluminacion,
                            tiene_taquilla, tiene_vigilancia, tiene_estacionamiento, tiene_bicicletero)
                    VALUES (%s, %s, %s, %s, %s, %s, %s)
                    ON CONFLICT (parada_id) DO UPDATE SET
                        tiene_techo = EXCLUDED.tiene_techo,
                        tiene_iluminacion = EXCLUDED.tiene_iluminacion,
                        tiene_taquilla = EXCLUDED.tiene_taquilla,
                        tiene_vigilancia = EXCLUDED.tiene_vigilancia,
                        tiene_estacionamiento = EXCLUDED.tiene_estacionamiento,
                        tiene_bicicletero = EXCLUDED.tiene_bicicletero
                """, (parada_id, parada_update.equipamiento.tiene_techo, parada_update.equipamiento.tiene_iluminacion,
                      parada_update.equipamiento.tiene_taquilla, parada_update.equipamiento.tiene_vigilancia,
                      parada_update.equipamiento.tiene_estacionamiento, parada_update.equipamiento.tiene_bicicletero))

            return self.get_by_id(parada_id)

    def delete(self, parada_id: int) -> bool:
        """Borra lógicamente una parada (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE parada_transporte SET activo = FALSE
                WHERE id = %s
                RETURNING id
            """, (parada_id,))
            return cur.fetchone() is not None
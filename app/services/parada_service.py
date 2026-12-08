# backend/app/services/parada_service.py
# Capa de servicio para operaciones de paradas de transporte (lógica de negocio + acceso a BD)

from typing import List, Optional, Tuple
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.schemas.parada import (
    ParadaCreate, ParadaUpdate, ParadaResponse, EquipamientoResponse, ViaResponse
)


class ParadaService:
    """Servicio para operaciones CRUD de paradas de transporte."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    def _row_to_parada_response(self, row: dict, via: Optional[dict] = None) -> ParadaResponse:
        """Convierte una fila de BD a ParadaResponse."""
        # Equipamiento está en la misma tabla parada_transporte
        equipamiento = EquipamientoResponse(
            tiene_techo=row.get("tiene_techo", False),
            tiene_iluminacion=row.get("tiene_iluminacion", False),
            tiene_taquilla=row.get("tiene_taquilla", False),
            tiene_vigilancia=row.get("tiene_vigilancia", False),
            tiene_estacionamiento=row.get("tiene_estacionamiento", False),
            tiene_resguardo_bicicletas=row.get("tiene_resguardo_bicicletas", False)
        )

        via_response = None
        if via:
            via_response = ViaResponse(
                nombre_via=via.get("nombre_via"),
                nombre_municipio=via.get("nombre_municipio"),
                nombre_estado=via.get("nombre_estado"),
                nro_tramo=via.get("nro_tramo"),
                tipo_via=via.get("tipo_via"),
                estado_operativo=via.get("estado_operativo"),
                condicion_terreno=via.get("condicion_terreno"),
                longitud_m=float(via.get("longitud_m")) if via.get("longitud_m") else None
            )

        return ParadaResponse(
            cod_terminal=row["cod_terminal"],
            nombre=row["nombre"],
            modalidad=row["modalidad"],
            tarifa_basica=row["tarifa_basica"],
            nivel_accesibilidad=row["nivel_accesibilidad"],
            latitud=row["latitud"],
            longitud=row["longitud"],
            elevacion=row["elevacion"],
            hora_apertura=row["hora_apertura"],
            hora_cierre=row["hora_cierre"],
            estado_disponibilidad=row["estado_disponibilidad"],
            frecuencia_paso_min=row["frecuencia_paso_min"],
            aforo_maximo=row["aforo_maximo"],
            activo=row.get("activo", True),
            equipamiento=equipamiento,
            via=via_response
        )

    # ============================================================
    # CRUD BÁSICO
    # ============================================================

    def create(self, parada: ParadaCreate) -> ParadaResponse:
        """Crea una nueva parada con su equipamiento y vía asociada opcional."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Insertar parada
            cur.execute("""
                INSERT INTO parada_transporte (
                    cod_terminal, nombre, modalidad, tarifa_basica, nivel_accesibilidad,
                    latitud, longitud, elevacion, hora_apertura, hora_cierre, estado_disponibilidad,
                    frecuencia_paso_min, aforo_maximo,
                    tiene_techo, tiene_iluminacion, tiene_taquilla, tiene_vigilancia,
                    tiene_estacionamiento, tiene_resguardo_bicicletas
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                parada.codigo_oficial, parada.nombre, parada.modalidad.value, parada.tarifa_basica,
                parada.nivel_accesibilidad.value, parada.latitud, parada.longitud, parada.elevacion,
                parada.hora_apertura, parada.hora_cierre, parada.estado_disponibilidad.value,
                parada.frecuencia_paso_min, parada.aforo_maximo,
                parada.tiene_techo, parada.tiene_iluminacion, parada.tiene_taquilla,
                parada.tiene_vigilancia, parada.tiene_estacionamiento, parada.tiene_resguardo_bicicletas
            ))
            row = cur.fetchone()

            # Asociar vía si se proporcionó
            via = None
            if parada.nombre_via and parada.nombre_municipio_via and parada.nombre_estado_via and parada.nro_tramo:
                # Verificar que la vía existe
                cur.execute("""
                    SELECT v.*, tv.nro_tramo, tv.condicion_terreno, tv.longitud_m
                    FROM via v
                    JOIN tramo_via tv ON tv.nombre_via = v.nombre_via
                        AND tv.nombre_municipio_via = v.nombre_municipio
                        AND tv.nombre_estado_via = v.nombre_estado
                    WHERE v.nombre_via = %s AND v.nombre_municipio = %s AND v.nombre_estado = %s
                    AND tv.nro_tramo = %s
                """, (parada.nombre_via, parada.nombre_municipio_via, parada.nombre_estado_via, parada.nro_tramo))
                via_row = cur.fetchone()
                if via_row:
                    via = dict(via_row)
                    # Insertar en parada_via
                    cur.execute("""
                        INSERT INTO parada_via (cod_terminal, nombre_via, nombre_municipio, nombre_estado)
                        VALUES (%s, %s, %s, %s)
                    """, (parada.codigo_oficial, parada.nombre_via, parada.nombre_municipio_via, parada.nombre_estado_via))

            return self._row_to_parada_response(dict(row), via)

    def get_by_id(self, cod_terminal: str) -> Optional[ParadaResponse]:
        """Obtiene una parada por su código de terminal."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM parada_transporte WHERE cod_terminal = %s", (cod_terminal,))
            row = cur.fetchone()
            if not row:
                return None

            # Obtener vía asociada a través de parada_via
            cur.execute("""
                SELECT v.*, tv.nro_tramo, tv.condicion_terreno, tv.longitud_m
                FROM via v
                JOIN tramo_via tv ON tv.nombre_via = v.nombre_via
                    AND tv.nombre_municipio_via = v.nombre_municipio
                    AND tv.nombre_estado_via = v.nombre_estado
                JOIN parada_via pv ON pv.nombre_via = v.nombre_via
                    AND pv.nombre_municipio = v.nombre_municipio
                    AND pv.nombre_estado = v.nombre_estado
                WHERE pv.cod_terminal = %s
                LIMIT 1
            """, (cod_terminal,))
            via_row = cur.fetchone()
            via = dict(via_row) if via_row else None

            return self._row_to_parada_response(dict(row), via)

    def list(
        self,
        search: Optional[str] = None,
        estado_disponibilidad: Optional[str] = None,
        modalidad: Optional[str] = None,
        nivel_accesibilidad: Optional[str] = None,
        activo: bool = True,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "nombre",
        order_dir: str = "asc"
    ) -> Tuple[List[ParadaResponse], int]:
        """Lista paradas con paginación, búsqueda y ordenamiento."""
        # Validar order_by para prevenir inyección SQL
        allowed_order_fields = {
            "nombre", "cod_terminal", "modalidad", "estado_disponibilidad",
            "tarifa_basica", "nivel_accesibilidad", "latitud", "longitud", "elevacion",
            "frecuencia_paso_min", "aforo_maximo", "activo"
        }
        if order_by not in allowed_order_fields:
            order_by = "nombre"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = []
        params = []

        if activo is not None:
            where_clauses.append("p.activo = %s")
            params.append(activo)

        if search:
            where_clauses.append("(p.nombre ILIKE %s OR p.cod_terminal ILIKE %s)")
            params.extend([f"%{search}%", f"%{search}%"])
        if estado_disponibilidad:
            where_clauses.append("p.estado_disponibilidad = %s")
            params.append(estado_disponibilidad)
        if modalidad:
            where_clauses.append("p.modalidad = %s")
            params.append(modalidad)
        if nivel_accesibilidad:
            where_clauses.append("p.nivel_accesibilidad = %s")
            params.append(nivel_accesibilidad)

        where_sql = " AND ".join(where_clauses) if where_clauses else "1=1"

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Total count
            cur.execute(f"SELECT COUNT(*) as total FROM parada_transporte p WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            # Paginated results con JOIN a vía
            cur.execute(f"""
                SELECT p.*,
                       v.nombre_via, v.nombre_municipio as via_municipio, v.nombre_estado as via_estado,
                       v.tipo_via, v.estado_operativo as via_estado_operativo,
                       tv.nro_tramo, tv.condicion_terreno, tv.longitud_m
                FROM parada_transporte p
                LEFT JOIN parada_via pv ON pv.cod_terminal = p.cod_terminal
                LEFT JOIN via v ON v.nombre_via = pv.nombre_via
                    AND v.nombre_municipio = pv.nombre_municipio
                    AND v.nombre_estado = pv.nombre_estado
                LEFT JOIN tramo_via tv ON tv.nombre_via = v.nombre_via
                    AND tv.nombre_municipio_via = v.nombre_municipio
                    AND tv.nombre_estado_via = v.nombre_estado
                WHERE {where_sql}
                ORDER BY p.{order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            results = []
            for row in rows:
                row_dict = dict(row)
                # Extraer datos de vía
                via = None
                if row_dict.get("nombre_via"):
                    via = {
                        "nombre_via": row_dict.get("nombre_via"),
                        "nombre_municipio": row_dict.get("via_municipio"),
                        "nombre_estado": row_dict.get("via_estado"),
                        "tipo_via": row_dict.get("tipo_via"),
                        "estado_operativo": row_dict.get("via_estado_operativo"),
                        "nro_tramo": row_dict.get("nro_tramo"),
                        "condicion_terreno": row_dict.get("condicion_terreno"),
                        "longitud_m": row_dict.get("longitud_m")
                    }
                results.append(self._row_to_parada_response(row_dict, via))

            return results, total

    def update(self, cod_terminal: str, parada_update: ParadaUpdate) -> Optional[ParadaResponse]:
        """Actualiza una parada (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe
            cur.execute("SELECT * FROM parada_transporte WHERE cod_terminal = %s", (cod_terminal,))
            existing = cur.fetchone()
            if not existing:
                return None

            # Construir UPDATE dinámico
            update_fields = []
            update_values = []

            field_mapping = {
                "nombre": "nombre",
                "modalidad": "modalidad",
                "tarifa_basica": "tarifa_basica",
                "nivel_accesibilidad": "nivel_accesibilidad",
                "latitud": "latitud",
                "longitud": "longitud",
                "elevacion": "elevacion",
                "hora_apertura": "hora_apertura",
                "hora_cierre": "hora_cierre",
                "estado_disponibilidad": "estado_disponibilidad",
                "frecuencia_paso_min": "frecuencia_paso_min",
                "aforo_maximo": "aforo_maximo",
                "tiene_techo": "tiene_techo",
                "tiene_iluminacion": "tiene_iluminacion",
                "tiene_taquilla": "tiene_taquilla",
                "tiene_vigilancia": "tiene_vigilancia",
                "tiene_estacionamiento": "tiene_estacionamiento",
                "tiene_resguardo_bicicletas": "tiene_resguardo_bicicletas"
            }

            for field, db_col in field_mapping.items():
                value = getattr(parada_update, field, None)
                if value is not None:
                    if hasattr(value, 'value'):  # Enum
                        value = value.value
                    update_fields.append(f"{db_col} = %s")
                    update_values.append(value)

            if update_fields:
                update_values.append(cod_terminal)
                cur.execute(f"""
                    UPDATE parada_transporte SET {', '.join(update_fields)}
                    WHERE cod_terminal = %s
                """, update_values)

            # Actualizar asociación de vía si se proporcionó
            if parada_update.nombre_via is not None or parada_update.nombre_municipio_via is not None \
                    or parada_update.nombre_estado_via is not None or parada_update.nro_tramo is not None:
                # Eliminar asociación anterior
                cur.execute("DELETE FROM parada_via WHERE cod_terminal = %s", (cod_terminal,))
                # Insertar nueva si se proporcionaron todos los campos requeridos
                if parada_update.nombre_via and parada_update.nombre_municipio_via \
                        and parada_update.nombre_estado_via and parada_update.nro_tramo:
                    cur.execute("""
                        INSERT INTO parada_via (cod_terminal, nombre_via, nombre_municipio, nombre_estado)
                        VALUES (%s, %s, %s, %s)
                    """, (cod_terminal, parada_update.nombre_via, parada_update.nombre_municipio_via,
                          parada_update.nombre_estado_via))

            return self.get_by_id(cod_terminal)

    def delete(self, cod_terminal: str) -> bool:
        """Borra lógicamente una parada (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE parada_transporte SET activo = FALSE
                WHERE cod_terminal = %s
                RETURNING cod_terminal
            """, (cod_terminal,))
            return cur.fetchone() is not None
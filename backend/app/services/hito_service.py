# backend/app/services/hito_service.py
# Capa de servicio para operaciones de hitos (lógica de negocio + acceso a BD)

from decimal import Decimal
from typing import List, Optional, Tuple
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.schemas.hito import (
    HitoCreate, HitoUpdate, HitoResponse,
    HorarioVisitaCreate, HorarioVisitaResponse,
    AnclajeRACreate, AnclajeRAResponse,
    HitoCercanoParams, HitoCercanoResponse
)


class HitoService:
    """Servicio para operaciones CRUD y consultas de hitos."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    # ============================================================
    # MÉTODOS AUXILIARES PRIVADOS
    # ============================================================

    def _row_to_hito_response(self, row: dict) -> HitoResponse:
        """Convierte una fila de BD a HitoResponse."""
        return HitoResponse(
            nombre_hito=row["nombre_hito"],
            nombre_parroquia=row["nombre_parroquia"],
            nombre_municipio=row["nombre_municipio"],
            nombre_estado=row["nombre_estado"],
            descripcion=row["descripcion"],
            estado_operativo=row["estado_operativo"],
            libre_acceso=row["libre_acceso"],
            estado_conservacion=row["estado_conservacion"],
            activo=row["activo"],
            latitud=row["latitud"],
            longitud=row["longitud"],
            elevacion=row["elevacion"],
            categorias=row.get("categorias", []),
            horarios=row.get("horarios", []),
            anclajes_ra=row.get("anclajes_ra", [])
        )

    def _fetch_categorias(self, cursor, nombre_hito: str, parroquia: str, municipio: str, estado: str) -> List[str]:
        """Obtiene las categorías de un hito."""
        cursor.execute("""
            SELECT nombre_categoria FROM hito_categoria
            WHERE nombre_hito = %s AND nombre_parroquia = %s
              AND nombre_municipio = %s AND nombre_estado = %s
            ORDER BY nombre_categoria
        """, (nombre_hito, parroquia, municipio, estado))
        return [row["nombre_categoria"] for row in cursor.fetchall()]

    def _fetch_horarios(self, cursor, nombre_hito: str, parroquia: str, municipio: str, estado: str) -> List[HorarioVisitaResponse]:
        """Obtiene los horarios de un hito."""
        cursor.execute("""
            SELECT dia_semana, hora_apertura, hora_cierre FROM horario_visita
            WHERE nombre_hito = %s AND nombre_parroquia = %s
              AND nombre_municipio = %s AND nombre_estado = %s
            ORDER BY 
                CASE dia_semana 
                    WHEN 'lunes' THEN 1 WHEN 'martes' THEN 2 WHEN 'miercoles' THEN 3
                    WHEN 'jueves' THEN 4 WHEN 'viernes' THEN 5 WHEN 'sabado' THEN 6
                    WHEN 'domingo' THEN 7 END,
                hora_apertura
        """, (nombre_hito, parroquia, municipio, estado))
        return [
            HorarioVisitaResponse(
                dia_semana=row["dia_semana"],
                hora_apertura=row["hora_apertura"],
                hora_cierre=row["hora_cierre"]
            )
            for row in cursor.fetchall()
        ]

    def _fetch_anclajes(self, cursor, nombre_hito: str, parroquia: str, municipio: str, estado: str) -> List[AnclajeRAResponse]:
        """Obtiene los puntos de anclaje AR de un hito."""
        cursor.execute("""
            SELECT nro_anclaje, latitud, longitud, altitud, azimut, inclinacion,
                   rotacion, id_recurso_3d, radio_activacion_m, escala
            FROM anclaje_ra
            WHERE nombre_hito = %s AND nombre_parroquia = %s
              AND nombre_municipio = %s AND nombre_estado = %s
            ORDER BY nro_anclaje
        """, (nombre_hito, parroquia, municipio, estado))
        return [
            AnclajeRAResponse(
                nro_anclaje=row["nro_anclaje"],
                latitud=row["latitud"],
                longitud=row["longitud"],
                altitud=row["altitud"],
                azimut=row["azimut"],
                inclinacion=row["inclinacion"],
                rotacion=row["rotacion"],
                id_recurso_3d=row["id_recurso_3d"],
                radio_activacion_m=row["radio_activacion_m"],
                escala=row["escala"]
            )
            for row in cursor.fetchall()
        ]

    # ============================================================
    # CRUD BÁSICO
    # ============================================================

    def create(self, hito: HitoCreate) -> HitoResponse:
        """Crea un nuevo hito con sus categorías y horarios."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Insertar hito
            cur.execute("""
                INSERT INTO hito (
                    nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
                    descripcion, estado_operativo, libre_acceso, estado_conservacion,
                    latitud, longitud, elevacion
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                hito.nombre_hito, hito.nombre_parroquia, hito.nombre_municipio, hito.nombre_estado,
                hito.descripcion, hito.estado_operativo, hito.libre_acceso, hito.estado_conservacion,
                hito.latitud, hito.longitud, hito.elevacion
            ))
            row = cur.fetchone()

            # Insertar categorías
            for cat in hito.categorias:
                cur.execute("""
                    INSERT INTO hito_categoria (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_categoria)
                    VALUES (%s, %s, %s, %s, %s)
                """, (hito.nombre_hito, hito.nombre_parroquia, hito.nombre_municipio, hito.nombre_estado, cat))

            # Insertar horarios si los hay
            if hito.horarios:
                for hor in hito.horarios:
                    cur.execute("""
                        INSERT INTO horario_visita (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, dia_semana, hora_apertura, hora_cierre)
                        VALUES (%s, %s, %s, %s, %s, %s, %s)
                    """, (hito.nombre_hito, hito.nombre_parroquia, hito.nombre_municipio, hito.nombre_estado,
                          hor.dia_semana, hor.hora_apertura, hor.hora_cierre))

            # Obtener datos completos para respuesta
            return self.get_by_id(hito.nombre_hito, hito.nombre_parroquia, hito.nombre_municipio, hito.nombre_estado)

    def get_by_id(self, nombre_hito: str, nombre_parroquia: str, nombre_municipio: str, nombre_estado: str) -> Optional[HitoResponse]:
        """Obtiene un hito por su clave primaria compuesta."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM hito
                WHERE nombre_hito = %s AND nombre_parroquia = %s
                  AND nombre_municipio = %s AND nombre_estado = %s
            """, (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado))
            row = cur.fetchone()
            if not row:
                return None

            categorias = self._fetch_categorias(cur, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
            horarios = self._fetch_horarios(cur, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
            anclajes = self._fetch_anclajes(cur, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)

            row["categorias"] = categorias
            row["horarios"] = horarios
            row["anclajes_ra"] = anclajes
            return self._row_to_hito_response(row)

    def list(
        self,
        search: Optional[str] = None,
        estado: Optional[str] = None,
        municipio: Optional[str] = None,
        parroquia: Optional[str] = None,
        estado_operativo: Optional[str] = None,
        libre_acceso: Optional[bool] = None,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "nombre_hito",
        order_dir: str = "asc"
    ) -> Tuple[List[HitoResponse], int]:
        """Lista hitos con paginación, búsqueda y ordenamiento."""
        # Validar order_by para prevenir inyección SQL
        allowed_order_fields = {
            "nombre_hito", "nombre_parroquia", "nombre_municipio", "nombre_estado",
            "estado_operativo", "libre_acceso", "activo", "latitud", "longitud", "elevacion"
        }
        if order_by not in allowed_order_fields:
            order_by = "nombre_hito"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = ["h.activo = TRUE"]
        params = []

        if search:
            where_clauses.append("(h.nombre_hito ILIKE %s OR h.descripcion ILIKE %s)")
            params.extend([f"%{search}%", f"%{search}%"])
        if estado:
            where_clauses.append("h.nombre_estado = %s")
            params.append(estado)
        if municipio:
            where_clauses.append("h.nombre_municipio = %s")
            params.append(municipio)
        if parroquia:
            where_clauses.append("h.nombre_parroquia = %s")
            params.append(parroquia)
        if estado_operativo:
            where_clauses.append("h.estado_operativo = %s")
            params.append(estado_operativo)
        if libre_acceso is not None:
            where_clauses.append("h.libre_acceso = %s")
            params.append(libre_acceso)

        where_sql = " AND ".join(where_clauses)

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Total count
            cur.execute(f"SELECT COUNT(*) as total FROM hito h WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            # Paginated results
            cur.execute(f"""
                SELECT h.* FROM hito h
                WHERE {where_sql}
                ORDER BY h.{order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            results = []
            for row in rows:
                categorias = self._fetch_categorias(cur, row["nombre_hito"], row["nombre_parroquia"],
                                                    row["nombre_municipio"], row["nombre_estado"])
                horarios = self._fetch_horarios(cur, row["nombre_hito"], row["nombre_parroquia"],
                                                row["nombre_municipio"], row["nombre_estado"])
                row["categorias"] = categorias
                row["horarios"] = horarios
                row["anclajes_ra"] = []
                results.append(self._row_to_hito_response(row))

            return results, total

    def update(self, nombre_hito: str, nombre_parroquia: str, nombre_municipio: str, nombre_estado: str,
               hito_update: HitoUpdate) -> Optional[HitoResponse]:
        """Actualiza un hito (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe
            cur.execute("""
                SELECT * FROM hito
                WHERE nombre_hito = %s AND nombre_parroquia = %s
                  AND nombre_municipio = %s AND nombre_estado = %s
            """, (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado))
            existing = cur.fetchone()
            if not existing:
                return None

            # Construir UPDATE dinámico
            update_fields = []
            update_values = []

            if hito_update.descripcion is not None:
                update_fields.append("descripcion = %s")
                update_values.append(hito_update.descripcion)
            if hito_update.estado_operativo is not None:
                update_fields.append("estado_operativo = %s")
                update_values.append(hito_update.estado_operativo)
            if hito_update.libre_acceso is not None:
                update_fields.append("libre_acceso = %s")
                update_values.append(hito_update.libre_acceso)
            if hito_update.estado_conservacion is not None:
                update_fields.append("estado_conservacion = %s")
                update_values.append(hito_update.estado_conservacion)
            if hito_update.latitud is not None:
                update_fields.append("latitud = %s")
                update_values.append(hito_update.latitud)
            if hito_update.longitud is not None:
                update_fields.append("longitud = %s")
                update_values.append(hito_update.longitud)
            if hito_update.elevacion is not None:
                update_fields.append("elevacion = %s")
                update_values.append(hito_update.elevacion)

            if update_fields:
                update_values.extend([nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado])
                cur.execute(f"""
                    UPDATE hito SET {', '.join(update_fields)}
                    WHERE nombre_hito = %s AND nombre_parroquia = %s
                      AND nombre_municipio = %s AND nombre_estado = %s
                """, update_values)

            # Actualizar categorías si se proporcionaron
            if hito_update.categorias is not None:
                cur.execute("""
                    DELETE FROM hito_categoria
                    WHERE nombre_hito = %s AND nombre_parroquia = %s
                      AND nombre_municipio = %s AND nombre_estado = %s
                """, (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado))
                for cat in hito_update.categorias:
                    cur.execute("""
                        INSERT INTO hito_categoria (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_categoria)
                        VALUES (%s, %s, %s, %s, %s)
                    """, (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, cat))

            # Actualizar horarios si se proporcionaron
            if hito_update.horarios is not None:
                cur.execute("""
                    DELETE FROM horario_visita
                    WHERE nombre_hito = %s AND nombre_parroquia = %s
                      AND nombre_municipio = %s AND nombre_estado = %s
                """, (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado))
                for hor in hito_update.horarios:
                    cur.execute("""
                        INSERT INTO horario_visita (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, dia_semana, hora_apertura, hora_cierre)
                        VALUES (%s, %s, %s, %s, %s, %s, %s)
                    """, (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
                          hor.dia_semana, hor.hora_apertura, hor.hora_cierre))

            return self.get_by_id(nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)

    def delete(self, nombre_hito: str, nombre_parroquia: str, nombre_municipio: str, nombre_estado: str) -> bool:
        """Borra lógicamente un hito (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE hito SET activo = FALSE
                WHERE nombre_hito = %s AND nombre_parroquia = %s
                  AND nombre_municipio = %s AND nombre_estado = %s
                RETURNING nombre_hito
            """, (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado))
            return cur.fetchone() is not None

    # ============================================================
    # CONSULTAS ESPECIALES
    # ============================================================

    def cercanos(self, params: HitoCercanoParams) -> List[HitoCercanoResponse]:
        """Busca hitos cercanos usando la función Haversine."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT 
                    h.nombre_hito, h.nombre_parroquia, h.nombre_municipio, h.nombre_estado,
                    h.estado_operativo, h.libre_acceso, h.latitud, h.longitud, h.elevacion,
                    calcular_distancia_haversine(%s, %s, h.latitud, h.longitud) AS distancia_metros
                FROM hito h
                WHERE h.activo = TRUE
                  AND calcular_distancia_haversine(%s, %s, h.latitud, h.longitud) <= %s
                ORDER BY distancia_metros ASC
            """, (params.latitud, params.longitud, params.latitud, params.longitud, params.radio))
            
            rows = cur.fetchall()
            results = []
            for row in rows:
                categorias = self._fetch_categorias(cur, row["nombre_hito"], row["nombre_parroquia"],
                                                    row["nombre_municipio"], row["nombre_estado"])
                results.append(HitoCercanoResponse(
                    nombre_hito=row["nombre_hito"],
                    nombre_parroquia=row["nombre_parroquia"],
                    nombre_municipio=row["nombre_municipio"],
                    nombre_estado=row["nombre_estado"],
                    estado_operativo=row["estado_operativo"],
                    libre_acceso=row["libre_acceso"],
                    latitud=row["latitud"],
                    longitud=row["longitud"],
                    elevacion=row["elevacion"],
                    distancia_metros=row["distancia_metros"],
                    categorias=categorias
                ))
            return results
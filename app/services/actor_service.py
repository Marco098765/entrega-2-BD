# backend/app/services/actor_service.py
# Capa de servicio para operaciones CRUD de actores

from typing import List, Optional, Tuple, Dict, Any
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor


class ActorService:
    """Servicio para operaciones CRUD de actores (visitante, guia, comercio, institucion)."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    # ============================================================
    # VISITANTE
    # ============================================================

    def create_visitante(self, data: Dict[str, Any]) -> Dict[str, Any]:
        """Crea un nuevo visitante."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                INSERT INTO visitante (
                    tipo_documento, numero_documento, nombres, apellidos,
                    pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo,
                    password_hash, activo, id_cuenta
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                data["tipo_documento"], data["numero_documento"], data["nombres"], data["apellidos"],
                data["pais_origen"], data["idioma_nativo"], data["telefono_emergencia"], data["grupo_sanguineo"],
                data["password_hash"], data.get("activo", True), data["id_cuenta"]
            ))
            return dict(cur.fetchone())

    def get_visitante(self, tipo_documento: str, numero_documento: str) -> Optional[Dict[str, Any]]:
        """Obtiene un visitante por su clave primaria."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM visitante
                WHERE tipo_documento = %s AND numero_documento = %s
            """, (tipo_documento, numero_documento))
            row = cur.fetchone()
            return dict(row) if row else None

    def list_visitantes(
        self,
        search: Optional[str] = None,
        activo: Optional[bool] = None,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "nombres",
        order_dir: str = "asc"
    ) -> Tuple[List[Dict[str, Any]], int]:
        """Lista visitantes con paginación, búsqueda y ordenamiento."""
        allowed_order_fields = {
            "tipo_documento", "numero_documento", "nombres", "apellidos",
            "pais_origen", "idioma_nativo", "puntos_experiencia", "activo"
        }
        if order_by not in allowed_order_fields:
            order_by = "nombres"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = ["1=1"]
        params = []

        if search:
            where_clauses.append("(nombres ILIKE %s OR apellidos ILIKE %s OR numero_documento ILIKE %s)")
            params.extend([f"%{search}%"] * 3)
        if activo is not None:
            where_clauses.append("activo = %s")
            params.append(activo)

        where_sql = " AND ".join(where_clauses)

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Total count
            cur.execute(f"SELECT COUNT(*) as total FROM visitante WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            # Paginated results
            cur.execute(f"""
                SELECT * FROM visitante
                WHERE {where_sql}
                ORDER BY {order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            return [dict(row) for row in rows], total

    def update_visitante(
        self, 
        tipo_documento: str, 
        numero_documento: str, 
        update_data: Dict[str, Any]
    ) -> Optional[Dict[str, Any]]:
        """Actualiza un visitante (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe
            cur.execute("""
                SELECT * FROM visitante
                WHERE tipo_documento = %s AND numero_documento = %s
            """, (tipo_documento, numero_documento))
            existing = cur.fetchone()
            if not existing:
                return None

            # Construir UPDATE dinámico
            update_fields = []
            update_values = []

            field_mapping = {
                "nombres": "nombres",
                "apellidos": "apellidos",
                "pais_origen": "pais_origen",
                "idioma_nativo": "idioma_nativo",
                "telefono_emergencia": "telefono_emergencia",
                "grupo_sanguineo": "grupo_sanguineo",
                "password_hash": "password_hash",
                "activo": "activo",
            }

            for key, db_field in field_mapping.items():
                if key in update_data:
                    update_fields.append(f"{db_field} = %s")
                    update_values.append(update_data[key])

            if update_fields:
                update_values.extend([tipo_documento, numero_documento])
                cur.execute(f"""
                    UPDATE visitante SET {', '.join(update_fields)}
                    WHERE tipo_documento = %s AND numero_documento = %s
                """, update_values)

            return self.get_visitante(tipo_documento, numero_documento)

    def delete_visitante(self, tipo_documento: str, numero_documento: str) -> bool:
        """Borra lógicamente un visitante (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE visitante SET activo = FALSE
                WHERE tipo_documento = %s AND numero_documento = %s
                RETURNING tipo_documento
            """, (tipo_documento, numero_documento))
            return cur.fetchone() is not None

    # ============================================================
    # GUÍA
    # ============================================================

    def create_guia(self, data: Dict[str, Any]) -> Dict[str, Any]:
        """Crea un nuevo guía."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                INSERT INTO guia (
                    nro_rtn, codigo_licencia, acreditacion_oficial, anios_trayectoria,
                    tarifa_horaria, zona_geografica_asignada, password_hash, activo,
                    id_cuenta, id_prestador
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                data["nro_rtn"], data["codigo_licencia"], data["acreditacion_oficial"], data["anios_trayectoria"],
                data["tarifa_horaria"], data["zona_geografica_asignada"], data["password_hash"],
                data.get("activo", True), data["id_cuenta"], data["id_prestador"]
            ))
            return dict(cur.fetchone())

    def get_guia(self, nro_rtn: str, codigo_licencia: str) -> Optional[Dict[str, Any]]:
        """Obtiene un guía por su clave primaria."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM guia
                WHERE nro_rtn = %s AND codigo_licencia = %s
            """, (nro_rtn, codigo_licencia))
            row = cur.fetchone()
            return dict(row) if row else None

    def list_guias(
        self,
        search: Optional[str] = None,
        activo: Optional[bool] = None,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "nro_rtn",
        order_dir: str = "asc"
    ) -> Tuple[List[Dict[str, Any]], int]:
        """Lista guías con paginación, búsqueda y ordenamiento."""
        allowed_order_fields = {
            "nro_rtn", "codigo_licencia", "acreditacion_oficial", "anios_trayectoria",
            "tarifa_horaria", "zona_geografica_asignada", "activo"
        }
        if order_by not in allowed_order_fields:
            order_by = "nro_rtn"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = ["1=1"]
        params = []

        if search:
            where_clauses.append("(nro_rtn ILIKE %s OR codigo_licencia ILIKE %s OR acreditacion_oficial ILIKE %s)")
            params.extend([f"%{search}%"] * 3)
        if activo is not None:
            where_clauses.append("activo = %s")
            params.append(activo)

        where_sql = " AND ".join(where_clauses)

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(f"SELECT COUNT(*) as total FROM guia WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            cur.execute(f"""
                SELECT * FROM guia
                WHERE {where_sql}
                ORDER BY {order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            return [dict(row) for row in rows], total

    def update_guia(
        self, 
        nro_rtn: str, 
        codigo_licencia: str, 
        update_data: Dict[str, Any]
    ) -> Optional[Dict[str, Any]]:
        """Actualiza un guía (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM guia
                WHERE nro_rtn = %s AND codigo_licencia = %s
            """, (nro_rtn, codigo_licencia))
            existing = cur.fetchone()
            if not existing:
                return None

            update_fields = []
            update_values = []

            field_mapping = {
                "acreditacion_oficial": "acreditacion_oficial",
                "anios_trayectoria": "anios_trayectoria",
                "tarifa_horaria": "tarifa_horaria",
                "zona_geografica_asignada": "zona_geografica_asignada",
                "password_hash": "password_hash",
                "activo": "activo",
            }

            for key, db_field in field_mapping.items():
                if key in update_data:
                    update_fields.append(f"{db_field} = %s")
                    update_values.append(update_data[key])

            if update_fields:
                update_values.extend([nro_rtn, codigo_licencia])
                cur.execute(f"""
                    UPDATE guia SET {', '.join(update_fields)}
                    WHERE nro_rtn = %s AND codigo_licencia = %s
                """, update_values)

            return self.get_guia(nro_rtn, codigo_licencia)

    def delete_guia(self, nro_rtn: str, codigo_licencia: str) -> bool:
        """Borra lógicamente un guía (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE guia SET activo = FALSE
                WHERE nro_rtn = %s AND codigo_licencia = %s
                RETURNING nro_rtn
            """, (nro_rtn, codigo_licencia))
            return cur.fetchone() is not None

    # ============================================================
    # COMERCIO
    # ============================================================

    def create_comercio(self, data: Dict[str, Any]) -> Dict[str, Any]:
        """Crea un nuevo comercio."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                INSERT INTO comercio (
                    rif, razon_social, categoria_comercial, aforo, nro_permiso_sanitario,
                    cuenta_bancaria, latitud, longitud, elevacion,
                    nombre_parroquia, nombre_municipio, nombre_estado,
                    password_hash, activo, id_cuenta, id_prestador
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                data["rif"], data["razon_social"], data["categoria_comercial"], data["aforo"],
                data["nro_permiso_sanitario"], data["cuenta_bancaria"], data["latitud"],
                data["longitud"], data["elevacion"], data["nombre_parroquia"],
                data["nombre_municipio"], data["nombre_estado"], data["password_hash"],
                data.get("activo", True), data["id_cuenta"], data["id_prestador"]
            ))
            return dict(cur.fetchone())

    def get_comercio(self, rif: str) -> Optional[Dict[str, Any]]:
        """Obtiene un comercio por su RIF."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM comercio WHERE rif = %s", (rif,))
            row = cur.fetchone()
            return dict(row) if row else None

    def list_comercios(
        self,
        search: Optional[str] = None,
        activo: Optional[bool] = None,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "razon_social",
        order_dir: str = "asc"
    ) -> Tuple[List[Dict[str, Any]], int]:
        """Lista comercios con paginación, búsqueda y ordenamiento."""
        allowed_order_fields = {
            "rif", "razon_social", "categoria_comercial", "aforo", "activo"
        }
        if order_by not in allowed_order_fields:
            order_by = "razon_social"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = ["1=1"]
        params = []

        if search:
            where_clauses.append("(rif ILIKE %s OR razon_social ILIKE %s)")
            params.extend([f"%{search}%"] * 2)
        if activo is not None:
            where_clauses.append("activo = %s")
            params.append(activo)

        where_sql = " AND ".join(where_clauses)

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(f"SELECT COUNT(*) as total FROM comercio WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            cur.execute(f"""
                SELECT * FROM comercio
                WHERE {where_sql}
                ORDER BY {order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            return [dict(row) for row in rows], total

    def update_comercio(self, rif: str, update_data: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """Actualiza un comercio (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM comercio WHERE rif = %s", (rif,))
            existing = cur.fetchone()
            if not existing:
                return None

            update_fields = []
            update_values = []

            field_mapping = {
                "razon_social": "razon_social",
                "categoria_comercial": "categoria_comercial",
                "aforo": "aforo",
                "nro_permiso_sanitario": "nro_permiso_sanitario",
                "cuenta_bancaria": "cuenta_bancaria",
                "latitud": "latitud",
                "longitud": "longitud",
                "elevacion": "elevacion",
                "nombre_parroquia": "nombre_parroquia",
                "nombre_municipio": "nombre_municipio",
                "nombre_estado": "nombre_estado",
                "password_hash": "password_hash",
                "activo": "activo",
            }

            for key, db_field in field_mapping.items():
                if key in update_data:
                    update_fields.append(f"{db_field} = %s")
                    update_values.append(update_data[key])

            if update_fields:
                update_values.append(rif)
                cur.execute(f"""
                    UPDATE comercio SET {', '.join(update_fields)}
                    WHERE rif = %s
                """, update_values)

            return self.get_comercio(rif)

    def delete_comercio(self, rif: str) -> bool:
        """Borra lógicamente un comercio (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE comercio SET activo = FALSE
                WHERE rif = %s
                RETURNING rif
            """, (rif,))
            return cur.fetchone() is not None

    # ============================================================
    # INSTITUCIÓN
    # ============================================================

    def create_institucion(self, data: Dict[str, Any]) -> Dict[str, Any]:
        """Crea una nueva institución."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                INSERT INTO institucion (
                    rif_institucional, denominacion_oficial, nivel_territorial,
                    funcionario_enlace, decreto_adscripcion, password_hash, activo, id_cuenta
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                data["rif_institucional"], data["denominacion_oficial"], data["nivel_territorial"],
                data["funcionario_enlace"], data["decreto_adscripcion"], data["password_hash"],
                data.get("activo", True), data["id_cuenta"]
            ))
            return dict(cur.fetchone())

    def get_institucion(self, rif_institucional: str) -> Optional[Dict[str, Any]]:
        """Obtiene una institución por su RIF."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM institucion WHERE rif_institucional = %s", (rif_institucional,))
            row = cur.fetchone()
            return dict(row) if row else None

    def list_instituciones(
        self,
        search: Optional[str] = None,
        activo: Optional[bool] = None,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "denominacion_oficial",
        order_dir: str = "asc"
    ) -> Tuple[List[Dict[str, Any]], int]:
        """Lista instituciones con paginación, búsqueda y ordenamiento."""
        allowed_order_fields = {
            "rif_institucional", "denominacion_oficial", "nivel_territorial", "activo"
        }
        if order_by not in allowed_order_fields:
            order_by = "denominacion_oficial"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        offset = (page - 1) * page_size
        where_clauses = ["1=1"]
        params = []

        if search:
            where_clauses.append("(rif_institucional ILIKE %s OR denominacion_oficial ILIKE %s)")
            params.extend([f"%{search}%"] * 2)
        if activo is not None:
            where_clauses.append("activo = %s")
            params.append(activo)

        where_sql = " AND ".join(where_clauses)

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(f"SELECT COUNT(*) as total FROM institucion WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            cur.execute(f"""
                SELECT * FROM institucion
                WHERE {where_sql}
                ORDER BY {order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            return [dict(row) for row in rows], total

    def update_institucion(self, rif_institucional: str, update_data: Dict[str, Any]) -> Optional[Dict[str, Any]]:
        """Actualiza una institución (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM institucion WHERE rif_institucional = %s", (rif_institucional,))
            existing = cur.fetchone()
            if not existing:
                return None

            update_fields = []
            update_values = []

            field_mapping = {
                "denominacion_oficial": "denominacion_oficial",
                "nivel_territorial": "nivel_territorial",
                "funcionario_enlace": "funcionario_enlace",
                "decreto_adscripcion": "decreto_adscripcion",
                "password_hash": "password_hash",
                "activo": "activo",
            }

            for key, db_field in field_mapping.items():
                if key in update_data:
                    update_fields.append(f"{db_field} = %s")
                    update_values.append(update_data[key])

            if update_fields:
                update_values.append(rif_institucional)
                cur.execute(f"""
                    UPDATE institucion SET {', '.join(update_fields)}
                    WHERE rif_institucional = %s
                """, update_values)

            return self.get_institucion(rif_institucional)

    def delete_institucion(self, rif_institucional: str) -> bool:
        """Borra lógicamente una institución (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE institucion SET activo = FALSE
                WHERE rif_institucional = %s
                RETURNING rif_institucional
            """, (rif_institucional,))
            return cur.fetchone() is not None
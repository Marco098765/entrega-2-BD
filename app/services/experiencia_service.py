# backend/app/services/experiencia_service.py
# Capa de servicio para operaciones de experiencias promocionales (lógica de negocio + acceso a BD)

from decimal import Decimal
from typing import List, Optional, Tuple
from datetime import date
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.schemas.experiencia import (
    ExperienciaPromocionalCreate,
    ExperienciaPromocionalUpdate,
    ExperienciaPromocionalResponse
)


class ExperienciaService:
    """Servicio para operaciones CRUD y consultas de experiencias promocionales."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    # ============================================================
    # MÉTODOS AUXILIARES PRIVADOS
    # ============================================================

    def _row_to_response(self, row: dict) -> ExperienciaPromocionalResponse:
        """Convierte una fila de BD a ExperienciaPromocionalResponse."""
        return ExperienciaPromocionalResponse(
            titulo=row["titulo"],
            fecha_activacion=row["fecha_activacion"],
            fecha_vencimiento=row["fecha_vencimiento"],
            descripcion=row["descripcion"],
            precio_total=row["precio_total"],
            cupo_maximo=row["cupo_maximo"],
            porcentaje_descuento=row["porcentaje_descuento"],
            codigo_promocional=row["codigo_promocional"],
            rif_comercio=row["rif_comercio"],
            nro_rtn_guia=row["nro_rtn_guia"],
            codigo_licencia_guia=row["codigo_licencia_guia"],
            nombre_ruta=row["nombre_ruta"],
            nombre_municipio=row["nombre_municipio"],
            nombre_estado=row["nombre_estado"]
        )

    # ============================================================
    # CRUD BÁSICO
    # ============================================================

    def crear(self, data: ExperienciaPromocionalCreate) -> ExperienciaPromocionalResponse:
        """Crear una nueva experiencia promocional."""
        # Verificar que el codigo_promocional no sea duplicado (cuando no es NULL)
        if data.codigo_promocional:
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("""
                    SELECT 1 FROM experiencia_promocional 
                    WHERE codigo_promocional = %s
                """, (data.codigo_promocional,))
                if cur.fetchone():
                    raise ValueError("El código promocional ya existe")
        
        # Verificar FKs existencias
        # Verificar ruta
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT 1 FROM ruta 
                WHERE nombre_ruta = %s AND nombre_municipio = %s AND nombre_estado = %s
            """, (data.nombre_ruta, data.nombre_municipio, data.nombre_estado))
            if not cur.fetchone():
                raise ValueError("La ruta especificada no existe")
        
        # Verificar comercio si se proporciona
        if data.rif_comercio:
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SELECT 1 FROM comercio WHERE rif = %s", (data.rif_comercio,))
                if not cur.fetchone():
                    raise ValueError("El comercio especificado no existe")
        
        # Verificar guía si se proporciona
        if data.nro_rtn_guia and data.codigo_licencia_guia:
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("""
                    SELECT 1 FROM guia 
                    WHERE nro_rtn = %s AND codigo_licencia = %s
                """, (data.nro_rtn_guia, data.codigo_licencia_guia))
                if not cur.fetchone():
                    raise ValueError("La guía especificada no existe")
        
        # Insertar
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                INSERT INTO experiencia_promocional (
                    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
                    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
                    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
                    nombre_ruta, nombre_municipio, nombre_estado
                ) VALUES (
                    %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s
                ) RETURNING *
            """, (
                data.titulo,
                data.fecha_activacion,
                data.descripcion,
                data.precio_total,
                data.cupo_maximo,
                data.porcentaje_descuento,
                data.fecha_vencimiento,
                data.codigo_promocional,
                data.rif_comercio,
                data.nro_rtn_guia,
                data.codigo_licencia_guia,
                data.nombre_ruta,
                data.nombre_municipio,
                data.nombre_estado
            ))
            row = cur.fetchone()
            self.db.commit()
            return self._row_to_response(row)

    def listar(
        self,
        search: Optional[str] = None,
        estado: Optional[str] = None,
        municipio: Optional[str] = None,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "titulo",
        order_dir: str = "asc"
    ) -> Tuple[List[ExperienciaPromocionalResponse], int]:
        """Listar experiencias promocionales con paginación, búsqueda y ordenamiento."""
        # Validar order_by para prevenir inyección SQL
        allowed_columns = {
            "titulo", "fecha_activacion", "fecha_vencimiento", "precio_total",
            "cupo_maximo", "porcentaje_descuento", "codigo_promocional",
            "rif_comercio", "nro_rtn_guia", "nombre_ruta", "nombre_municipio", "nombre_estado"
        }
        if order_by not in allowed_columns:
            order_by = "titulo"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "asc"

        where_clauses = []
        params = []

        if search:
            where_clauses.append("(titulo ILIKE %s OR descripcion ILIKE %s)")
            params.extend([f"%{search}%", f"%{search}%"])

        if estado:
            where_clauses.append("nombre_estado = %s")
            params.append(estado)

        if municipio:
            where_clauses.append("nombre_municipio = %s")
            params.append(municipio)

        where_sql = "WHERE " + " AND ".join(where_clauses) if where_clauses else ""

        # Total count
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(f"SELECT COUNT(*) as total FROM experiencia_promocional {where_sql}", params)
            total = cur.fetchone()["total"]

        # Data
        offset = (page - 1) * page_size
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(f"""
                SELECT * FROM experiencia_promocional 
                {where_sql}
                ORDER BY {order_by} {order_dir}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

        return [self._row_to_response(row) for row in rows], total

    def obtener_por_pk(self, titulo: str, fecha_activacion: date) -> Optional[ExperienciaPromocionalResponse]:
        """Obtener una experiencia por su clave primaria compuesta (titulo, fecha_activacion)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM experiencia_promocional 
                WHERE titulo = %s AND fecha_activacion = %s
            """, (titulo, fecha_activacion))
            row = cur.fetchone()
            if row:
                return self._row_to_response(row)
            return None

    def actualizar(
        self,
        titulo: str,
        fecha_activacion: date,
        data: ExperienciaPromocionalUpdate
    ) -> Optional[ExperienciaPromocionalResponse]:
        """Actualizar una experiencia promocional existente."""
        # Verificar que existe
        experiencia = self.obtener_por_pk(titulo, fecha_activacion)
        if not experiencia:
            return None

        # Construir query dinámicamente
        set_clauses = []
        params = []

        fields_map = {
            "titulo": "titulo",
            "fecha_activacion": "fecha_activacion",
            "fecha_vencimiento": "fecha_vencimiento",
            "descripcion": "descripcion",
            "precio_total": "precio_total",
            "cupo_maximo": "cupo_maximo",
            "porcentaje_descuento": "porcentaje_descuento",
            "codigo_promocional": "codigo_promocional",
            "rif_comercio": "rif_comercio",
            "nro_rtn_guia": "nro_rtn_guia",
            "codigo_licencia_guia": "codigo_licencia_guia",
            "nombre_ruta": "nombre_ruta",
            "nombre_municipio": "nombre_municipio",
            "nombre_estado": "nombre_estado"
        }

        for field, column in fields_map.items():
            value = getattr(data, field, None)
            if value is not None:
                set_clauses.append(f"{column} = %s")
                params.append(value)

        if not set_clauses:
            return experiencia  # Nada que actualizar

        # Verificar codigo_promocional único si se está actualizando
        if data.codigo_promocional is not None and data.codigo_promocional:
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("""
                    SELECT 1 FROM experiencia_promocional 
                    WHERE codigo_promocional = %s AND (titulo != %s OR fecha_activacion != %s)
                """, (data.codigo_promocional, titulo, fecha_activacion))
                if cur.fetchone():
                    raise ValueError("El código promocional ya existe")

        # Verificar FKs si se están actualizando
        if data.nombre_ruta is not None or data.nombre_municipio is not None or data.nombre_estado is not None:
            ruta_nombre = data.nombre_ruta or experiencia.nombre_ruta
            ruta_municipio = data.nombre_municipio or experiencia.nombre_municipio
            ruta_estado = data.nombre_estado or experiencia.nombre_estado
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("""
                    SELECT 1 FROM ruta 
                    WHERE nombre_ruta = %s AND nombre_municipio = %s AND nombre_estado = %s
                """, (ruta_nombre, ruta_municipio, ruta_estado))
                if not cur.fetchone():
                    raise ValueError("La ruta especificada no existe")

        if data.rif_comercio is not None and data.rif_comercio:
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SELECT 1 FROM comercio WHERE rif = %s", (data.rif_comercio,))
                if not cur.fetchone():
                    raise ValueError("El comercio especificado no existe")

        if data.nro_rtn_guia is not None and data.codigo_licencia_guia is not None:
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("""
                    SELECT 1 FROM guia 
                    WHERE nro_rtn = %s AND codigo_licencia = %s
                """, (data.nro_rtn_guia, data.codigo_licencia_guia))
                if not cur.fetchone():
                    raise ValueError("La guía especificada no existe")

        # Ejecutar actualización
        params.extend([titulo, fecha_activacion])
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute(f"""
                UPDATE experiencia_promocional 
                SET {', '.join(set_clauses)}
                WHERE titulo = %s AND fecha_activacion = %s
                RETURNING *
            """, params)
            row = cur.fetchone()
            self.db.commit()
            if row:
                return self._row_to_response(row)
            return None

    def eliminar(self, titulo: str, fecha_activacion: date) -> bool:
        """Eliminar una experiencia promocional."""
        with self.db.cursor() as cur:
            cur.execute("""
                DELETE FROM experiencia_promocional 
                WHERE titulo = %s AND fecha_activacion = %s
            """, (titulo, fecha_activacion))
            deleted = cur.rowcount > 0
            self.db.commit()
            return deleted
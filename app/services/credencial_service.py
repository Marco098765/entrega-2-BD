# backend/app/services/credencial_service.py
# Capa de servicio para operaciones de Credenciales Digitales

from datetime import datetime
from decimal import Decimal
from typing import List, Optional, Tuple, Literal
from psycopg2.extensions import connection
from psycopg2.extras import RealDictCursor

from app.schemas.credencial import (
    CredencialDigitalCreate, CredencialDigitalUpdate, CredencialDigitalResponse,
    CredencialCanjeRequest, CredencialCanjeResponse, CredencialValidarResponse,
    CredencialListParams
)


class CredencialService:
    """Servicio para operaciones CRUD y consultas de credenciales digitales."""

    def __init__(self, db_conn: connection):
        self.db = db_conn

    # ============================================================
    # MÉTODOS AUXILIARES PRIVADOS
    # ============================================================

    def _row_to_response(self, row: dict) -> CredencialDigitalResponse:
        """Convierte una fila de BD a CredencialDigitalResponse."""
        return CredencialDigitalResponse(
            id=row["id"],
            codigo_verificacion=row["codigo_verificacion"],
            fecha_hora_programada=row["fecha_hora_programada"],
            monto=row["monto"],
            beneficiarios=row["beneficiarios"],
            estado=row["estado"],
            fecha_hora_canje=row.get("fecha_hora_canje"),
            visitante_id=row.get("visitante_id"),
            hito_id=row.get("hito_id"),
            nombre_parroquia_hito=row.get("nombre_parroquia_hito"),
            nombre_municipio_hito=row.get("nombre_municipio_hito"),
            nombre_estado_hito=row.get("nombre_estado_hito"),
            rif_comercio=row.get("rif_comercio"),
            nro_rtn_guia=row.get("nro_rtn_guia"),
            codigo_licencia_guia=row.get("codigo_licencia_guia"),
            activo=row["activo"],
        )

    def _row_to_validar_response(self, row: dict) -> CredencialValidarResponse:
        """Convierte una fila de BD a CredencialValidarResponse (para validador público)."""
        # Determinar tipo y detalle
        if row.get("hito_id"):
            tipo = "hito"
            detalle = f"{row['hito_id']} ({row['nombre_parroquia_hito']}, {row['nombre_municipio_hito']}, {row['nombre_estado_hito']})"
        elif row.get("rif_comercio"):
            tipo = "comercio"
            # Obtener razón social del comercio
            detalle = row["rif_comercio"]
            with self.db.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SELECT razon_social FROM comercio WHERE rif = %s", (row["rif_comercio"],))
                com_row = cur.fetchone()
                if com_row:
                    detalle = com_row["razon_social"]
        elif row.get("nro_rtn_guia"):
            tipo = "guia"
            detalle = f"Guía RTN: {row['nro_rtn_guia']}"
        else:
            tipo = "desconocido"
            detalle = None

        return CredencialValidarResponse(
            codigo_verificacion=row["codigo_verificacion"],
            valida=row["activo"] and row["estado"] in ("emitido", "canjeado"),
            estado=row["estado"],
            fecha_hora_programada=row["fecha_hora_programada"],
            monto=row["monto"],
            beneficiarios=row["beneficiarios"],
            tipo=tipo,
            detalle=detalle,
            fecha_hora_canje=row.get("fecha_hora_canje"),
            activo=row["activo"],
        )

    # ============================================================
    # CRUD BÁSICO
    # ============================================================

    def create(self, credencial: CredencialDigitalCreate) -> CredencialDigitalResponse:
        """Crea una nueva credencial digital."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                INSERT INTO credencial_digital (
                    codigo_verificacion, fecha_hora_programada, monto, beneficiarios, estado,
                    visitante_id, hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
                    rif_comercio, nro_rtn_guia, codigo_licencia_guia, activo
                ) VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
                RETURNING *
            """, (
                credencial.codigo_verificacion,
                credencial.fecha_hora_programada,
                credencial.monto,
                credencial.beneficiarios,
                credencial.estado,
                credencial.visitante_id,
                credencial.hito_id,
                credencial.nombre_parroquia_hito,
                credencial.nombre_municipio_hito,
                credencial.nombre_estado_hito,
                credencial.rif_comercio,
                credencial.nro_rtn_guia,
                credencial.codigo_licencia_guia,
                credencial.activo,
            ))
            row = cur.fetchone()
            return self._row_to_response(row)

    def get_by_id(self, credencial_id: int) -> Optional[CredencialDigitalResponse]:
        """Obtiene una credencial por su ID."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM credencial_digital WHERE id = %s", (credencial_id,))
            row = cur.fetchone()
            if not row:
                return None
            return self._row_to_response(row)

    def get_by_codigo(self, codigo_verificacion: str) -> Optional[CredencialDigitalResponse]:
        """Obtiene una credencial por su código de verificación."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("SELECT * FROM credencial_digital WHERE codigo_verificacion = %s", (codigo_verificacion,))
            row = cur.fetchone()
            if not row:
                return None
            return self._row_to_response(row)

    def list(
        self,
        search: Optional[str] = None,
        estado: Optional[str] = None,
        tipo: Optional[Literal["hito", "comercio", "guia"]] = None,
        page: int = 1,
        page_size: int = 20,
        order_by: str = "fecha_hora_programada",
        order_dir: str = "desc"
    ) -> Tuple[List[CredencialDigitalResponse], int]:
        """Lista credenciales con paginación, búsqueda y ordenamiento."""
        # Validar order_by para prevenir inyección SQL
        allowed_order_fields = {
            "id", "codigo_verificacion", "fecha_hora_programada", "monto", "beneficiarios",
            "estado", "fecha_hora_canje", "activo"
        }
        if order_by not in allowed_order_fields:
            order_by = "fecha_hora_programada"
        if order_dir.lower() not in ("asc", "desc"):
            order_dir = "desc"

        offset = (page - 1) * page_size
        where_clauses = ["activo = TRUE"]
        params = []

        if search:
            where_clauses.append("(codigo_verificacion ILIKE %s)")
            params.append(f"%{search}%")
        if estado:
            where_clauses.append("estado = %s")
            params.append(estado)
        if tipo == "hito":
            where_clauses.append("hito_id IS NOT NULL")
        elif tipo == "comercio":
            where_clauses.append("rif_comercio IS NOT NULL")
        elif tipo == "guia":
            where_clauses.append("nro_rtn_guia IS NOT NULL")

        where_sql = " AND ".join(where_clauses)

        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Total count
            cur.execute(f"SELECT COUNT(*) as total FROM credencial_digital WHERE {where_sql}", params)
            total = cur.fetchone()["total"]

            # Paginated results
            cur.execute(f"""
                SELECT * FROM credencial_digital
                WHERE {where_sql}
                ORDER BY {order_by} {order_dir.upper()}
                LIMIT %s OFFSET %s
            """, params + [page_size, offset])
            rows = cur.fetchall()

            results = [self._row_to_response(row) for row in rows]
            return results, total

    def update(self, credencial_id: int, credencial_update: CredencialDigitalUpdate) -> Optional[CredencialDigitalResponse]:
        """Actualiza una credencial (campos parciales)."""
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe
            cur.execute("SELECT * FROM credencial_digital WHERE id = %s", (credencial_id,))
            existing = cur.fetchone()
            if not existing:
                return None

            # Construir UPDATE dinámico
            update_fields = []
            update_values = []

            field_mapping = {
                "fecha_hora_programada": "fecha_hora_programada",
                "monto": "monto",
                "beneficiarios": "beneficiarios",
                "estado": "estado",
                "activo": "activo",
                "fecha_hora_canje": "fecha_hora_canje",
                "visitante_id": "visitante_id",
                "hito_id": "hito_id",
                "nombre_parroquia_hito": "nombre_parroquia_hito",
                "nombre_municipio_hito": "nombre_municipio_hito",
                "nombre_estado_hito": "nombre_estado_hito",
                "rif_comercio": "rif_comercio",
                "nro_rtn_guia": "nro_rtn_guia",
                "codigo_licencia_guia": "codigo_licencia_guia",
            }

            for field, db_field in field_mapping.items():
                value = getattr(credencial_update, field)
                if value is not None:
                    update_fields.append(f"{db_field} = %s")
                    update_values.append(value)

            if update_fields:
                update_values.append(credencial_id)
                cur.execute(f"""
                    UPDATE credencial_digital SET {', '.join(update_fields)}
                    WHERE id = %s
                """, update_values)

            return self.get_by_id(credencial_id)

    def delete(self, credencial_id: int) -> bool:
        """Borra lógicamente una credencial (activo = FALSE)."""
        with self.db.cursor() as cur:
            cur.execute("""
                UPDATE credencial_digital SET activo = FALSE
                WHERE id = %s
                RETURNING id
            """, (credencial_id,))
            return cur.fetchone() is not None

    # ============================================================
    # OPERACIONES ESPECIALES: CANJE Y VALIDACIÓN
    # ============================================================

    def canjear(self, codigo_verificacion: str) -> CredencialCanjeResponse:
        """
        Canjea una credencial.
        El trigger de BD valida el horario y asigna fecha_hora_canje := NOW().
        """
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            # Verificar que existe y está activa
            cur.execute("""
                SELECT * FROM credencial_digital 
                WHERE codigo_verificacion = %s AND activo = TRUE
            """, (codigo_verificacion,))
            row = cur.fetchone()
            if not row:
                raise ValueError("Credencial no encontrada o inactiva")

            if row["estado"] != "emitido":
                raise ValueError("Solo se pueden canjear credenciales en estado 'emitido'")

            # Intentar canjear - el trigger validará horario y asignará NOW()
            try:
                cur.execute("""
                    UPDATE credencial_digital 
                    SET estado = 'canjeado' 
                    WHERE codigo_verificacion = %s
                    RETURNING *
                """, (codigo_verificacion,))
                updated_row = cur.fetchone()
                return CredencialCanjeResponse(
                    codigo_verificacion=updated_row["codigo_verificacion"],
                    estado=updated_row["estado"],
                    fecha_hora_canje=updated_row["fecha_hora_canje"],
                    mensaje="Credencial canjeada exitosamente"
                )
            except Exception as e:
                error_msg = str(e)
                if "Canje fuera del horario" in error_msg:
                    raise ValueError(error_msg)
                if "canjeado" in error_msg.lower() or "emitido" in error_msg.lower():
                    raise ValueError("Solo se puede canjear desde estado 'emitido'")
                raise ValueError(f"Error al canjear: {error_msg}")

    def validar_publica(self, codigo_verificacion: str) -> CredencialValidarResponse:
        """
        Valida una credencial públicamente (para el validador QR).
        No requiere autenticación.
        """
        with self.db.cursor(cursor_factory=RealDictCursor) as cur:
            cur.execute("""
                SELECT * FROM credencial_digital 
                WHERE codigo_verificacion = %s
            """, (codigo_verificacion,))
            row = cur.fetchone()
            if not row:
                raise ValueError("Credencial no encontrada")
            return self._row_to_validar_response(row)

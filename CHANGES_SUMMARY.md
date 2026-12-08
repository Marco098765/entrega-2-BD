# Resumen de Cambios - Fix Crítico Columna `activo` y Reportes

## Fecha: 2026-12-08

---

## 1. Problemas Resueltos

### 1.1 Error en Paradas: `psycopg2.errors.UndefinedColumn: column p.activo does not exist`
**Causa**: La tabla `parada_transporte` no tenía la columna `activo` para borrado lógico, pero el servicio `parada_service.py` la referenciaba en:
- `list()` método (línea 169): `where_clauses.append("p.activo = %s")`
- `delete()` método (línea 301): `UPDATE parada_transporte SET activo = FALSE`

### 1.2 Reportes Fallando (Internal Server Error / Not Found)
**Causas**:
- Consultas SQL en `reporte_service.py` no filtraban por columna `activo` en tablas relacionadas
- Vistas y funciones en `database/views.sql` no incluían filtros `activo = TRUE`
- Tablas `ruta`, `via`, `evaluacion`, `incidencia`, `experiencia_promocional` faltaban columna `activo`

---

## 2. Archivos Modificados

### 2.1 `database/ddl.sql` - Agregada columna `activo` a 6 tablas
| Tabla | Línea | Cambio |
|-------|-------|--------|
| `ruta` | 193 | `activo BOOLEAN NOT NULL DEFAULT TRUE` |
| `via` | 205 | `activo BOOLEAN NOT NULL DEFAULT TRUE` |
| `parada_transporte` | 267 | `activo BOOLEAN NOT NULL DEFAULT TRUE` |
| `experiencia_promocional` | 472 | `activo BOOLEAN NOT NULL DEFAULT TRUE` |
| `incidencia` | 570 | `activo BOOLEAN NOT NULL DEFAULT TRUE` |
| `evaluacion` | 633 | `activo BOOLEAN NOT NULL DEFAULT TRUE` |

**Total de tablas con `activo`**: 12 (antes 6)

### 2.2 `database/alter_activo_columns.sql` - NUEVO ARCHIVO
Script `ALTER TABLE` para aplicar cambios en BD en vivo **sin perder datos**:
```sql
ALTER TABLE ruta ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE via ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE parada_transporte ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE evaluacion ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE incidencia ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;
ALTER TABLE experiencia_promocional ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;
```

### 2.3 `database/views.sql` - Vistas y funciones de reportes actualizadas
**Vistas actualizadas** (filtran por `activo = TRUE`):
- `v_reporte_afluencia_parroquia` - JOIN con `hito` + `WHERE h.activo = TRUE`
- `v_reporte_incidencias_por_severidad` - `WHERE i.activo = TRUE`
- `v_reporte_incidencias_detalle` - `WHERE i.activo = TRUE`
- `v_reporte_calidad_rutas` - `JOIN ruta ... AND r.activo = TRUE` + `WHERE e.activo = TRUE`
- `v_reporte_calidad_hitos` - `JOIN hito ... AND h.activo = TRUE` + `WHERE e.activo = TRUE`

**Funciones actualizadas**:
- `fn_reporte_afluencia_parroquia()` - JOIN con hito activo
- `fn_reporte_incidencias_por_severidad()` - `WHERE i.activo = TRUE`
- `fn_reporte_calidad_ruta()` - `JOIN ruta ... AND r.activo = TRUE` + `WHERE e.activo = TRUE`
- `fn_reporte_calidad_hito()` - `JOIN hito ... AND h.activo = TRUE` + `WHERE e.activo = TRUE`

### 2.4 `app/services/reporte_service.py` - Consultas actualizadas
| Método | Cambios |
|--------|---------|
| `get_afluencia()` | LEFT JOIN con `hito` filtrando `h.activo = TRUE` |
| `get_incidencias()` | Agregado `AND i.activo = TRUE` en WHERE |
| `get_calidad()` | Agregado `e.activo = TRUE` en WHERE, `AND r.activo = TRUE` y `AND h.activo = TRUE` en JOINs |

### 2.5 `memory.md` - Documentación actualizada
Agregada sección "Fix crítico Columna `activo` Borrado Lógico (2026-12-08)" con detalles de todas las tablas y archivos modificados.

---

## 3. Verificación Pendiente (requiere entorno Docker/Python)

### 3.1 Aplicar cambios en BD en vivo
```bash
# Ejecutar en contenedor PostgreSQL
psql -U rutas_user -d rutas_db -f /app/database/alter_activo_columns.sql
# Luego aplicar vistas y funciones
psql -U rutas_user -d rutas_db -f /app/database/views.sql
```

### 3.2 Tests de regresión con curl
```bash
# Paradas
curl http://localhost:8000/api/paradas          # Debe retornar 200 OK con datos
curl http://localhost:8000/paradas              # Frontend debe cargar sin error rojo

# Evaluaciones
curl http://localhost:8000/api/evaluaciones     # Debe retornar 200 OK
curl http://localhost:8000/evaluaciones         # Frontend debe cargar

# Reportes - API
curl "http://localhost:8000/api/reportes/afluencia/data"           # 200 OK
curl "http://localhost:8000/api/reportes/incidencias/data"         # 200 OK
curl "http://localhost:8000/api/reportes/calidad/data"             # 200 OK

# Reportes - Frontend
curl http://localhost:8000/reportes/afluencia    # HTML 200 OK
curl http://localhost:8000/reportes/incidencias  # HTML 200 OK
curl http://localhost:8000/reportes/calidad      # HTML 200 OK

# Reportes - PDF
curl "http://localhost:8000/api/reportes/afluencia/pdf"            # PDF download
curl "http://localhost:8000/api/reportes/incidencias/pdf"          # PDF download
curl "http://localhost:8000/api/reportes/calidad/pdf"              # PDF download
```

### 3.3 Tests automatizados
```bash
docker compose exec api python -m pytest tests/ -v
# Debe pasar: test_reportes_service.py, test_reportes_api.py, test_paradas_*, etc.
```

---

## 4. Reglas de Negocio Respetadas

✅ **Borrado lógico universal**: Todas las tablas principales de entidad ahora tienen `activo BOOLEAN NOT NULL DEFAULT TRUE`

✅ **Integridad en BD**: Filtros `activo = TRUE` implementados en vistas, funciones y consultas de servicio (no duplicados en Python)

✅ **No PostGIS**: Tipos NUMERIC para lat/lon/elev mantenidos

✅ **Seguridad**: Cambios compatibles con roles `rutas_app` (CRUD) y `rutas_consulta` (SELECT en vistas/funciones)

✅ **DataTables**: Frontend mantiene paginación, búsqueda, ordenamiento

---

## 5. Riesgos / Decisiones Pendientes

1. **Tablas sin `activo`**: Tablas territoriales (`estado`, `municipio`, `parroquia`), tablas hijas/junction (`horario_visita`, `hito_categoria`, `tramo_via`, `parada_via`, etc.) no tienen `activo` - se asume borrado en cascada o que no requieren soft delete independiente.

2. **`incidencia.estado_reporte` vs `incidencia.activo`**: Son conceptos distintos:
   - `estado_reporte`: Estado del negocio (preliminar, activo, resuelto, rechazado)
   - `activo`: Borrado lógico (soft delete) - TRUE = visible, FALSE = borrado lógicamente

3. **`evaluacion_service.py`**: Usa esquema diferente (`hito_id`, `ruta_id` con PK serial) vs DDL actual (FK compuestas). Es un deuda técnica separada no abordada en este fix.

4. **`ruta_service.py`**: Espera columna `id` serial en tabla `ruta`, pero DDL usa PK compuesta. Deuda técnica separada.

---

## 6. Archivos Creados/Modificados - Lista Completa

### Modificados:
1. `database/ddl.sql` - 6 tablas con nueva columna `activo`
2. `database/views.sql` - 5 vistas + 4 funciones actualizadas con filtros `activo`
3. `app/services/reporte_service.py` - 3 métodos actualizados
4. `memory.md` - Documentación de cambios

### Creados:
1. `database/alter_activo_columns.sql` - Script ALTER TABLE para BD en vivo
2. `CHANGES_SUMMARY.md` - Este archivo
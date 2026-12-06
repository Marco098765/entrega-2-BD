# Memoria del Proyecto — RutasVenezuela

## 1. Estado Actual
- Proyecto: RutasVenezuela (Segunda Entrega - Base de Datos).
- Fase: **Listos para iniciar implementación**. 
- Toda la documentación SDD (del 001 al 010) está redactada y aprobada.
- El entorno Docker (FastAPI, PostgreSQL, OpenCode, FreeLLMAPI) está configurado.
- La base de datos tiene scripts preliminares creados por el equipo, pero **NO están verificados** ni alineados con las reglas de negocio actuales.
- Backend y Frontend están vacíos (serán creados por OpenCode).

## 2. Decisiones Arquitectónicas (Finales)
- **Backend**: FastAPI (Python 3.13).
- **Frontend**: Jinja2 (Server-Side Rendering) + Bootstrap + DataTables (CDN).
- **Base de Datos**: PostgreSQL 15, lógica explícita en PL/pgSQL (triggers, funciones).
- **Reportes**: WeasyPrint (PDF nativo).
- **Seguridad**: Autenticación web con `SessionMiddleware` (cookies) y contraseñas hasheadas (`passlib[bcrypt]`).
- **Roles BD**: `rutas_app` (CRUD) y `rutas_consulta` (solo lectura).
- **Tipos Espaciales**: Prohibido PostGIS. Lat/Lon/Elev son `NUMERIC`.
- **Borrado**: Lógico universal (`activo = false`) para no perder historial.

## 3. Artefactos SDD (Todos en `especificaciones/`)
- `001-hitos/`: Spec, Plan y Tasks listos.
- `002-paradas-transporte/`: Spec, Plan y Tasks listos.
- `003-rutas/`: Spec, Plan y Tasks listos.
- `004-incidencias/`: Spec, Plan y Tasks listos.
- `005-evaluaciones/`: Spec, Plan y Tasks listos.
- `006-experiencias-promocionales/`: Spec, Plan y Tasks listos.
- `007-credenciales/`: Spec, Plan y Tasks listos.
- `008-actores-auth/`: Spec, Plan y Tasks listos.
- `009-reportes/`: Spec, Plan y Tasks listos.
- `010-valor-agregado/`: Spec, Plan y Tasks listos.

## 4. Estado de Verificación y Avance
*(El agente actualizará este bloque tras cada tarea completada)*

### Módulo 001 — Hitos (Siguiente a implementar)
- [x] T-00 Auditoría y alineación de scripts de BD actuales.
- [x] T-01 DDL Hitos (Ajustes).
- [ ] T-02 Función Haversine.
- [ ] T-03 Triggers (Horarios/Categorías).
- [ ] T-04 Seguridad BD.
- [ ] T-05 Backend API.
- [ ] T-06 Frontend UI.
- [ ] T-07 Datos prueba.

### Módulos 002 al 010
*(Pendientes de iniciar)*

## 5. Notas para OpenCode (Entorno y Reglas)
- **T-00 es crítica**: El equipo ya tiene scripts SQL. Tu primera tarea es leerlos, compararlos con `001-hitos/spec.md` y corregirlos para que cumplan con las reglas (ej. borrado lógico, exclusividad de horarios vs libre acceso).
- **TDD es obligatorio**: Escribe el test antes del código (RED -> GREEN). 
- **Límite de intentos**: Si fallas 3 veces corrigiendo el mismo test, detente y reporta.
- **Comandos útiles**: 
  - Levantar entorno: `docker compose up --build`
  - Correr tests: `docker compose exec api python -m pytest -v`
- **FreeLLMAPI**: Estás operando bajo FreeLLMAPI local. No intentes conectarte a la nube.

## 6. Siguiente Paso Inmediato
- Ejecutar la tarea **T-00** del archivo `especificaciones/001-hitos/tasks.md`.
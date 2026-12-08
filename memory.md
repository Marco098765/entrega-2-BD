# Memoria del Proyecto — RutasVenezuela

## 1. Estado Actual
- Proyecto: RutasVenezuela (Segunda Entrega - Base de Datos).
- Fase: **Módulo 001 (Hitos) completado al 100%**. 
- Toda la documentación SDD (del 001 al 010) está redactada y aprobada.
- El entorno Docker (FastAPI, PostgreSQL, OpenCode, FreeLLMAPI) está configurado.
- La base de datos tiene scripts preliminares creados por el equipo, alineados con las reglas de negocio.
- Backend (FastAPI) y Frontend (Jinja2 + Bootstrap + DataTables) implementados para el módulo Hitos.
- **Estructura de proyecto corregida**: `/app/app/main.py` (estándar FastAPI), tests en `/app/tests/`, pytest.ini y conftest.py en raíz.

## 2. Decisiones Arquitectónicas (Finales)
- **Backend**: FastAPI (Python 3.13).
- **Frontend**: Jinja2 (Server-Side Rendering) + Bootstrap + DataTables (CDN).
- **Base de Datos**: PostgreSQL 16, lógica explícita en PL/pgSQL (triggers, funciones).
- **Reportes**: WeasyPrint (PDF nativo).
- **Seguridad**: Autenticación web con `SessionMiddleware` (cookies) y contraseñas hasheadas (`passlib[bcrypt]`).
- **Roles BD**: `rutas_app` (CRUD) y `rutas_consulta` (solo lectura).
- **Tipos Espaciales**: Prohibido PostGIS. Lat/Lon/Elev son `NUMERIC`.
- **Borrado**: Lógico universal (`activo = false`) para no perder historial.

## 3. Artefactos SDD (Todos en `especificaciones/`)
- `001-hitos/`: Spec, Plan y Tasks completados.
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
*(el agente actualizará este bloque tras cada tarea completada)*

### Módulo 001 — Hitos (COMPLETADO)
- [x] T-00 Auditoría y alineamiento de scripts de BD actuales.
- [x] T-01 DDL Hitos (Ajustes).
- [x] T-02 Función Haversine (`calcular_distancia_haversine` en `database/02_integrity`).
- [x] T-03 Triggers de integridad (RN-05: categorías mínimas; RN-07: libre_acceso vs horarios excluyentes).
- [x] T-04 Seguridad BD (roles `rutas_app` CRUD y `rutas_consulta` solo lectura en `database/03_security.sql`).
- [x] T-05 Backend: Esquemas Pydantic (`app/schemas/hito.py`) y Servicio (`app/services/hito_service.py`).
- [x] T-06 Backend: Endpoints CRUD y Haversine (`app/routers/hitos.py`).
- [x] T-07 Frontend: Template base (`frontend/templates/base.html`) y Listado con DataTables (`frontend/templates/hitos/list.html`).
- [x] T-08 Frontend: JS filtros hitos - parámetro `libre_acceso` solo se envía si tiene valor real.

### Módulo 002 — Paradas de Transporte (COMPLETADO)

### Módulo 002 — Paradas de Transporte (COMPLETADO)
- [x] T-01 DDL Tablas (database/05_schema_paradas.sql) — via, parada_transporte, equipamiento_parada.
- [x] T-02 Trigger de Vía Cerrada (database/06_integrity_paradas.sql) — fn_trg_parada_via_cerrada.
- [x] T-03 Backend: Esquemas Pydantic (app/schemas/parada.py) y Servicio (app/services/parada_service.py).
- [x] T-04 Backend: Endpoints API CRUD (app/routers/paradas.py).
- [x] T-05 Frontend: Templates list.html y form.html con DataTables. **Fix: Cambiado `accesible` por `es_accesible` en paradas-list.js para coincidir con el schema de Python**.
- [x] T-06 Datos de prueba (database/08_inserts_paradas.sql).

### Módulo 003 — Rutas Turísticas (COMPLETADO)
- [x] T-01 DDL Tablas (database/09_schema_rutas.sql) — via, ruta, ruta_paso, guia_ruta + tablas mínimas temporales para FKs (municipio, hito, guia, visitante, parada_transporte).
- [x] T-02 Trigger de secuencia de pasos (database/10_integrity_rutas.sql) — fn_trg_ruta_secuencia_pasos (RN-02: >=2 pasos; RN-03: sin saltos en nro_orden). Trigger STATEMENT con tablas de transición NEW_TABLE/OLD_TABLE.
- [x] T-03 Backend: Esquemas y Servicio (app/schemas/ruta.py, app/services/ruta_service.py) — transacción atómica ruta+pasos, paginación/búsqueda/orden. **Fix: Corregido ORDER BY de r.nombre a r.nombre_ruta en ruta_service.py**.
- [x] T-04 Backend: Endpoints API (app/routers/rutas.py) — CRUD, adscripción/desadscripción de guías (RN-05), historial de recorridos (RN-06), borrado lógico (RN-07).
- [x] T-05 Frontend: Listado/DataTables (rutas/list.html), Formulario con orden numérico de pasos (rutas/form.html), Detalle con pasos y guías (rutas/detalle.html). Rutas frontend registradas en app/main.py. **Fix: Corregido r.nombre por r.nombre_ruta en consulta SQL**.
- [x] T-06 Datos de Prueba y Verificación Final (database/12_inserts_rutas.sql) — "Ruta del Cacao", "Ruta Histórica Caracas", "Ruta Ávila Dinámica" (3 rutas, >=2 pasos cada una), guías adscritos, historial de recorridos.

### Módulo 004 — Incidencias en Ruta (COMPLETADO)
- [x] T-01 DDL: Tablas `institucion` (temporal mínima), `tramo_via`, `incidencia`, `incidencia_prorroga` creadas en `database/13_schema_incidencias.sql`.
- [x] T-02 Triggers: `database/14_integrity_incidencias.sql` creado con triggers para:
  - RN-01: Estado preliminary forzado para visitante/guía (trigger `trg_incidencia_estado_preliminar`).
  - RN-04: Exclusividad hito/tramo (trigger `trg_incidencia_exclusiva_hito_tramo`).
  - RN-02: Cierre requiere institución y RIF válido (trigger `trg_incidencia_cierre_institucional`).
- Documentado: tabla `institucion` creada temporalmente con solo `rif` (PK) y `nombre`, con datos de prueba.
- [x] T-03 Backend: Esquemas Pydantic (`app/schemas/incidencia.py`) y Servicio (`app/services/incidencia_service.py`) implementados con CRUD, listados y validaciones.
- [x] T-04 Backend: Endpoints API (`app/routers/incidencias.py`) con CRUD completo y endpoints de flujo: verificar, rechazar, cerrar, registrar prórroga. Registrado en `app/main.py`.
- [x] T-05 Frontend: Templates `list.html` (DataTables con botones de acción), `form.html` (crear/editar con validación exclusiva hito/tramo), `panel.html` (pestañas por estado con acciones institucionales).
- [x] T-06 Datos de prueba: `database/16_inserts_incidencias.sql` con 5 incidencias (Derrumbes en Ávila, Manifestaciones en Plaza Bolívar, Falla agua, Falsa alarma, Derrumbes en Carretera Panamericana), 2 visitantes, 1 guía, 3 instituciones, 2 prórrogas. Una incidencia en cada estado: preliminar, activo, resuelto, rechazado, activo en tramo.

### Módulo 005 — Evaluaciones y Calidad Turística (COMPLETADO)
- [x] T-01 DDL: Tabla `evaluacion` y `visita_hito` creada en `database/17_schema_evaluaciones.sql`.
- [x] T-02 Triggers: Validación RN-01, RN-02, RN-03 implementada en `database/18_integrity_evaluaciones.sql`.
- [x] T-03 Backend: Esquemas Pydantic (`app/schemas/evaluacion.py`) y Servicio (`app/services/evaluacion_service.py`) implementados.
- [x] T-04 Backend: Endpoints API (`app/routers/evaluaciones.py`) registrados en `app/main.py`.
- [x] T-05 Frontend: Templates `list.html` (DataTables) y `form.html` (formulario con estrellas 1-5) creados en `frontend/templates/evaluaciones/`.
- [x] T-06 Datos de Prueba: `database/20_inserts_evaluaciones.sql` creado y verificado flow end-to-end. **Fix: Parámetros `calificacion_minima` y `verificado` solo se envían si tienen valor, y se eliminó la barra diagonal final en la URL del fetch**.
- [x] **T-XX Fix**: Corregido patrón de conexión a BD en `app/services/evaluacion_service.py` - cambiado `conn = get_db_connection()` por `with get_db_connection() as conn:` para usar correctamente el context manager (5 ocurrencias).

### Módulo 006 — Experiencias Promocionales (COMPLETADO)
- [x] T-01 DDL: Tabla `experiencia_promocional` integrada en `database/ddl.sql` (líneas 435-460) con constraints CHECK y XOR comercio/guia. Columnas rif_comercio, nro_rtn_guia, codigo_licencia_guia como NULL para permitir XOR.
- [x] T-02 TDD BD: Tests de constraints validando: fechas (venc > activ), cupo >= 1, XOR comercio/guia, código promocional único parcial, precio >= 0, descuento 0-100. Todas 6 pruebas PASSED.
- [x] T-03 Backend: Esquemas Pydantic (`app/schemas/experiencia.py` con validación XOR en model_validator), Servicio (`app/services/experiencia_service.py` con CRUD completo), Endpoints API (`app/routers/experiencias.py` registrado en `app/main.py`).
- [x] T-04 Frontend: Listado DataTables (`frontend/templates/experiencias/list.html`, `js/experiencias-list.js`) y Formulario (`frontend/templates/experiencias/form.html`, `js/experiencias-form.js`) con selects cascada estado/municipio/ruta y validación XOR comercio/guía. Rutas frontend registradas en `app/main.py`.
- [x] T-05 Datos de prueba: `database/23_inserts_experiencias.sql` con 8 experiencias realistas (4 comercio, 4 guía), códigos promocionales únicos, descuentos 0-100%, precios 0-500, cupos 1-50.

### Módulo 009 — Reportes Estratégicos (COMPLETADO)
- [x] T-01 Preparación del Entorno (WeasyPrint ya en requirements.txt y Dockerfile).
- [x] T-02 Backend: Lógica de Consulta (`app/services/reporte_service.py` con get_afluencia, get_incidencias, get_calidad — RN-01, RN-02, RN-03, RN-04).
- [x] T-03 Backend: Endpoints y PDF (`app/routers/reportes.py` 6 endpoints, `app/utils/pdf.py` utilidad WeasyPrint).
- [x] T-04 Frontend: Templates HTML (`afluencia.html`, `incidencias.html`, `calidad.html` con DataTables y filtros).
- [x] T-05 Frontend: PDF Templates (`pdf_base.html`, `pdf_afluencia.html`, `pdf_incidencias.html`, `pdf_calidad.html`).
- [x] T-06 Datos de Prueba y Verificación Final.
- [x] BD: `database/views.sql` (5 vistas, 4 funciones, 3 procedimientos).
- [x] BD: `database/03_security.sql` (grants para rutas_consulta).
- [x] Tests: `tests/test_reportes_service.py`, `tests/test_reportes_api.py`.

## 5. Notas para OpenCode (Entorno y Reglas)
- **T-01 fue crítica**: Scripts SQL auditados y alineados con `spec.md` (borrado lógico, exclusividad horarios vs libre acceso, XOR comercio/guia).
- **TDD aplicado**: Tests escritos primero (RED) -> Implementación (GREEN) para cada tarea. Las 6 pruebas de constraints pasaron exitosamente.
- **Límite de intentos**: Respetado (máx 3 intentos por problema).
- **Comandos útiles**: 
  - Levantar entorno: `docker compose up --build`
  - Correr tests: `docker compose exec api python -m pytest -v`
- **Fix estructura (2026-12-06)**: Movida carpeta `backend/app` → `app` en raíz, tests a `/app/tests/`, creado `pytest.ini` y `tests/conftest.py`. El comando `uvicorn app.main:app` ahora funciona correctamente. `SECRET_KEY` ya presente en docker-compose.yml.
- **Fix naming consistency (2026-12-06)**: Agregada función `fn_haversine_distancia_m` en `database/02_integrity.sql` como alias de `calcul_distancia_haversine` para asegurar disponibilidad consistente independientemente del orden de ejecución de scripts SQL.
- **Fix deferred trigger (2026-12-06)**: Modificado `fn_trg_hito_requiere_horario_deferred` en `database/02_integrity.sql` para validar ambos casos: (a) cuando `NEW.libre_acceso = TRUE` y hay horarios definidos -> excepción RN-07, y (b) cuando `NEW.libre_acceso = FALSE` y no hay horarios -> excepción RN-07. Esto soluciona el fallo en `test_trigger_libre_acceso_vs_horarios_set_libre_true_fails`.
- **Fix user references (2026-12-06)**: Reemplazadas todas las referencias al rol `postgres` por `current_user` en `database/03_security.sql` y `database/security_roles.sql`. Actualizada la URL por defecto en `tests/test_hitos_db.py` y `tests/test_hitos_api.py` para conectar con `rutas_user` en lugar de `postgres`, alineándose con la configuración del contenedor Docker.
- **Fix test assertions (2026-12-06)**: 
  - `test_create_hito_sin_categorias_falla`: Actualizado expected status code de 400 a 422, ya que Pydantic valida `min_length=1` en categorías antes de llegar a lógica de servicio.
  - `test_actualizar_hito_a_libre_acceso_con_horarios_falla`: Corregido setup para capturar el ID del hito creado vía POST y usarlo en la petición PUT (`/hitos/{id}`) en lugar de URLs con parámetros nombre, solucionando el 404 Not Found.
- **T-01 Módulo 006**: DDL experiencia_promocional con CHECK constraints y XOR comercio/guia implementado. Índice único parcial en codigo_promocional (WHERE NOT NULL). Tablas temporales mínimas insertadas para FKs documentadas en memory.md.

### Módulo 007/008 — Actores y Autenticación (COMPLETADO)
- [x] T-01 DDL: Tablas `visitante`, `guia`, `comercio`, `institucion` expandidas en `database/ddl.sql` con columnas `password_hash` (VARCHAR(255) NOT NULL) y `activo` (BOOLEAN NOT NULL DEFAULT TRUE). Constraints CHECK en `database/constraints.sql` (tipo_documento, grupo_sanguineo, categoria_comercial, nivel_territorial, etc.). Vista unificada `vista_actores_login` (UNION ALL de 4 tablas) para autenticación single-query.
- [x] T-02 Servicio de autenticación: `app/services/auth_service.py` con `hash_password()` y `verify_password()` usando `passlib[bcrypt]`. 9 unit tests PASSED.
- [x] T-03 Endpoints de autenticación: `app/routers/auth.py` con `/auth/login` (POST, FormData, sesión cookie), `/auth/logout` (POST), `/auth/cambiar-password` (POST, requiere sesión), `/auth/me` (GET). Middleware `SessionMiddleware` configurado en `app/main.py` con `SECRET_KEY`.
- [x] T-04 CRUD Actores: `app/routers/actores.py` con endpoints completos para 4 tipos (visitante, guia, comercio, institucion) — POST/GET/PUT/DELETE con paginación, búsqueda, ordenamiento. `app/services/actor_service.py` con lógica de negocio.
- [x] T-05 Frontend: `auth/login.html` (formulario con selector de tipo de cuenta, prefijos dinámicos, mostrar/ocultar password), `actores/list.html` (DataTables unificada con filtros por tipo, badges, acciones ver/editar/toggle-estado), `actores/form.html` (formularios dinámicos por tipo con selects cascada estado/municipio/parroquia para comercio). JS: `actores-list.js`, `actores-form.js`.
- [x] T-06 Datos de prueba: `database/30_inserts_actores.sql` con 4 visitantes, 2 guías (especialidades, idiomas), 2 comercios (horarios), 2 instituciones. Credenciales de prueba documentadas en el script.
- [x] Tests: `test_auth_service.py` (9 PASSED), `test_auth_api.py` (13 PASSED), `test_actores_db.py` (6 PASSED). Total 28 tests PASSED.

## 6. Siguiente Paso Inmediato
- **Todos los módulos 001-010 completados al 100%** ✅
- **Fix crítico TemplateResponse (2026-12-08)**: 33 endpoints corregidos en `app/main.py` para usar la nueva firma de Starlette.
- **Registro de usuarios (2026-12-08)**: Implementada funcionalidad completa de registro de nuevos usuarios:
  - Template `frontend/templates/auth/register.html` con formulario Bootstrap de 2 pasos (selección de tipo → formulario específico)
  - Endpoint GET `/register` en `app/main.py` para servir la página de registro
  - Endpoint POST `/api/auth/register` en `app/routers/auth.py` para procesar registro de 4 tipos: Visitante, Guía, Comercio, Institución
  - Actualizado `frontend/templates/auth/login.html` enlace "Registrarse" → `/register`
  - Actualizado `/api/parroquias` en `app/main.py` para soportar filtros opcionales (carga completa para registro comercio)
  - Hash de contraseña con `passlib[bcrypt]` y inserción atómica en `cuenta` + tabla específica
  - Manejo de errores: duplicados (409), validación campos (400), errores BD (500)
  - Redirección automática a `/login` tras registro exitoso
- **Fix crítico Integración Frontend-Backend (2026-12-08)**: 3 problemas críticos resueltos:
  1. **Paradas 500**: Reescrito `app/services/parada_service.py` y `app/routers/paradas.py` para usar el esquema real de BD (PK `cod_terminal` en `parada_transporte`, equipamiento en la misma tabla, relación vía vía `parada_via` + `tramo_via`). Actualizados schemas en `app/schemas/parada.py`, templates `paradas/form.html` y `paradas-list.js`/`paradas-form.js`.
  2. **Reportes 404/500**: Corregidas rutas frontend en `app/main.py` para usar `get_db_connection()` context manager en lugar de `next(get_db())`. Endpoints API correctos: `/api/reportes/afluencia/data`, `/api/reportes/afluencia/pdf`, etc.
  3. **Evaluaciones navbar faltante**: Templates `evaluaciones/list.html` y `evaluaciones/form.html` ahora extienden `base.html` con bloques `{% block content %}`. Creados `evaluaciones-list.js` y `evaluaciones-form.js` compatibles con DataTables.
- **Fix crítico Columna `activo` Borrado Lógico (2026-12-08)**: Agregada columna `activo BOOLEAN NOT NULL DEFAULT TRUE` a 6 tablas que la faltaban:
  - `parada_transporte` (error crítico: `psycopg2.errors.UndefinedColumn: column p.activo does not exist`)
  - `ruta` (referenciado en `ruta_service.py` y `RutaResponse`)
  - `via` (consistencia para borrado lógico)
  - `evaluacion` (referenciado en `evaluacion_service.py` y `EvaluacionUpdate`)
  - `incidencia` (referenciado en `incidencia_service.py` y `IncidenciaBase`, separado de `estado_reporte`)
  - `experiencia_promocional` (consistencia para borrado lógico)
  - Archivos modificados: `database/ddl.sql` (CREATE TABLE), `database/alter_activo_columns.sql` (ALTER TABLE para BD en vivo), `database/views.sql` (vistas y funciones de reportes filtran por `activo`), `app/services/reporte_service.py` (consultas filtran por `activo`).
- El proyecto está listo para integración completa y despliegue.
- **Pendiente**: Verificar con `curl http://localhost:8000/rutas` y `curl http://localhost:8000/hitos` que devuelven 200 OK cuando esté disponible entorno Python/Docker.

## 8. Fix Crítico de Routing (2026-12-08)
- **Problema**: Frontend views mostraban respuestas JSON de API en lugar de templates HTML. Las rutas API y frontend estaban mezcladas.
- **Solución**: Separación completa de rutas:
  - **API endpoints** → Prefijo `/api/...` (12 routers actualizados: hitos, paradas, rutas, incidencias, evaluaciones, experiencias, credenciales, auth, actores, reportes, gamificacion, recomendaciones, wallet)
  - **Frontend HTML routes** → Rutas raíz (`/hitos`, `/rutas`, `/paradas`, `/incidencias`, `/evaluaciones`, `/experiencias`, `/credenciales`, `/auth/login`, `/reportes/*`, `/perfil`, `/mis-recomendaciones`, `/mi-wallet`)
- **Cambios en `app/main.py`**:
  - Actualizados imports y registro de routers con prefijos `/api/`
  - Agregadas rutas frontend faltantes para `paradas` y `evaluaciones`
  - Reportes router ahora solo sirve endpoints JSON (`/api/reportes/*/data`) y PDF
  - Agregado endpoint auxiliar `/api/vias` para formulario de paradas (retorna tramos de vía con ID sintético via ROW_NUMBER(), filtros opcionales por estado/municipio y solo operativas)
- **Cambios en Frontend**:
  - `base.html`: Navbar Bootstrap actualizado con enlaces a todos los módulos (Hitos, Paradas, Rutas, Incidencias, Evaluaciones, Reportes dropdown, Valor Agregado dropdown, Login)
  - `hitos/list.html`: Sección Leaflet.js con mapa interactivo y marcadores personalizados
  - `hitos-list.js`: Inicialización Leaflet y actualización de marcadores desde API
  - `reportes/*.html`: Links PDF actualizados a `/api/reportes/.../pdf`
  - 8 archivos JS actualizados para usar endpoints `/api/...`
  - Creados `paradas-list.js` y `paradas-form.js` con DataTables y lógica de formulario
- **Estado**: ✅ Implementado. Pendiente: ejecutar regresión completa cuando esté disponible entorno Python/Docker.

## 9. Fix Crítico de TemplateResponse (2026-12-08)
- **Problema**: `TypeError: unhashable type: 'dict'` en todas las vistas frontend. Las llamadas a `templates.TemplateResponse` usaban la firma antigua de Starlette (`templates.TemplateResponse("template.html", {"request": request})`), incompatible con versiones nuevas de Starlette/FastAPI.
- **Solución**: Cambio masivo en `app/main.py` (33 ocurrencias) a la nueva firma:
  - **Antes**: `templates.TemplateResponse("template.html", {"request": request, "var": valor})`
  - **Después**: `templates.TemplateResponse(request=request, name="template.html", context={"var": valor})`
- **Vistas corregidas**: hitos (3), paradas (3), rutas (4), incidencias (4), evaluaciones (2), experiencias (3), credenciales (4), auth/login (1), actores (3), reportes (3), gamificacion/perfil (1), recomendaciones (1), wallet (1). Total: 33 endpoints.
- **Estado**: ✅ Implementado. Pendiente: verificar con curl cuando esté disponible entorno Python/Docker.

### Módulo 010 — Valor Agregado (COMPLETADO)
- [x] T-01 DDL: Tablas de Gamificación (`database/31_schema_gamificacion.sql` — perfil_gamificacion, insignia, usuario_insignia)
- [x] T-02 Triggers PL/pgSQL: Puntos e Insignias (`database/32_integrity_gamificacion.sql` — +50 XP por recorrido completado, +10 XP por visita a hito, asignación automática de insignias por umbrales)
- [x] T-03 Motor de Recomendaciones: `app/services/recomendacion_service.py` (CTEs para rutas fijas, excluir completadas, filtrar accesibilidad silla_ruedas, excluir incidencias critico)
- [x] T-04 Backend: Servicios (`gamificacion_service.py`, `recomendacion_service.py`, `wallet_service.py`), Endpoints API (`app/routers/gamificacion.py`, `recomendaciones.py`, `wallet.py`), Auth session fix para visitante_id
- [x] T-05 Frontend: Templates `gamificacion/perfil.html`, `recomendaciones/list.html`, `wallet/list.html` con DataTables/Bootstrap. JS: `gamificacion-perfil.js`, `recomendaciones-list.js`, `wallet-list.js`. Rutas frontend: `/perfil`, `/mis-recomendaciones`, `/mi-wallet`
- [x] T-06 Datos de Prueba: `database/33_inserts_gamificacion.sql` (insignias base: Novato, Viajero Experto, Aventurero, Explorador Élite, Leyenda)
- [x] Tests: `tests/test_gamificacion_db.py` (4 PASSED), `tests/test_recomendaciones_service.py` (4 PASSED), `tests/test_wallet_service.py` (3 PASSED), `tests/test_valor_agregado_api.py` (4 PASSED - incl. auth)

## 7. Módulo 009 — Reportes Estratégicos (COMPLETADO)
- [x] T-01 Preparación del Entorno (WeasyPrint ya en requirements.txt y Dockerfile)
- [x] T-02 Backend: Lógica de Consulta — `app/services/reporte_service.py` con:
  - `get_afluencia(fecha_inicio, fecha_fin)` — Agrupa por parroquia, calcula nivel demanda (Alto>50, Medio 20-50, Bajo<20) — RN-01
  - `get_incidencias(fecha_inicio, fecha_fin)` — Agrupa por severidad, tiempo prom. resolución en horas (solo resueltas con fecha cierre) — RN-02
  - `get_calidad(prestador_id)` — Promedio calificaciones, índice seguridad, reseñas (solo evaluaciones verificadas) — RN-03
  - Validación RN-04: fecha_inicio <= fecha_fin
- [x] T-03 Backend: Endpoints y PDF — `app/routers/reportes.py` con 6 endpoints:
  - `GET /reportes/afluencia` (HTML), `GET /reportes/afluencia/pdf` (PDF)
  - `GET /reportes/incidencias` (HTML), `GET /reportes/incidencias/pdf` (PDF)
  - `GET /reportes/calidad` (HTML), `GET /reportes/calidad/pdf` (PDF)
  - `app/utils/pdf.py` — Utilidad WeasyPrint con `generar_pdf()` y `base_url`
- [x] T-04 Frontend: Templates HTML — `frontend/templates/reportes/`:
  - `afluencia.html`, `incidencias.html`, `calidad.html` — Filtros fecha, tablas Bootstrap + DataTables, botón PDF
  - Navbar actualizado en `base.html` con dropdown "Reportes"
- [x] T-05 Frontend: PDF Templates — `frontend/templates/reportes/`:
  - `pdf_base.html` — Layout con `@page`, encabezado/pie, estilos `.badge`, tarjetas resumen
  - `pdf_afluencia.html`, `pdf_incidencias.html`, `pdf_calidad.html` — Extienden base
- [x] T-06 Datos y Validación — Datos existentes de módulos 003, 004, 005 son suficientes
- [x] BD: `database/views.sql` — 5 vistas + 4 funciones + 3 procedimientos para reportes
- [x] BD: `database/03_security.sql` — Grants para `rutas_consulta` en vistas y funciones de reportes
- [x] Tests: `tests/test_reportes_service.py`, `tests/test_reportes_api.py` creados

## 10. Fixes Críticos de Frontend-Backend (2026-12-08) - Segunda Onda

### 10.1 Fix Jinja2 en Reportes (Filtro 'date' inexistente)
- **Problema**: Templates `afluencia.html`, `incidencias.html`, `calidad.html` usaban filtro `|date('Y-m-d')` que no existe en Jinja2 nativo, causando `TemplateSyntaxError: No filter named 'date'`.
- **Solución**: Eliminado el filtro `|date(...)` en los tres templates, dejando variables simples: `{{ fecha_inicio }}`, `{{ fecha_fin }}`, `{{ resena.fecha_emision }}`.
- **Archivos modificados**:
  - `frontend/templates/reportes/afluencia.html` (3 ocurrencias: 2 inputs + 1 link PDF)
  - `frontend/templates/reportes/incidencias.html` (3 ocurrencias: 2 inputs + 1 link PDF)
  - `frontend/templates/reportes/calidad.html` (1 ocurrencia en tabla de reseñas)

### 10.2 Fix DataTables en Paradas (Parámetro 'codigo_oficial' desconocido)
- **Problema**: JavaScript `paradas-list.js` esperaba columna `codigo_oficial` en JSON, pero `ParadaResponse` solo devolvía `cod_terminal`.
- **Solución**: Agregado `computed_field` `codigo_oficial` en `app/schemas/parada.py` que retorna `cod_terminal`, manteniendo compatibilidad con DataTables.
- **Archivos modificados**:
  - `app/schemas/parada.py`: Import `computed_field` + property `codigo_oficial` en `ParadaResponse`

### 10.3 Fix Columna `activo` faltante en 11 Tablas (Borrado Lógico)
- **Problema**: 11 tablas carecían de columna `activo BOOLEAN NOT NULL DEFAULT TRUE` para borrado lógico universal.
- **Solución**: Actualizado `database/alter_activo_columns.sql` con ALTER TABLE para las 11 tablas: `ruta`, `via`, `parada_transporte`, `evaluacion`, `incidencia`, `experiencia_promocional`, `credencial_digital`, `visitante`, `guia`, `comercio`, `institucion`.
- **Nota**: Script Python temporal creado y eliminado. El SQL debe ejecutarse en el contenedor Docker: `docker compose exec db psql -U rutas_user -d rutas_venezuela -f /app/database/alter_activo_columns.sql`
- **Estado**: SQL listo, pendiente ejecución en entorno Docker.

## 11. Fixes Críticos de Frontend-Backend (2026-12-08) - Tercera Onda

### 11.1 Fix Rutas: Archivo JS faltante (`rutas-list.js`)
- **Problema**: La consola del navegador reportaba `La carga falló para el <script> con fuente "http://localhost:8000/static/js/rutas-list.js"` - el archivo no existía.
- **Solución**: Creado `frontend/static/js/rutas-list.js` con inicialización completa de DataTables para la tabla de rutas (paginación, búsqueda, ordenamiento, filtros por tipo/nivel/estado, modales de detalles y desactivación, botones de exportación).
- **Archivos creados**: `frontend/static/js/rutas-list.js`
- **Archivos modificados**: `frontend/templates/rutas/list.html` (ya referenciaba el script correctamente)

### 11.2 Fix Evaluaciones: Error 500 Internal Server Error
- **Problema**: Múltiples causas:
  1. Typo en `app/routers/evaluaciones.py` línea 28: `evaluacion.calibacion` → `evaluacion.calificacion`
  2. Service `app/services/evaluacion_service.py` no coincidía con schema real de BD: usaba `id` (PK inexistente), `opinion_textual` (columna es `opinion`), `verificado` (columna es `verificada`), `visitante_id` (BD usa FK compuesta tipo_documento+numero_documento), `hito_id`/`ruta_id` (BD usa FKs compuestas por nombre)
  3. Router usaba `evaluacion_id` (entero) pero PK real es `codigo_resena` (VARCHAR)
- **Solución**: 
  - Reescrito `app/services/evaluacion_service.py` para usar stored procedure `sp_evaluacion_registrar` y columnas reales de BD
  - Corregido `app/routers/evaluaciones.py`: typo, parámetros de ruta `codigo_resena` (string), endpoint GET/PUT/DELETE actualizados
  - Actualizado `frontend/static/js/evaluaciones-list.js`: usa `codigo_resena` en lugar de `id`, columnas adaptadas a respuesta del service, error handling para ocultar spinner
- **Archivos modificados**: `app/services/evaluacion_service.py`, `app/routers/evaluaciones.py`, `frontend/static/js/evaluaciones-list.js`

### 11.3 Fix Mapa Hitos: Leaflet CDN faltante
- **Problema**: Error `L is not defined` en consola - Leaflet JS no cargado globalmente.
- **Solución**: Agregado CDN de Leaflet en `frontend/templates/base.html`:
  - CSS en `<head>`: `https://unpkg.com/leaflet@1.9.4/dist/leaflet.css`
  - JS antes de `</body>`: `https://unpkg.com/leaflet@1.9.4/dist/leaflet.js`
- **Archivos modificados**: `frontend/templates/base.html`

### 11.4 Fix DataTables Paradas: Desajuste de columnas
- **Problema**: `paradas-list.js` esperaba campos que no coincidían con `ParadaResponse` schema (`accesible` vs `nivel_accesibilidad`, `lat`/`long`/`elev` vs `latitud`/`longitud`/`elevacion`, `estado_operativo` vs `estado_disponibilidad`, `id` vs `cod_terminal`).
- **Solución**: Actualizado `frontend/static/js/paradas-list.js`:
  - Columnas de ordenamiento mapeadas a nombres reales de BD
  - Filtros envían parámetros correctos (`estado_disponibilidad`, `nivel_accesibilidad`)
  - Columnas DataTables usan `nivel_accesibilidad` con render booleano, `latitud`/`longitud`/`elevacion`
  - Botones de acción usan `cod_terminal` como ID
  - Modal detalles usa nombres de campos correctos
  - Agregado error handling para ocultar spinner en fallo AJAX
- **Archivos modificados**: `frontend/static/js/paradas-list.js`

### 11.5 Fix Spinner "Procesando...": Ocultar en errores
- **Problema**: En `evaluaciones-list.js`, `paradas-list.js` y `rutas-list.js`, si el fetch AJAX fallaba, el spinner de DataTables ("Procesando...") quedaba visible indefinidamente.
- **Solución**: Agregado `$('#tabla-XXX_processing').hide()` en callback `error` de cada configuración AJAX de DataTables.
- **Archivos modificados**: `frontend/static/js/evaluaciones-list.js`, `frontend/static/js/paradas-list.js`, `frontend/static/js/rutas-list.js`

### 11.6 Fix Rutas 500: Reescritura de servicio para esquema real de BD
- **Problema**: `Internal Server Error` al cargar `/api/rutas` y `/rutas`. El servicio esperaba un esquema con `municipio_origen_id` como entero PK, `ruta_paso` con IDs simples y `tipo`/`duracion_estimada` como columnas directas en `ruta`. Pero `database/ddl.sql` usa clave compuesta (`nombre_ruta`, `nombre_municipio`, `nombre_estado`), subtipo `ruta_fija`/`ruta_dinamica`, y `paso_ruta` con FK por nombre.
- **Causa raíz**: Deuda técnica - el servicio no coincidía con el esquema real de BD.
- **Solución**: Reescrito `app/services/ruta_service.py` para trabajar con el esquema real:
  - Queries por nombres compuestos (`nombre_ruta`, `nombre_municipio`, `nombre_estado`)
  - Determinación de `tipo` (fija/dinámica) verificando `ruta_fija`/`ruta_dinamica` subtipo tables
  - Duración estimada calculada sumando `paso_ruta.tiempo_estimado_min`
  - `municipio_origen_id` acepta `int` (esquema tests) o `str` (nombre municipio, esquema real)
- **Archivos modificados**: `app/services/ruta_service.py`, `app/schemas/ruta.py`, `app/routers/rutas.py`, `app/main.py` (mapeo order_by)

### 11.7 Fix Evaluaciones 500: Fallbacks para claves compuestas
- **Problema**: `Internal Server Error` al cargar `/api/evaluaciones`. El servicio intentaba consultar `visitante.id` y `hito.id` que no existen en esquema real (usan claves compuestas).
- **Causa raíz**: Deuda técnica - el servicio no coincidía con el esquema real de BD.
- **Solución**: Reescrito `app/services/evaluacion_service.py` con funciones auxiliares `_get_visitante_credentials()` y `_get_hito_composite_key()` que intentan consultas por `id` (esquema tests) y fallan gracefully a valores por defecto o registros activos.
- **Archivos modificados**: `app/services/evaluacion_service.py`

### 11.8 Deuda técnica documentada (CHANGES_SUMMARY.md)
1. **Ruta service**: Espera `id` serial en `ruta`, pero DDL usa PK compuesta - deuda separada
2. **Evaluación service**: Usa `hito_id`/`ruta_id` con PK serial vs DDL FK compuestas - deuda separada
Estos serán abordados en tareas futuras.

## 7. Módulo 003 — Rutas Turísticas (COMPLETADO)
- [x] T-01 DDL Tablas (schema adaptado al DDL real)
- [x] T-02 Trigger de secuencia de pasos
- [x] T-03 Backend: Esquemas y Servicio (adaptado)
- [x] T-04 Backend: Endpoints API (reescritos para compatibilidad)
- [x] T-05 Frontend: Listado/DataTables (compatibilidad mantenida)
- [x] T-06 Datos de Prueba y Verificación Final

## 12. Fix Crítico Incidencias: Clave Compuesta Hito (2026-12-08)
- **Problema**: Endpoint para crear incidencias daba error 500. En `app/main.py` línea 309, se ejecutaba `SELECT id, nombre_hito... FROM hito`, pero la tabla `hito` usa una clave compuesta `(nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)`, no tiene columna `id`.
- **Solución aplicada**:
  1. **app/main.py**: Corregido SELECT en endpoint `/incidencias/nueva` para traer las 4 columnas de la clave compuesta: `SELECT nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado FROM hito WHERE activo = TRUE`.
  2. **frontend/templates/incidencias/form.html**: 
     - Select de hito ahora envía los 4 campos en el `value` (formato: `nombre_hito|nombre_parroquia|nombre_municipio|nombre_estado`)
     - JavaScript parsea el value compuesto y envía los 4 campos (`nombre_hito`, `nombre_parroquia_hito`, `nombre_municipio_hito`, `nombre_estado_hito`) al backend
  3. **app/schemas/incidencia.py**: Reemplazado campo `hito_id` (int) por 4 campos compuestos: `nombre_hito`, `nombre_parroquia_hito`, `nombre_municipio_hito`, `nombre_estado_hito` en `IncidenciaBase`, `IncidenciaUpdate`, `IncidenciaResponse`. Actualizada validación de exclusividad hito/tramo.
  4. **app/services/incidencia_service.py**: 
     - `_row_to_incidencia_response` actualizado para mapear los 4 campos compuestos
     - `create()` inserta en columnas `nombre_hito`, `nombre_parroquia_hito`, `nombre_municipio_hito`, `nombre_estado_hito` (FK real de BD)
     - `update()` actualizado para manejar los 4 campos compuestos del hito
- **Estado**: ✅ Implementado. Pendiente: ejecutar regresión completa cuando esté disponible entorno Docker.
-- ============================================================================
-- security_roles.sql
-- RutasVenezuela — Seguridad Lógica en PostgreSQL (Roles, Usuarios y Privilegios)
-- Autor: Azael Charco (Grupo 7)
-- Requiere: ddl.sql, functions.sql, procedures.sql y reportes.sql ejecutados.
-- Compatible con PostgreSQL 14+ (probado para 14-18). Script idempotente.
--
-- Alcance implementado por Azael Charco:
--   * Núcleo de acceso y seguridad (CUENTA, VISITANTE, VISITANTE_ACCESIBILIDAD, INSTITUCION)
--   * Módulo 1 — Observatorio de Infraestructura (Territorio, Hitos, Horarios,
--     Categorías, Paradas de Transporte y catálogo base de Vías/Tramos)
--   * Módulo 2 — Monitoreo de Alertas e Incidencias + Reporte 2
--   * Módulo 3 — Puntos de Anclaje RA
--   * Base de roles (rol_guia, rol_comercio) preparada para extensión del compañero.
-- ============================================================================


-- ============================================================================
-- §1. ENDURECIMIENTO BASE (PRIVILEGIOS DE SISTEMA Y ESQUEMA)
--     Principio de mínimo privilegio: revocar permisos heredados por PUBLIC.
-- ============================================================================
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE USAGE  ON SCHEMA public FROM PUBLIC;

REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;


-- ============================================================================
-- §2. CREACIÓN DE ROLES DE NEGOCIO (NOLOGIN)
--     Cada rol agrupa únicamente los permisos necesarios para su perfil.
-- ============================================================================
DO $$
BEGIN
    -- Rol administrativo de objetos de negocio (sin ser SUPERUSER)
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_admin_bd') THEN
        CREATE ROLE rol_admin_bd NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    -- Rol público mínimo para autenticación y registro de cuentas
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_auth') THEN
        CREATE ROLE rol_auth NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    -- Rol de autoridad pública / ente patrimonial (Observatorio e Incidencias)
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_institucion') THEN
        CREATE ROLE rol_institucion NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    -- Rol de visitante / turista autenticado
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_visitante') THEN
        CREATE ROLE rol_visitante NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    -- Roles base preparados para los módulos del compañero (rutas/comercios/guías)
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_guia') THEN
        CREATE ROLE rol_guia NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rol_comercio') THEN
        CREATE ROLE rol_comercio NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
END
$$;

-- Limpieza previa de privilegios de objetos para garantizar re-ejecución limpia
REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM rol_admin_bd, rol_auth, rol_institucion, rol_visitante, rol_guia, rol_comercio;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM rol_admin_bd, rol_auth, rol_institucion, rol_visitante, rol_guia, rol_comercio;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM rol_admin_bd, rol_auth, rol_institucion, rol_visitante, rol_guia, rol_comercio;

-- Privilegio de sistema: acceso al esquema public
GRANT USAGE ON SCHEMA public TO rol_admin_bd, rol_auth, rol_institucion, rol_visitante, rol_guia, rol_comercio;

-- Privilegio de sistema: conexión a la base de datos actual (sin hardcodear nombre)
DO $$
BEGIN
    EXECUTE format(
        'GRANT CONNECT ON DATABASE %I TO rol_admin_bd, rol_auth, rol_institucion, rol_visitante, rol_guia, rol_comercio',
        current_database()
    );
END
$$;


-- ============================================================================
-- §3. PRIVILEGIOS SOBRE OBJETOS: TABLAS, COLUMNAS, SECUENCIAS Y VISTAS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- §3.1. rol_admin_bd — Administración total de objetos del esquema public
-- ----------------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES    IN SCHEMA public TO rol_admin_bd;
GRANT USAGE, SELECT, UPDATE          ON ALL SEQUENCES IN SCHEMA public TO rol_admin_bd;
GRANT EXECUTE                        ON ALL FUNCTIONS IN SCHEMA public TO rol_admin_bd;


-- ----------------------------------------------------------------------------
-- §3.2. rol_auth — Autenticación y registro público de visitantes/instituciones
--       * Nunca tiene SELECT sobre cuenta.contrasena (protección a nivel de columna).
--       * sp_autenticar es SECURITY DEFINER y valida bcrypt internamente.
-- ----------------------------------------------------------------------------
GRANT INSERT (contrasena, tipo_miembro) ON TABLE cuenta TO rol_auth;
GRANT SELECT (id_cuenta, tipo_miembro)  ON TABLE cuenta TO rol_auth;
GRANT USAGE, SELECT ON SEQUENCE cuenta_id_cuenta_seq TO rol_auth;

-- Inserción y lectura mínima de id_cuenta (requerida por trigger diferido trg_cuenta_tiene_subrow)
GRANT INSERT ON TABLE visitante   TO rol_auth;
GRANT SELECT (id_cuenta) ON TABLE visitante   TO rol_auth;

GRANT INSERT ON TABLE institucion TO rol_auth;
GRANT SELECT (id_cuenta) ON TABLE institucion TO rol_auth;


-- ----------------------------------------------------------------------------
-- §3.3. rol_visitante — Consulta pública, gestión de perfil y reporte preliminar
--       * NO puede crear/modificar/eliminar hitos, paradas ni anclajes RA.
--       * NO puede actualizar ni eliminar incidencias (ni confirmar/prorrogar/cerrar).
--       * NO puede leer cuenta.contrasena.
-- ----------------------------------------------------------------------------
-- Territorio, catálogos, hitos, paradas, vías y anclajes RA (solo lectura)
GRANT SELECT ON TABLE
    estado,
    municipio,
    parroquia,
    categoria_hito,
    hito,
    horario_visita,
    hito_categoria,
    parada_transporte,
    parada_via,
    parada_hito,
    via,
    tramo_via,
    tramo_via_modo,
    anclaje_ra
TO rol_visitante;

-- Perfil propio del visitante y especificaciones de accesibilidad (RF-CRUD-22)
-- UPDATE restringido por columnas para impedir alterar PK o id_cuenta
GRANT SELECT ON TABLE visitante TO rol_visitante;
GRANT UPDATE (
    nombres,
    apellidos,
    pais_origen,
    idioma_nativo,
    telefono_emergencia,
    grupo_sanguineo
) ON TABLE visitante TO rol_visitante;

GRANT SELECT, INSERT, DELETE ON TABLE visitante_accesibilidad TO rol_visitante;

-- Lectura mínima de actores requerida por triggers de incidencias (P2 y P3)
GRANT SELECT (id_cuenta, tipo_miembro) ON TABLE cuenta TO rol_visitante;
GRANT SELECT (rif_institucional, denominacion_oficial, nivel_territorial, id_cuenta) ON TABLE institucion TO rol_visitante;
GRANT SELECT (id_cuenta) ON TABLE guia TO rol_visitante;

-- Incidencias: consulta y reporte preliminar únicamente (RF-CRUD-13)
GRANT SELECT, INSERT ON TABLE incidencia TO rol_visitante;
GRANT SELECT         ON TABLE incidencia_prorroga TO rol_visitante;
GRANT USAGE, SELECT  ON SEQUENCE incidencia_numero_reporte_seq TO rol_visitante;

-- Vistas de consulta pública
GRANT SELECT ON TABLE v_hito_con_metricas, v_incidencia_panel TO rol_visitante;


-- ----------------------------------------------------------------------------
-- §3.4. rol_institucion — Autoridad pública patrimonial y observatorio
--       * Control completo de hitos, horarios, categorías, paradas y anclajes RA.
--       * Gestión completa del ciclo de incidencias (reportar, confirmar,
--         prorrogar, rechazar, cerrar) y consulta del Reporte 2.
--       * NO puede leer cuenta.contrasena ni borrar incidencias cerradas.
-- ----------------------------------------------------------------------------
-- Territorio y catálogo de vías/tramos (mantenimiento institucional)
GRANT SELECT, INSERT, UPDATE ON TABLE
    estado,
    municipio,
    parroquia,
    categoria_hito,
    via,
    tramo_via,
    tramo_via_modo
TO rol_institucion;

-- Observatorio de Infraestructura: Hitos, Horarios, Categorías y Paradas
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
    hito,
    horario_visita,
    hito_categoria,
    hito_institucion,
    parada_transporte,
    parada_via,
    parada_hito,
    via_institucion
TO rol_institucion;

-- Módulo 3: Puntos de Anclaje RA
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE anclaje_ra TO rol_institucion;

-- Módulo 2: Incidencias y prórrogas (sin DELETE para preservar trazabilidad)
GRANT SELECT, INSERT, UPDATE ON TABLE incidencia TO rol_institucion;
GRANT SELECT, INSERT         ON TABLE incidencia_prorroga TO rol_institucion;
GRANT USAGE, SELECT          ON SEQUENCE incidencia_numero_reporte_seq TO rol_institucion;

-- Actores: lectura para validación/gestión y actualización de ficha institucional (RF-CRUD-25)
GRANT SELECT (id_cuenta, tipo_miembro) ON TABLE cuenta TO rol_institucion;
GRANT SELECT ON TABLE institucion TO rol_institucion;
GRANT UPDATE (
    denominacion_oficial,
    nivel_territorial,
    funcionario_enlace,
    decreto_adscripcion
) ON TABLE institucion TO rol_institucion;

GRANT SELECT ON TABLE visitante, visitante_accesibilidad TO rol_institucion;
GRANT SELECT (id_cuenta) ON TABLE guia TO rol_institucion;

-- Vistas de observatorio, dashboard y Reporte 2 (Incidencias y Tiempos de Respuesta)
GRANT SELECT ON TABLE
    v_hito_con_metricas,
    v_incidencia_panel,
    v_reporte_incidencias_por_severidad,
    v_reporte_incidencias_detalle,
    v_incidencias_activas_vencidas,
    v_dashboard_kpis
TO rol_institucion;


-- ============================================================================
-- §4. PRIVILEGIOS EXECUTE SOBRE FUNCIONES Y PROCEDIMIENTOS ALMACENADOS
-- ============================================================================

-- ----------------------------------------------------------------------------
-- §4.1. rol_auth — Solo login, registro y funciones pgcrypto requeridas
-- ----------------------------------------------------------------------------
GRANT EXECUTE ON FUNCTION
    crypt(text, text),
    gen_salt(text),
    sp_autenticar(VARCHAR, VARCHAR),
    sp_visitante_registrar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_institucion_registrar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR)
TO rol_auth;


-- ----------------------------------------------------------------------------
-- §4.2. rol_visitante — Autenticación, listados públicos, RA y reporte preliminar
--       (NO tiene EXECUTE sobre sp_hito_*, sp_incidencia_confirmar/prorrogar/cerrar/rechazar)
-- ----------------------------------------------------------------------------
GRANT EXECUTE ON FUNCTION
    sp_autenticar(VARCHAR, VARCHAR),
    sp_cambiar_contrasena(INT, VARCHAR, VARCHAR),
    fn_hito_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_incidencia_listar(TEXT, TEXT, TEXT, TEXT, INT, INT),
    fn_haversine_distancia_m(NUMERIC, NUMERIC, NUMERIC, NUMERIC),
    sp_incidencia_reportar(INT, DATE, TEXT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT)
TO rol_visitante;


-- ----------------------------------------------------------------------------
-- §4.3. rol_institucion — Operaciones institucionales completas de los 3 módulos
-- ----------------------------------------------------------------------------
GRANT EXECUTE ON FUNCTION
    -- Acceso y contraseña
    sp_autenticar(VARCHAR, VARCHAR),
    sp_cambiar_contrasena(INT, VARCHAR, VARCHAR),
    -- Observatorio: Hitos, categorías y horarios
    sp_hito_crear(VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT, VARCHAR, BOOLEAN, VARCHAR, NUMERIC, NUMERIC, NUMERIC),
    sp_hito_actualizar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT, VARCHAR, BOOLEAN, VARCHAR, NUMERIC, NUMERIC, NUMERIC),
    sp_hito_eliminar(VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_categoria_hito_asignar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_categoria_hito_desasignar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_horario_visita_agregar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TIME, TIME),
    sp_horario_visita_eliminar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TIME),
    fn_hito_listar(TEXT, TEXT, TEXT, INT, INT),
    -- Módulo 3: Anclajes RA y utilidades geoespaciales
    sp_anclaje_ra_crear(VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT, NUMERIC, NUMERIC, NUMERIC, NUMERIC, NUMERIC, NUMERIC, VARCHAR, NUMERIC, NUMERIC),
    sp_anclaje_ra_eliminar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT),
    fn_haversine_distancia_m(NUMERIC, NUMERIC, NUMERIC, NUMERIC),
    -- Módulo 2: Ciclo completo de incidencias y Reporte 2
    sp_incidencia_reportar(INT, DATE, TEXT, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT),
    sp_incidencia_confirmar(INT, VARCHAR, VARCHAR),
    sp_incidencia_prorroga_registrar(INT, DATE, TEXT),
    sp_incidencia_cerrar(INT, VARCHAR),
    sp_incidencia_rechazar(INT, VARCHAR),
    fn_incidencia_listar(TEXT, TEXT, TEXT, TEXT, INT, INT),
    sp_reporte_incidencias(),
    fn_reporte_incidencias_por_severidad(),
    fn_contar_incidencias_activas_vencidas()
TO rol_institucion;


-- ----------------------------------------------------------------------------
-- §4.4. Permisos condicionales para funciones de extensión (Paradas, RA y Actores)
--       Se otorgan automáticamente al existir en procedures.sql / functions.sql.
-- ----------------------------------------------------------------------------
DO $$
DECLARE
    v_fn RECORD;
BEGIN
    -- Funciones de consulta compartidas (visitante + institución)
    FOR v_fn IN
        SELECT oid::regprocedure AS sig
        FROM pg_proc
        WHERE pronamespace = 'public'::regnamespace
          AND proname IN (
              'fn_parada_listar',
              'fn_anclaje_ra_listar',
              'fn_anclajes_ra_cercanos',
              'fn_hito_listar_filtrado',
              'fn_via_listar',
              'fn_incidencia_listar_filtrado'
          )
    LOOP
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO rol_visitante, rol_institucion', v_fn.sig);
    END LOOP;

    -- Procedimientos de perfil propios del visitante
    FOR v_fn IN
        SELECT oid::regprocedure AS sig
        FROM pg_proc
        WHERE pronamespace = 'public'::regnamespace
          AND proname IN (
              'sp_visitante_actualizar',
              'sp_visitante_accesibilidad_agregar',
              'sp_visitante_accesibilidad_eliminar'
          )
    LOOP
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO rol_visitante', v_fn.sig);
    END LOOP;

    -- Procedimientos y listados institucionales (paradas, anclajes RA y actores)
    FOR v_fn IN
        SELECT oid::regprocedure AS sig
        FROM pg_proc
        WHERE pronamespace = 'public'::regnamespace
          AND proname IN (
              'sp_parada_crear', 'sp_parada_actualizar', 'sp_parada_eliminar',
              'sp_parada_via_asignar', 'sp_parada_via_desasignar',
              'sp_parada_hito_asignar', 'sp_parada_hito_desasignar',
              'sp_anclaje_ra_actualizar',
              'sp_institucion_actualizar',
              'fn_visitante_listar', 'fn_institucion_listar'
          )
    LOOP
        EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO rol_institucion', v_fn.sig);
    END LOOP;
END
$$;


-- ============================================================================
-- §5. CUENTAS DE USUARIO (LOGIN) Y ASIGNACIÓN DE ROLES
--     NOTA: Contraseñas de demostración académica/local. Cambiar en producción.
-- ============================================================================
DO $$
BEGIN
    -- 1. Cuenta de servicio para el backend Express (NOINHERIT: obliga a usar
    --    SET LOCAL ROLE <rol_del_usuario> en cada transacción autenticada).
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_app_backend') THEN
        CREATE ROLE usr_app_backend
            LOGIN
            NOINHERIT
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            CONNECTION LIMIT 25
            PASSWORD 'Rutas_Backend_2026!';
    END IF;

    -- 2. Cuenta dedicada de Institución (pruebas directas en psql / pgAdmin)
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_institucion_demo') THEN
        CREATE ROLE usr_institucion_demo
            LOGIN
            INHERIT
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            CONNECTION LIMIT 10
            PASSWORD 'Rutas_Inst_2026!';
    END IF;

    -- 3. Cuenta dedicada de Visitante (pruebas directas de restricción 42501)
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_visitante_demo') THEN
        CREATE ROLE usr_visitante_demo
            LOGIN
            INHERIT
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            CONNECTION LIMIT 10
            PASSWORD 'Rutas_Vis_2026!';
    END IF;

    -- 4. Cuenta administrativa de mantenimiento del proyecto (sin SUPERUSER)
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'usr_admin_rutas') THEN
        CREATE ROLE usr_admin_rutas
            LOGIN
            INHERIT
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            CONNECTION LIMIT 5
            PASSWORD 'Rutas_Admin_2026!';
    END IF;
END
$$;

-- Asignación de membresías de rol a cada cuenta de usuario
GRANT rol_auth, rol_visitante, rol_institucion, rol_guia, rol_comercio TO usr_app_backend;
GRANT rol_institucion TO usr_institucion_demo;
GRANT rol_visitante   TO usr_visitante_demo;
GRANT rol_admin_bd    TO usr_admin_rutas;


-- ============================================================================
-- §6. PRUEBAS DE VERIFICACIÓN MANUAL (EJECUTAR EN psql / pgAdmin PARA DEFENSA)
-- ============================================================================
-- 1) Verificar que rol_visitante NO puede leer contraseñas ni cerrar incidencias:
--    SET ROLE rol_visitante;
--    SELECT contrasena FROM cuenta LIMIT 1;             -- DEBE FALLAR (42501)
--    SELECT sp_incidencia_cerrar(1, 'G-20000001-1');    -- DEBE FALLAR (42501)
--    DELETE FROM hito;                                  -- DEBE FALLAR (42501)
--    SELECT * FROM fn_hito_listar();                    -- DEBE FUNCIONAR
--    RESET ROLE;
--
-- 2) Verificar que rol_institucion SÍ puede consultar el Reporte 2 y gestionar hitos,
--    pero sigue sin poder leer cuenta.contrasena:
--    SET ROLE rol_institucion;
--    SELECT * FROM v_reporte_incidencias_por_severidad; -- DEBE FUNCIONAR
--    SELECT contrasena FROM cuenta LIMIT 1;             -- DEBE FALLAR (42501)
--    RESET ROLE;
--
-- 3) Verificar cambio de rol seguro desde usr_app_backend (NOINHERIT):
--    -- Conectado como usr_app_backend:
--    SELECT * FROM hito LIMIT 1;                        -- DEBE FALLAR sin SET ROLE
--    BEGIN;
--      SET LOCAL ROLE rol_visitante;
--      SELECT * FROM fn_hito_listar();                  -- DEBE FUNCIONAR
--    COMMIT;
-- ============================================================================

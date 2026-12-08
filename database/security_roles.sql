-- =====================================================================
-- RutasVenezuela — security_roles.sql
-- Roles, ownership, privilegios, RLS y vistas seguras.
-- Requiere: ddl.sql + constraints.sql + functions.sql + triggers.sql
--           + procedures.sql + reportes.sql
-- EJECUTAR COMO SUPERUSUARIO (current_user).
-- Después de este script, seed_data.sql debe correr como superusuario
-- o como rutas_owner.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable (revoca grants, políticas y roles)
-- =====================================================================
DO $$
DECLARE
    r TEXT;
    roles TEXT[] := ARRAY[
        'rutas_visitante','rutas_guia','rutas_comercio','rutas_institucion',
        'rutas_app','rutas_admin','rutas_reporte'
    ];
BEGIN
    -- Eliminar políticas RLS primero
    BEGIN DROP POLICY IF EXISTS visitante_self               ON visitante; END;
    BEGIN DROP POLICY IF EXISTS cred_self                    ON credencial_digital; END;
    BEGIN DROP POLICY IF EXISTS cred_prestador_validador     ON credencial_digital; END;
    BEGIN DROP POLICY IF EXISTS billetera_self               ON billetera; END;
    BEGIN DROP POLICY IF EXISTS movimiento_self              ON movimiento; END;
    BEGIN DROP POLICY IF EXISTS recorrido_self               ON recorrido; END;
    BEGIN DROP POLICY IF EXISTS visita_hito_self             ON visita_hito; END;

    -- Deshabilitar RLS
    BEGIN ALTER TABLE visitante           DISABLE ROW LEVEL SECURITY; END;
    BEGIN ALTER TABLE credencial_digital  DISABLE ROW LEVEL SECURITY; END;
    BEGIN ALTER TABLE billetera           DISABLE ROW LEVEL SECURITY; END;
    BEGIN ALTER TABLE movimiento          DISABLE ROW LEVEL SECURITY; END;
    BEGIN ALTER TABLE recorrido           DISABLE ROW LEVEL SECURITY; END;
    BEGIN ALTER TABLE visita_hito         DISABLE ROW LEVEL SECURITY; END;

    -- Eliminar vistas seguras
    DROP VIEW IF EXISTS v_cuenta_resumen       CASCADE;
    DROP VIEW IF EXISTS v_visitante_publico    CASCADE;
    DROP VIEW IF EXISTS v_guia_publico         CASCADE;
    DROP VIEW IF EXISTS v_comercio_publico     CASCADE;
    DROP VIEW IF EXISTS v_institucion_publica  CASCADE;

    -- Eliminar roles
    FOREACH r IN ARRAY roles LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            BEGIN
                EXECUTE format('REASSIGN OWNED BY %I TO current_user', r);
            EXCEPTION WHEN OTHERS THEN NULL;
            END;
            BEGIN
                EXECUTE format('DROP OWNED BY %I CASCADE', r);
            EXCEPTION WHEN OTHERS THEN NULL;
            END;
            BEGIN
                EXECUTE format('DROP ROLE %I', r);
            EXCEPTION WHEN OTHERS THEN
                RAISE NOTICE 'Rol % no pudo eliminarse, se ignora', r;
            END;
        END IF;
    END LOOP;
END $$;


-- =====================================================================
-- §1. CREAR ROLES
-- =====================================================================
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'rutas_owner') THEN
        CREATE ROLE rutas_owner NOLOGIN;
    END IF;
END $$;

-- Roles funcionales (se usan con SET ROLE desde la app, no login directo)
CREATE ROLE rutas_visitante    NOLOGIN;
CREATE ROLE rutas_guia         NOLOGIN;
CREATE ROLE rutas_comercio     NOLOGIN;
CREATE ROLE rutas_institucion  NOLOGIN;

-- Rol de servicio backend
CREATE ROLE rutas_app          LOGIN PASSWORD 'rutas_app_dev_pwd';

-- Rol administrador de BD (BYPASSRLS)
CREATE ROLE rutas_admin        LOGIN PASSWORD 'rutas_admin_dev_pwd' BYPASSRLS;

-- Rol de reportes (BI)
CREATE ROLE rutas_reporte      LOGIN PASSWORD 'rutas_reporte_dev_pwd';

-- El backend puede SET ROLE a los roles funcionales (para RLS)
GRANT rutas_visitante, rutas_guia, rutas_comercio, rutas_institucion
    TO rutas_app;
GRANT rutas_visitante, rutas_guia, rutas_comercio, rutas_institucion
    TO rutas_admin;

-- Admin también puede actuar como BI
GRANT rutas_reporte TO rutas_admin;


-- =====================================================================
-- §2. TRANSFERIR OWNERSHIP A rutas_owner
-- =====================================================================
DO $$
DECLARE
    obj RECORD;
BEGIN
    FOR obj IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' LOOP
        EXECUTE format('ALTER TABLE public.%I OWNER TO rutas_owner', obj.tablename);
    END LOOP;

    FOR obj IN SELECT sequence_name FROM information_schema.sequences
               WHERE sequence_schema = 'public' LOOP
        EXECUTE format('ALTER SEQUENCE public.%I OWNER TO rutas_owner', obj.sequence_name);
    END LOOP;

    FOR obj IN SELECT viewname FROM pg_views WHERE schemaname = 'public' LOOP
        EXECUTE format('ALTER VIEW public.%I OWNER TO rutas_owner', obj.viewname);
    END LOOP;

    FOR obj IN
        SELECT p.proname, pg_get_function_identity_arguments(p.oid) AS args
        FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public'
    LOOP
        EXECUTE format('ALTER FUNCTION public.%I(%s) OWNER TO rutas_owner',
                       obj.proname, obj.args);
    END LOOP;
END $$;


-- =====================================================================
-- §3. HARDENING (revocar todo de PUBLIC)
-- =====================================================================
REVOKE ALL ON SCHEMA public         FROM PUBLIC;
REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;

GRANT USAGE ON SCHEMA public TO
    rutas_app, rutas_admin, rutas_reporte,
    rutas_visitante, rutas_guia, rutas_comercio, rutas_institucion;


-- =====================================================================
-- §4. DEFAULT PRIVILEGES (para futuros objetos)
-- =====================================================================
ALTER DEFAULT PRIVILEGES FOR ROLE rutas_owner IN SCHEMA public
    GRANT EXECUTE ON FUNCTIONS TO rutas_app;

ALTER DEFAULT PRIVILEGES FOR ROLE rutas_owner IN SCHEMA public
    GRANT SELECT ON TABLES TO rutas_admin;

ALTER DEFAULT PRIVILEGES FOR ROLE rutas_owner IN SCHEMA public
    GRANT USAGE, SELECT ON SEQUENCES TO rutas_admin;


-- =====================================================================
-- §5. VISTAS SEGURAS (para no exponer tablas sensibles)
-- =====================================================================

-- Cuenta sin contraseña
CREATE OR REPLACE VIEW v_cuenta_resumen AS
SELECT id_cuenta, tipo_miembro FROM cuenta;

-- Visitante sin PII sensible
CREATE OR REPLACE VIEW v_visitante_publico AS
SELECT tipo_documento, numero_documento, nombres, apellidos,
       idioma_nativo, puntos_experiencia, id_cuenta
FROM visitante;

-- Guía público (sin datos internos de la cuenta)
CREATE OR REPLACE VIEW v_guia_publico AS
SELECT nro_rtn, codigo_licencia, acreditacion_oficial, anios_trayectoria,
       tarifa_horaria, zona_geografica_asignada, id_prestador
FROM guia;

-- Comercio público (sin cuenta bancaria ni permiso sanitario)
CREATE OR REPLACE VIEW v_comercio_publico AS
SELECT rif, razon_social, categoria_comercial, aforo,
       latitud, longitud, elevacion,
       nombre_parroquia, nombre_municipio, nombre_estado, id_prestador
FROM comercio;

-- Institución pública
CREATE OR REPLACE VIEW v_institucion_publica AS
SELECT rif_institucional, denominacion_oficial, nivel_territorial,
       funcionario_enlace
FROM institucion;

-- Cambiar ownership de las vistas recién creadas
ALTER VIEW v_cuenta_resumen      OWNER TO rutas_owner;
ALTER VIEW v_visitante_publico   OWNER TO rutas_owner;
ALTER VIEW v_guia_publico        OWNER TO rutas_owner;
ALTER VIEW v_comercio_publico    OWNER TO rutas_owner;
ALTER VIEW v_institucion_publica OWNER TO rutas_owner;


-- =====================================================================
-- §6. PRIVILEGIOS POR ROL
-- =====================================================================

-- ---------------------------------------------------------------------
-- §6.1. rutas_app — Backend/API
--       Sin acceso directo a tablas de negocio; solo SPs, vistas seguras
--       y catálogos públicos.
-- ---------------------------------------------------------------------
GRANT SELECT ON
    estado, municipio, parroquia,
    categoria_hito, evento, nivel, insignia
    TO rutas_app;

GRANT SELECT ON
    v_cuenta_resumen,
    v_visitante_publico, v_guia_publico,
    v_comercio_publico, v_institucion_publica,
    v_hito_con_metricas, v_ruta_con_metricas,
    v_experiencias_vigentes,
    v_eta_ruta_hito,
    v_dashboard_kpis,
    v_reporte_afluencia_parroquia,
    v_reporte_incidencias_por_severidad,
    v_reporte_incidencias_detalle,
    v_reporte_calidad_rutas,
    v_reporte_calidad_hitos,
    v_incidencias_activas_vencidas,
    v_credenciales_detalle
    TO rutas_app;

GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rutas_app;


-- ---------------------------------------------------------------------
-- §6.2. rutas_reporte — Solo lectura de reportes (BI / dashboards)
-- ---------------------------------------------------------------------
GRANT SELECT ON
    v_dashboard_kpis,
    v_reporte_afluencia_parroquia,
    v_reporte_incidencias_por_severidad,
    v_reporte_incidencias_detalle,
    v_incidencias_activas_vencidas,
    v_reporte_calidad_rutas,
    v_reporte_calidad_hitos,
    v_hito_con_metricas,
    v_ruta_con_metricas,
    v_experiencias_vigentes,
    v_eta_ruta_hito
    TO rutas_reporte;

GRANT EXECUTE ON FUNCTION
    fn_reporte_afluencia_parroquia(DATE, DATE),
    fn_reporte_incidencias_por_severidad(),
    fn_reporte_calidad_ruta(VARCHAR, VARCHAR, VARCHAR),
    fn_reporte_calidad_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_reporte_afluencia(DATE, DATE),
    sp_reporte_incidencias(),
    sp_reporte_calidad(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR)
    TO rutas_reporte;


-- ---------------------------------------------------------------------
-- §6.3. rutas_admin — Operador de BD (BYPASSRLS)
-- ---------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO rutas_admin;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO rutas_admin;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rutas_admin;


-- ---------------------------------------------------------------------
-- §6.4. rutas_visitante — Rol funcional (SET ROLE desde la app)
-- ---------------------------------------------------------------------
GRANT SELECT ON
    estado, municipio, parroquia,
    hito, horario_visita, categoria_hito, hito_categoria,
    evento, hito_evento, anclaje_ra,
    via, tramo_via, tramo_via_modo,
    parada_transporte, parada_via, parada_hito,
    ruta, ruta_fija, ruta_dinamica, paso_ruta, paso_ruta_tramo, guia_ruta,
    experiencia_promocional, experiencia_hito, experiencia_servicio,
    evaluacion, nivel, insignia
    TO rutas_visitante;

-- Datos propios (con RLS — ver §7)
GRANT SELECT ON
    recorrido, visita_hito,
    credencial_digital,
    billetera, movimiento,
    visitante_nivel, visitante_insignia
    TO rutas_visitante;

GRANT SELECT ON
    v_guia_publico, v_comercio_publico, v_institucion_publica,
    v_hito_con_metricas, v_ruta_con_metricas,
    v_experiencias_vigentes, v_eta_ruta_hito
    TO rutas_visitante;

-- Procedimientos y funciones del dominio del visitante
GRANT EXECUTE ON FUNCTION
    sp_autenticar(VARCHAR, VARCHAR),
    sp_cambiar_contrasena(INT, VARCHAR, VARCHAR),
    sp_visitante_registrar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR,
                           VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_visitante_actualizar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_recorrido_iniciar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_recorrido_finalizar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TIMESTAMP),
    sp_visita_hito_registrar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, BOOLEAN),
    sp_incidencia_reportar(INT, DATE, TEXT, VARCHAR, VARCHAR,
                           VARCHAR, VARCHAR, VARCHAR, VARCHAR,
                           VARCHAR, VARCHAR, VARCHAR, INT),
    sp_evaluacion_registrar(VARCHAR, VARCHAR, SMALLINT, SMALLINT, TEXT,
                            VARCHAR, VARCHAR, VARCHAR,
                            VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_credencial_adquirir(VARCHAR, VARCHAR, TIMESTAMP, NUMERIC, INT,
                           VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT),
    sp_credencial_cancelar(VARCHAR),
    sp_billetera_movimiento_registrar(VARCHAR, VARCHAR, NUMERIC, VARCHAR),
    sp_visitante_acreditar_nivel(VARCHAR, VARCHAR),
    fn_hito_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_ruta_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_via_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_parada_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_experiencia_listar(BOOLEAN, INT, INT),
    fn_evaluacion_listar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT, INT),
    fn_credencial_listar(VARCHAR, VARCHAR, TEXT, INT, INT),
    fn_incidencia_historial(INT),
    fn_verificar_credencial(VARCHAR, TIMESTAMP),
    fn_haversine_distancia_m(NUMERIC, NUMERIC, NUMERIC, NUMERIC),
    fn_eta_ruta_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    fn_promedio_calificacion_ruta(VARCHAR, VARCHAR, VARCHAR),
    fn_promedio_calificacion_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    fn_indice_seguridad_promedio_ruta(VARCHAR, VARCHAR, VARCHAR),
    fn_indice_seguridad_promedio_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    fn_gamificacion_actualizar_puntos_y_insignias(INTEGER, INTEGER),
    sp_reporte_afluencia(DATE, DATE),
    sp_reporte_incidencias(),
    sp_reporte_calidad(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR)
    TO rutas_visitante;


-- ---------------------------------------------------------------------
-- §6.5. rutas_guia — Rol funcional
-- ---------------------------------------------------------------------
GRANT SELECT ON
    estado, municipio, parroquia,
    hito, horario_visita, categoria_hito, hito_categoria,
    evento, hito_evento, anclaje_ra,
    via, tramo_via, tramo_via_modo,
    parada_transporte, parada_via, parada_hito,
    ruta, ruta_fija, ruta_dinamica, paso_ruta, paso_ruta_tramo,
    experiencia_promocional, experiencia_hito, experiencia_servicio,
    evaluacion, nivel, insignia
    TO rutas_guia;

GRANT SELECT ON
    guia_especialidad, guia_idioma,
    guia_ruta, credencial_digital
    TO rutas_guia;

GRANT SELECT ON
    v_visitante_publico, v_comercio_publico, v_institucion_publica,
    v_hito_con_metricas, v_ruta_con_metricas,
    v_experiencias_vigentes, v_eta_ruta_hito
    TO rutas_guia;

GRANT EXECUTE ON FUNCTION
    sp_autenticar(VARCHAR, VARCHAR),
    sp_cambiar_contrasena(INT, VARCHAR, VARCHAR),
    sp_guia_registrar(VARCHAR, VARCHAR, VARCHAR, INT, NUMERIC, VARCHAR, VARCHAR),
    sp_guia_actualizar(VARCHAR, VARCHAR, VARCHAR, INT, NUMERIC, VARCHAR),
    sp_guia_ruta_adscribir(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_guia_ruta_desadscribir(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_credencial_canjear(VARCHAR, INT),
    sp_incidencia_reportar(INT, DATE, TEXT, VARCHAR, VARCHAR,
                           VARCHAR, VARCHAR, VARCHAR, VARCHAR,
                           VARCHAR, VARCHAR, VARCHAR, INT),
    sp_evaluacion_registrar(VARCHAR, VARCHAR, SMALLINT, SMALLINT, TEXT,
                            VARCHAR, VARCHAR, VARCHAR,
                            VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    fn_hito_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_ruta_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_credencial_listar(VARCHAR, VARCHAR, TEXT, INT, INT),
    fn_incidencia_historial(INT),
    fn_verificar_credencial(VARCHAR, TIMESTAMP),
    fn_haversine_distancia_m(NUMERIC, NUMERIC, NUMERIC, NUMERIC),
    fn_gamificacion_actualizar_puntos_y_insignias(INTEGER, INTEGER)
    TO rutas_guia;


-- ---------------------------------------------------------------------
-- §6.6. rutas_comercio — Rol funcional
-- ---------------------------------------------------------------------
GRANT SELECT ON
    estado, municipio, parroquia,
    hito, categoria_hito, hito_categoria,
    ruta, ruta_fija, ruta_dinamica,
    experiencia_promocional, experiencia_hito, experiencia_servicio,
    evaluacion, nivel, insignia
    TO rutas_comercio;

GRANT SELECT ON
    comercio_horario,
    credencial_digital
    TO rutas_comercio;

GRANT SELECT ON
    v_visitante_publico, v_guia_publico, v_experiencias_vigentes
    TO rutas_comercio;

GRANT EXECUTE ON FUNCTION
    sp_autenticar(VARCHAR, VARCHAR),
    sp_cambiar_contrasena(INT, VARCHAR, VARCHAR),
    sp_comercio_registrar(VARCHAR, VARCHAR, VARCHAR, INT, VARCHAR, VARCHAR,
                          NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_comercio_actualizar(VARCHAR, VARCHAR, VARCHAR, INT, VARCHAR, VARCHAR,
                           NUMERIC, NUMERIC, NUMERIC, VARCHAR, VARCHAR, VARCHAR),
    sp_experiencia_crear(VARCHAR, DATE, TEXT, NUMERIC, INT, NUMERIC, DATE,
                         VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_experiencia_actualizar(VARCHAR, DATE, TEXT, NUMERIC, INT, NUMERIC, DATE),
    sp_experiencia_eliminar(VARCHAR, DATE),
    sp_experiencia_hito_agregar(VARCHAR, DATE, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_experiencia_servicio_agregar(VARCHAR, DATE, VARCHAR),
    sp_credencial_canjear(VARCHAR, INT),
    fn_experiencia_listar(BOOLEAN, INT, INT),
    fn_credencial_listar(VARCHAR, VARCHAR, TEXT, INT, INT),
    fn_verificar_credencial(VARCHAR, TIMESTAMP)
    TO rutas_comercio;


-- ---------------------------------------------------------------------
-- §6.7. rutas_institucion — Rol funcional
-- ---------------------------------------------------------------------
GRANT SELECT ON
    estado, municipio, parroquia,
    hito, horario_visita, categoria_hito, hito_categoria,
    evento, hito_evento, anclaje_ra,
    via, tramo_via, tramo_via_modo,
    parada_transporte, parada_via, parada_hito,
    ruta, ruta_fija, ruta_dinamica, paso_ruta, paso_ruta_tramo, guia_ruta,
    experiencia_promocional, experiencia_hito, experiencia_servicio,
    evaluacion, incidencia, incidencia_prorroga,
    nivel, insignia
    TO rutas_institucion;

GRANT SELECT ON
    v_visitante_publico, v_guia_publico,
    v_comercio_publico, v_institucion_publica,
    v_hito_con_metricas, v_ruta_con_metricas,
    v_reporte_incidencias_por_severidad, v_reporte_incidencias_detalle,
    v_incidencias_activas_vencidas,
    v_reporte_calidad_rutas, v_reporte_calidad_hitos
    TO rutas_institucion;

GRANT EXECUTE ON FUNCTION
    sp_autenticar(VARCHAR, VARCHAR),
    sp_cambiar_contrasena(INT, VARCHAR, VARCHAR),
    sp_institucion_registrar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_institucion_actualizar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_hito_crear(VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT, VARCHAR, BOOLEAN,
                  VARCHAR, NUMERIC, NUMERIC, NUMERIC),
    sp_hito_actualizar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, TEXT, VARCHAR, BOOLEAN,
                       VARCHAR, NUMERIC, NUMERIC, NUMERIC),
    sp_hito_eliminar(VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_categoria_hito_crear(VARCHAR, TEXT),
    sp_categoria_hito_actualizar(VARCHAR, TEXT),
    sp_categoria_hito_eliminar(VARCHAR),
    sp_hito_categoria_asignar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_hito_categoria_desasignar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_horario_visita_agregar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TIME, TIME),
    sp_horario_visita_eliminar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, TIME),
    sp_anclaje_ra_crear(VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT, NUMERIC, NUMERIC,
                        NUMERIC, NUMERIC, NUMERIC, NUMERIC, VARCHAR, NUMERIC, NUMERIC),
    sp_anclaje_ra_eliminar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, INT),
    sp_via_crear(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_via_actualizar_estado(VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_via_eliminar(VARCHAR, VARCHAR, VARCHAR),
    sp_tramo_via_crear(VARCHAR, VARCHAR, VARCHAR, INT, NUMERIC, VARCHAR, BOOLEAN,
                       NUMERIC, NUMERIC, NUMERIC, NUMERIC, NUMERIC, NUMERIC,
                       VARCHAR, VARCHAR, VARCHAR),
    sp_tramo_via_eliminar(VARCHAR, VARCHAR, VARCHAR, INT),
    sp_tramo_via_modo_agregar(VARCHAR, VARCHAR, VARCHAR, INT, VARCHAR),
    sp_tramo_via_modo_eliminar(VARCHAR, VARCHAR, VARCHAR, INT, VARCHAR),
    sp_parada_crear(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INT, INT,
                    NUMERIC, NUMERIC, NUMERIC, TIME, TIME,
                    BOOLEAN, BOOLEAN, BOOLEAN, BOOLEAN, BOOLEAN, BOOLEAN),
    sp_parada_actualizar(VARCHAR, VARCHAR, VARCHAR, NUMERIC, VARCHAR, VARCHAR, INT, INT,
                         NUMERIC, NUMERIC, NUMERIC, TIME, TIME,
                         BOOLEAN, BOOLEAN, BOOLEAN, BOOLEAN, BOOLEAN, BOOLEAN),
    sp_parada_eliminar(VARCHAR),
    sp_parada_via_agregar(VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_parada_hito_agregar(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    sp_ruta_fija_crear(VARCHAR, VARCHAR, VARCHAR, TEXT, TIME, VARCHAR, VARCHAR),
    sp_ruta_fija_actualizar(VARCHAR, VARCHAR, VARCHAR, TEXT, TIME, VARCHAR),
    sp_ruta_fija_eliminar(VARCHAR, VARCHAR, VARCHAR),
    sp_incidencia_confirmar(INT, VARCHAR, VARCHAR),
    sp_incidencia_prorroga_registrar(INT, DATE, TEXT),
    sp_incidencia_cerrar(INT, VARCHAR),
    sp_incidencia_rechazar(INT, VARCHAR),
    fn_hito_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_incidencia_listar(TEXT, TEXT, TEXT, TEXT, TEXT, INT, INT),
    fn_incidencia_historial(INT),
    fn_ruta_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_via_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_parada_listar(TEXT, TEXT, TEXT, INT, INT),
    fn_haversine_distancia_m(NUMERIC, NUMERIC, NUMERIC, NUMERIC),
    fn_eta_ruta_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    fn_contar_incidencias_activas_vencidas(),
    fn_gamificacion_actualizar_puntos_y_insignias(INTEGER, INTEGER),
    sp_reporte_afluencia(DATE, DATE),
    sp_reporte_incidencias(),
    sp_reporte_calidad(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR)
    TO rutas_institucion;


-- =====================================================================
-- §7. ROW LEVEL SECURITY (defense-in-depth)
--     Se aplica solo a roles funcionales (no al dueño ni a admin).
--     El dueño (rutas_owner) bypassa RLS automáticamente.
--     rutas_admin tiene BYPASSRLS.
-- =====================================================================

-- ---------------------------------------------------------------------
-- §7.1. visitante — cada visitante solo ve su propia ficha
-- ---------------------------------------------------------------------
ALTER TABLE visitante ENABLE ROW LEVEL SECURITY;

CREATE POLICY visitante_self ON visitante
    FOR SELECT TO rutas_visitante
    USING (
        tipo_documento   = current_setting('app.current_tipo_doc', TRUE)
        AND numero_documento = current_setting('app.current_num_doc', TRUE)
    );

-- ---------------------------------------------------------------------
-- §7.2. credencial_digital — cada visitante ve solo sus credenciales;
--      guías y comercios ven solo las que validan
-- ---------------------------------------------------------------------
ALTER TABLE credencial_digital ENABLE ROW LEVEL SECURITY;

CREATE POLICY cred_self ON credencial_digital
    FOR SELECT TO rutas_visitante
    USING (
        tipo_documento   = current_setting('app.current_tipo_doc', TRUE)
        AND numero_documento = current_setting('app.current_num_doc', TRUE)
    );

CREATE POLICY cred_prestador_validador ON credencial_digital
    FOR SELECT TO rutas_comercio, rutas_guia
    USING (
        id_prestador::TEXT = current_setting('app.current_prestador_id', TRUE)
    );

-- ---------------------------------------------------------------------
-- §7.3. billetera / movimiento — solo la propia
-- ---------------------------------------------------------------------
ALTER TABLE billetera ENABLE ROW LEVEL SECURITY;

CREATE POLICY billetera_self ON billetera
    FOR SELECT TO rutas_visitante
    USING (
        tipo_documento   = current_setting('app.current_tipo_doc', TRUE)
        AND numero_documento = current_setting('app.current_num_doc', TRUE)
    );

ALTER TABLE movimiento ENABLE ROW LEVEL SECURITY;

CREATE POLICY movimiento_self ON movimiento
    FOR SELECT TO rutas_visitante
    USING (
        tipo_documento   = current_setting('app.current_tipo_doc', TRUE)
        AND numero_documento = current_setting('app.current_num_doc', TRUE)
    );

-- ---------------------------------------------------------------------
-- §7.4. recorrido / visita_hito — solo las propias
-- ---------------------------------------------------------------------
ALTER TABLE recorrido ENABLE ROW LEVEL SECURITY;

CREATE POLICY recorrido_self ON recorrido
    FOR SELECT TO rutas_visitante
    USING (
        tipo_documento   = current_setting('app.current_tipo_doc', TRUE)
        AND numero_documento = current_setting('app.current_num_doc', TRUE)
    );

ALTER TABLE visita_hito ENABLE ROW LEVEL SECURITY;

CREATE POLICY visita_hito_self ON visita_hito
    FOR SELECT TO rutas_visitante
    USING (
        tipo_documento   = current_setting('app.current_tipo_doc', TRUE)
        AND numero_documento = current_setting('app.current_num_doc', TRUE)
    );


-- =====================================================================
-- §8. VERIFICACIÓN
-- =====================================================================

-- 8.1. Roles creados
SELECT rolname, rolcanlogin, rolbypassrls, rolsuper
FROM pg_roles
WHERE rolname LIKE 'rutas_%'
ORDER BY rolname;

-- 8.2. Ownership de tablas (debe ser rutas_owner en todas)
SELECT tablename, tableowner
FROM pg_tables
WHERE schemaname = 'public'
ORDER BY tablename;

-- 8.3. Privilegios otorgados por tabla
SELECT grantee, table_name,
       string_agg(privilege_type, ', ' ORDER BY privilege_type) AS privilegios
FROM information_schema.table_privileges
WHERE table_schema = 'public'
  AND grantee LIKE 'rutas_%'
GROUP BY grantee, table_name
ORDER BY grantee, table_name;

-- 8.4. Funciones SECURITY DEFINER y search_path
SELECT proname, prosecdef, array_to_string(proconfig, ', ') AS config
FROM pg_proc
WHERE pronamespace = 'public'::regnamespace
  AND (proname LIKE 'sp\_%' ESCAPE '\' OR proname LIKE 'fn\_%' ESCAPE '\')
ORDER BY proname;

-- 8.5. Políticas RLS activas
SELECT tablename, policyname, cmd, roles, qual
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;

-- =====================================================================
-- IMPORTANTE: seed_data.sql debe ejecutarse como superusuario o como
-- rutas_owner (el dueño de las tablas) porque el ownership cambió.
-- =====================================================================
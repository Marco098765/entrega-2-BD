-- =====================================================================
-- RutasVenezuela — 03_security.sql
-- Roles y privilegios de seguridad para el módulo Hitos.
-- Ejecutar COMO SUPERUSUARIO (current_user).
-- Requiere: ddl.sql, constraints.sql, 02_integrity.sql
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DO $$
DECLARE
    r TEXT;
    roles TEXT[] := ARRAY['rutas_app', 'rutas_consulta'];
BEGIN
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

-- Rol de servicio backend (CRUD completo)
CREATE ROLE rutas_app LOGIN PASSWORD 'rutas_app_dev_pwd';

-- Rol de solo lectura (consultas)
CREATE ROLE rutas_consulta LOGIN PASSWORD 'rutas_consulta_dev_pwd';

-- =====================================================================
-- §2. PRIVILEGIOS DE ESQUEMA
-- =====================================================================
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO rutas_app, rutas_consulta;

-- =====================================================================
-- §3. PRIVILEGIOS DE TABLAS - HITOS Y RELACIONADAS
-- =====================================================================

-- rutas_app: CRUD completo en tablas de hitos
GRANT SELECT, INSERT, UPDATE, DELETE ON
    hito,
    horario_visita,
    categoria_hito,
    hito_categoria,
    anclaje_ra,
    estado,
    municipio,
    parroquia,
    evento,
    hito_evento
    TO rutas_app;

-- rutas_consulta: Solo SELECT en tablas de hitos
GRANT SELECT ON
    hito,
    horario_visita,
    categoria_hito,
    hito_categoria,
    anclaje_ra,
    estado,
    municipio,
    parroquia,
    evento,
    hito_evento
    TO rutas_consulta;

-- =====================================================================
-- §4. PRIVILEGIOS DE FUNCIONES
-- =====================================================================

-- rutas_app: Ejecutar todas las funciones
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rutas_app;

-- rutas_consulta: Solo ejecutar funciones de consulta (no de modificación)
GRANT EXECUTE ON FUNCTION
    calcular_distancia_haversine(NUMERIC, NUMERIC, NUMERIC, NUMERIC),
    fn_haversine_distancia_m(NUMERIC, NUMERIC, NUMERIC, NUMERIC),
    fn_reporte_afluencia_parroquia(DATE, DATE),
    fn_reporte_incidencias_por_severidad(),
    fn_reporte_calidad_ruta(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR),
    fn_reporte_calidad_hito(VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR)
    TO rutas_consulta;

-- rutas_consulta: SELECT en vistas de reportes
GRANT SELECT ON
    v_reporte_afluencia_parroquia,
    v_reporte_incidencias_por_severidad,
    v_reporte_incidencias_detalle,
    v_reporte_calidad_rutas,
    v_reporte_calidad_hitos
    TO rutas_consulta;

-- =====================================================================
-- §5. PRIVILEGIOS POR DEFECTO (para objetos futuros)
-- =====================================================================
ALTER DEFAULT PRIVILEGES FOR ROLE current_user IN SCHEMA public
    GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO rutas_app;

ALTER DEFAULT PRIVILEGES FOR ROLE current_user IN SCHEMA public
    GRANT SELECT ON TABLES TO rutas_consulta;

ALTER DEFAULT PRIVILEGES FOR ROLE current_user IN SCHEMA public
    GRANT EXECUTE ON FUNCTIONS TO rutas_app;

ALTER DEFAULT PRIVILEGES FOR ROLE current_user IN SCHEMA public
    GRANT EXECUTE ON FUNCTIONS TO rutas_consulta;

-- =====================================================================
-- §6. VERIFICACIÓN
-- =====================================================================
SELECT 'Roles creados:' AS status;
SELECT rolname, rolcanlogin FROM pg_roles WHERE rolname IN ('rutas_app', 'rutas_consulta');

SELECT 'Privilegios en hito:' AS status;
SELECT grantee, privilege_type 
FROM information_schema.table_privileges 
WHERE table_name = 'hito' AND grantee IN ('rutas_app', 'rutas_consulta')
ORDER BY grantee, privilege_type;

SELECT 'Privilegios en funciones:' AS status;
SELECT grantee, routine_name 
FROM information_schema.routine_privileges 
WHERE routine_name LIKE '%haversine%' AND grantee IN ('rutas_app', 'rutas_consulta')
ORDER BY grantee, routine_name;

-- =====================================================================
-- RutasVenezuela — 11_security_rutas.sql
-- Roles y privilegios de seguridad para el módulo Rutas Turísticas.
-- Ejecutar COMO SUPERUSUARIO (current_user).
-- Requiere: 09_schema_rutas.sql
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
-- §3. PRIVILEGIOS DE TABLAS - RUTAS
-- =====================================================================

-- rutas_app: CRUD completo en tablas de rutas
GRANT SELECT, INSERT, UPDATE, DELETE ON
    ruta,
    ruta_paso,
    guia_ruta,
    historial_recorrido
    TO rutas_app;

-- rutas_consulta: Solo SELECT en tablas de rutas
GRANT SELECT ON
    ruta,
    ruta_paso,
    guia_ruta,
    historial_recorrido
    TO rutas_consulta;

-- =====================================================================
-- §4. PRIVILEGIOS DE FUNCIONES
-- =====================================================================

-- rutas_app: Ejecutar todas las funciones
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO rutas_app;

-- rutas_consulta: Solo ejecutar funciones de consulta
GRANT EXECUTE ON FUNCTION
    fn_haversine_distancia_m(NUMERIC, NUMERIC, NUMERIC, NUMERIC)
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

SELECT 'Privilegios en ruta:' AS status;
SELECT grantee, privilege_type 
FROM information_schema.table_privileges 
WHERE table_name = 'ruta' AND grantee IN ('rutas_app', 'rutas_consulta')
ORDER BY grantee, privilege_type;

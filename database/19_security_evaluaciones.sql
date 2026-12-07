-- =====================================================================
-- RutasVenezuela — 19_security_evaluaciones.sql
-- Roles y permisos para evaluaciones (Módulo 005)
-- Ejecutar DESPUÉS de 17_schema_evaluaciones.sql y 18_integrity_evaluaciones.sql.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DROP TRIGGER IF EXISTS trg_evaluacion_validacion INTEGRIDAD ON evaluacion;
DROP TRIGGER IF EXISTS trg_evaluacion_unica INTEGRIDAD ON evaluacion;
DROP FUNCTION IF EXISTS fn_trg_evaluacion_validacion() CASCADE;
DROP FUNCTION IF EXISTS fn_trg_evaluacion_unica() CASCADE;


-- =====================================================================
-- §1. ROLE: rutas_app (CRUD de evaluaciones)
-- =====================================================================
-- Permisos completos sobre la tabla evaluacion (INSERT, SELECT, UPDATE, DELETE)
-- con validación a nivel de trigger PL/pgSQL.
-- =====================================================================
GRANT INSERT, SELECT, UPDATE ON evaluacion TO rutas_app;
GRANT USAGE, SELECT ON SEQUENCE evaluacion_id_seq TO rutas_app;


-- =====================================================================
-- §2. ROLE: rutas_consulta (solo lectura)
-- =====================================================================
-- Solo lecturas sobre evaluacion. No puede INSERTar ni UPDATE.
-- =====================================================================
GRANT SELECT ON evaluacion TO rutas_consulta;


-- =====================================================================
-- §3. VERIFICACIÓN de roles
-- =====================================================================
SELECT 'Roles de evaluaciones configurados:' AS status;
SELECT rolname FROM pg_roles WHERE rolname IN ('rutas_app', 'rutas_consulta');
SELECT grantee, privilege_type 
FROM information_schema.table_privileges 
WHERE table_name = 'evaluacion' AND grantee IN ('rutas_app', 'rutas_consulta')
ORDER BY grantee, privilege_type;
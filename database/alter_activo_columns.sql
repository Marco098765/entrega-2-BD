-- =====================================================================
-- ALTER TABLE statements to add 'activo' column for logical deletion
-- Run against live database WITHOUT losing data
-- =====================================================================

-- 1. Add 'activo' to ruta table
ALTER TABLE ruta 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 2. Add 'activo' to via table
ALTER TABLE via 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 3. Add 'activo' to parada_transporte table (CRITICAL - fixes 500 error)
ALTER TABLE parada_transporte 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 4. Add 'activo' to evaluacion table
ALTER TABLE evaluacion 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 5. Add 'activo' to incidencia table
ALTER TABLE incidencia 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 6. Add 'activo' to experiencia_promocional table
ALTER TABLE experiencia_promocional 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 7. Add 'activo' to credencial_digital table
ALTER TABLE credencial_digital 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 8. Add 'activo' to visitante table
ALTER TABLE visitante 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 9. Add 'activo' to guia table
ALTER TABLE guia 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 10. Add 'activo' to comercio table
ALTER TABLE comercio 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- 11. Add 'activo' to institucion table
ALTER TABLE institucion 
    ADD COLUMN IF NOT EXISTS activo BOOLEAN NOT NULL DEFAULT TRUE;

-- =====================================================================
-- VERIFICATION: Check that all tables have 'activo' column
-- =====================================================================
SELECT table_name, column_name, data_type, column_default, is_nullable
FROM information_schema.columns
WHERE column_name = 'activo'
  AND table_schema = 'public'
ORDER BY table_name;

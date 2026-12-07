-- =====================================================================
-- RutasVenezuela — 06_integrity_paradas.sql
-- Funciones y triggers de integridad para el módulo Paradas de Transporte.
-- Ejecutar DESPUÉS de 05_schema_paradas.sql.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DROP FUNCTION IF EXISTS fn_trg_parada_via_cerrada() CASCADE;
DROP TRIGGER IF EXISTS trg_parada_via_cerrada ON parada_transporte;


-- =====================================================================
-- §1. FUNCIÓN TRIGGER: Parada vía cerrada
-- =====================================================================
-- Impide que una parada tenga asignada una vía con cierre_total.
-- Si la vía está totalmente cerrada, no se permite establecer el via_id
-- de la parada_transporte a esa vía.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_trg_parada_via_cerrada()
RETURNS TRIGGER AS $$
BEGIN
    -- Verificar si se está asignando/modificando via_id
    IF TG_OP = 'INSERT' OR TG_OP = 'UPDATE' THEN
        IF NEW.via_id IS NOT NULL THEN
            -- Verificar si la vía tiene cierre_total
            IF EXISTS (
                SELECT 1 FROM via v
                WHERE v.id = NEW.via_id
                  AND v.estado_operativo = 'cierre_total'
            ) THEN
                RAISE EXCEPTION
                    'No se puede asignar la parada a una vía con estado_operativo = cierre_total';
            END IF;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql
   SECURITY DEFINER
   SET search_path = public, pg_temp;

CREATE TRIGGER trg_parada_via_cerrada
    BEFORE INSERT OR UPDATE ON parada_transporte
    FOR EACH ROW EXECUTE FUNCTION fn_trg_parada_via_cerrada();
-- =====================================================================
-- RutasVenezuela — 05_schema_paradas.sql
-- DDL: Tablas de Paradas y Vías (Módulo 002)
-- Ejecutar DESPUÉS de ddl.sql y 03_security.sql.
-- NOTA: Este script no incluye DROP al inicio, ya que los tests lo manejan
--       sobre una base limpia o ya existente. Ejecutar como postgres
--       para crear las tablas desde cero.
-- =====================================================================

-- =====================================================================
-- §1. TABLA via
-- =====================================================================
CREATE TABLE IF NOT EXISTS via (
    id               SERIAL NOT NULL,
    nombre           VARCHAR(150) NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    tipo_via         VARCHAR(20)  NOT NULL,
    estado_operativo VARCHAR(30)  NOT NULL,
    CONSTRAINT pk_via PRIMARY KEY (id),
    CONSTRAINT chk_via_estado_operativo CHECK (estado_operativo IN ('operativa', 'cierre_parcial', 'cierre_total'))
);


-- =====================================================================
-- §2. TABLA parada_transporte
-- =====================================================================
CREATE TABLE IF NOT EXISTS parada_transporte (
    id               SERIAL NOT NULL,
    codigo_oficial   VARCHAR(20) UNIQUE NOT NULL,
    nombre           VARCHAR(150) NOT NULL,
    modalidad        VARCHAR(30) NOT NULL,
    tarifa_basica    NUMERIC(10,2) NOT NULL,
    accesible        BOOLEAN NOT NULL,
    lat              NUMERIC(9,6) NOT NULL,
    long             NUMERIC(9,6) NOT NULL,
    elev             NUMERIC(8,2) NOT NULL,
    hora_apertura    TIME NOT NULL,
    hora_cierre      TIME NOT NULL,
    estado_operativo VARCHAR(30) NOT NULL,
    frecuencia       INTEGER NOT NULL,
    aforo_maximo     INTEGER NOT NULL,
    activo           BOOLEAN NOT NULL DEFAULT TRUE,
    via_id           INTEGER REFERENCES via(id),
    CONSTRAINT pk_parada_transporte PRIMARY KEY (id)
);


-- =====================================================================
-- §3. TABLA equipamiento_parada
-- =====================================================================
CREATE TABLE IF NOT EXISTS equipamiento_parada (
    parada_id        INTEGER NOT NULL REFERENCES parada_transporte(id) ON DELETE CASCADE,
    tiene_techo      BOOLEAN NOT NULL DEFAULT FALSE,
    tiene_iluminacion BOOLEAN NOT NULL DEFAULT FALSE,
    tiene_taquilla   BOOLEAN NOT NULL DEFAULT FALSE,
    tiene_vigilancia BOOLEAN NOT NULL DEFAULT FALSE,
    tiene_estacionamiento BOOLEAN NOT NULL DEFAULT FALSE,
    tiene_bicicletero BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT pk_equipamiento_parada PRIMARY KEY (parada_id)
);

-- =====================================================================
-- §4. VERIFICACIÓN
-- =====================================================================
SELECT 'Tablas creadas:' AS status;
SELECT table_name FROM information_schema.tables 
WHERE table_name IN ('via', 'parada_transporte', 'equipamiento_parada')
AND table_schema = 'public'
ORDER BY table_name;
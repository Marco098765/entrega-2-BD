-- =====================================================================
-- RutasVenezuela — 09_schema_rutas.sql
-- DDL: Tablas de Rutas Turísticas (Módulo 003)
-- Ejecutar de forma aislada (tests) o tras ddl.sql.
-- NOTA: Las tablas municipio, hito, guia, visitante y parada_transporte
--       se crean aquí en versión mínima (solo id PK) porque pertenecen a
--       módulos que aún no están implementados (008) o se usan en aislamiento
--       en los tests del módulo. Ver decisión documentada en memory.md.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable (orden inverso a dependencias de FK)
-- =====================================================================
DROP TABLE IF EXISTS historial_recorrido CASCADE;
DROP TABLE IF EXISTS guia_ruta CASCADE;
DROP TABLE IF EXISTS ruta_paso CASCADE;
DROP TABLE IF EXISTS ruta CASCADE;

-- Tablas mínimas temporales (referenciadas por FK, solo id PK)
DROP TABLE IF EXISTS visitante CASCADE;
DROP TABLE IF EXISTS guia CASCADE;
DROP TABLE IF EXISTS hito CASCADE;
DROP TABLE IF EXISTS municipio CASCADE;
DROP TABLE IF EXISTS parada_transporte CASCADE;


-- =====================================================================
-- §1. TABLAS MÍNIMAS TEMPORALES (solo id PK) — para FKs de Módulo 003
-- =====================================================================

-- Municipio mínimo (referenciado por ruta.municipio_origen_id)
CREATE TABLE IF NOT EXISTS municipio (
    id               SERIAL       NOT NULL,
    nombre           VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    CONSTRAINT pk_municipio PRIMARY KEY (id)
);

-- Hito mínimo (referenciado por ruta_paso.hito_id)
CREATE TABLE IF NOT EXISTS hito (
    id      SERIAL       NOT NULL,
    nombre  VARCHAR(150) NOT NULL,
    CONSTRAINT pk_hito PRIMARY KEY (id)
);

-- Guía mínimo (referenciado por guia_ruta.guia_id)
CREATE TABLE IF NOT EXISTS guia (
    id     SERIAL       NOT NULL,
    nombre VARCHAR(150) NOT NULL,
    CONSTRAINT pk_guia PRIMARY KEY (id)
);

-- Visitante mínimo (referenciado por historial_recorrido.visitante_id)
CREATE TABLE IF NOT EXISTS visitante (
    id                SERIAL       NOT NULL,
    tipo_documento    VARCHAR(10)  NOT NULL,
    numero_documento  VARCHAR(20)  NOT NULL,
    CONSTRAINT pk_visitante PRIMARY KEY (id)
);

-- Parada de transporte mínima (referenciado por ruta_paso.parada_id)
CREATE TABLE IF NOT EXISTS parada_transporte (
    id     SERIAL       NOT NULL,
    nombre VARCHAR(150) NOT NULL,
    CONSTRAINT pk_parada_transporte PRIMARY KEY (id)
);


-- =====================================================================
-- §2. TABLA ruta
-- =====================================================================
CREATE TABLE IF NOT EXISTS ruta (
    id                 SERIAL      NOT NULL,
    nombre             VARCHAR(150) NOT NULL,
    municipio_origen_id INTEGER    NOT NULL,
    tipo               VARCHAR(20) NOT NULL,
    duracion_estimada  INTEGER     NOT NULL,
    mejor_horario      TIME,
    nivel_dificultad   VARCHAR(20) NOT NULL,
    activo             BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_ruta PRIMARY KEY (id),
    CONSTRAINT fk_ruta_municipio FOREIGN KEY (municipio_origen_id)
        REFERENCES municipio (id) ON UPDATE CASCADE,
    CONSTRAINT chk_ruta_tipo CHECK (tipo IN ('fija', 'dinamica')),
    CONSTRAINT chk_ruta_nivel_dificultad CHECK (nivel_dificultad IN ('baja', 'media', 'alta')),
    CONSTRAINT chk_ruta_duracion_estimada CHECK (duracion_estimada > 0)
);


-- =====================================================================
-- §3. TABLA ruta_paso
-- =====================================================================
CREATE TABLE IF NOT EXISTS ruta_paso (
    ruta_id   INTEGER NOT NULL,
    nro_orden INTEGER NOT NULL,
    hito_id   INTEGER,
    parada_id INTEGER,
    CONSTRAINT pk_ruta_paso PRIMARY KEY (ruta_id, nro_orden),
    CONSTRAINT fk_ruta_paso_ruta FOREIGN KEY (ruta_id)
        REFERENCES ruta (id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_ruta_paso_hito FOREIGN KEY (hito_id)
        REFERENCES hito (id) ON UPDATE CASCADE,
    CONSTRAINT fk_ruta_paso_parada FOREIGN KEY (parada_id)
        REFERENCES parada_transporte (id) ON UPDATE CASCADE,
    -- XOR: un paso es hito o parada (al menos uno, no ambos)
    CONSTRAINT chk_ruta_paso_hito_o_parada CHECK (
        (hito_id IS NOT NULL AND parada_id IS NULL)
        OR (hito_id IS NULL AND parada_id IS NOT NULL)
    ),
    CONSTRAINT chk_ruta_paso_orden CHECK (nro_orden >= 1)
);


-- =====================================================================
-- §4. TABLA guia_ruta
-- =====================================================================
CREATE TABLE IF NOT EXISTS guia_ruta (
    ruta_id INTEGER NOT NULL,
    guia_id INTEGER NOT NULL,
    CONSTRAINT pk_guia_ruta PRIMARY KEY (ruta_id, guia_id),
    CONSTRAINT fk_guia_ruta_ruta FOREIGN KEY (ruta_id)
        REFERENCES ruta (id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_guia_ruta_guia FOREIGN KEY (guia_id)
        REFERENCES guia (id) ON UPDATE CASCADE ON DELETE CASCADE
);


-- =====================================================================
-- §5. TABLA historial_recorrido
-- =====================================================================
CREATE TABLE IF NOT EXISTS historial_recorrido (
    id         SERIAL      NOT NULL,
    visitante_id INTEGER  NOT NULL,
    ruta_id      INTEGER  NOT NULL,
    fecha_hora   TIMESTAMP NOT NULL,
    completado   BOOLEAN   NOT NULL DEFAULT FALSE,
    CONSTRAINT pk_historial_recorrido PRIMARY KEY (id),
    CONSTRAINT fk_historial_visitante FOREIGN KEY (visitante_id)
        REFERENCES visitante (id) ON UPDATE CASCADE,
    CONSTRAINT fk_historial_ruta FOREIGN KEY (ruta_id)
        REFERENCES ruta (id) ON UPDATE CASCADE ON DELETE CASCADE
);


-- =====================================================================
-- §6. VERIFICACIÓN
-- =====================================================================
SELECT 'Tablas de rutas creadas:' AS status;
SELECT table_name FROM information_schema.tables
WHERE table_name IN ('ruta', 'ruta_paso', 'guia_ruta', 'historial_recorrido',
                     'municipio', 'hito', 'guia', 'visitante', 'parada_transporte')
AND table_schema = 'public'
ORDER BY table_name;

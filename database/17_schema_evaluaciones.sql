-- =====================================================================
-- RutasVenezuela — 17_schema_evaluaciones.sql
-- DDL: Tabla evaluacion y visita_hito (Módulo 005)
-- Ejecutar de forma aislada o tras ddl.sql.
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable (orden inverso a dependencias de FK)
-- =====================================================================
DROP TABLE IF EXISTS evaluacion CASCADE;


-- =====================================================================
-- §1. TABLA MINIMA: visita_hito
-- =====================================================================
-- Tabla para registrar la visita de un visitante a un hito.
-- Se crea mínima (solo id, FKs y fecha_hora) para que el trigger de
-- evaluaciones pueda verificar la existencia del registro.
-- =====================================================================
CREATE TABLE IF NOT EXISTS visita_hito (
    id                SERIAL       NOT NULL,
    visitante_id      INTEGER      NOT NULL,
    hito_id           INTEGER      NOT NULL,
    fecha_hora        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_visita_hito PRIMARY KEY (id),
    CONSTRAINT fk_visita_hito_visitante FOREIGN KEY (visitante_id)
        REFERENCES visitante (id) ON UPDATE CASCADE,
    CONSTRAINT fk_visita_hito_hito FOREIGN KEY (hito_id)
        REFERENCES hito (id) ON UPDATE CASCADE,
    CONSTRAINT uq_visita_hito_unico UNIQUE (visitante_id, hito_id)
);

-- Verificación
SELECT 'Tabla visita_hito creada:' AS status;
SELECT count(*) AS count FROM visita_hito;


-- =====================================================================
-- §2. TABLA: evaluacion
-- =====================================================================
-- Almacena las reseñas y calificaciones de visitantes sobre rutas o hitos.
-- Restricciones principales (validadas también por triggers PL/pgSQL):
--   - calificacion, indice_seguridad: rango [1,5]
--   - Exclusividad: ruta XOR hito (no ambos, ninguno)
--   - Verificación previa: debe existir en historial_recorrido o visita_hito
--   - Unicidad: un visitante solo una evaluación por elemento
-- =====================================================================
CREATE TABLE IF NOT EXISTS evaluacion (
    id                      SERIAL       NOT NULL,
    codigo_resena           VARCHAR(255) NOT NULL UNIQUE,
    calificacion            INTEGER      NOT NULL,
    indice_seguridad        INTEGER      NOT NULL,
    fecha_emision           TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    opinion_textual         TEXT,
    verificado              BOOLEAN      NOT NULL DEFAULT FALSE,
    activo                  BOOLEAN      NOT NULL DEFAULT TRUE,
    visitante_id            INTEGER      NOT NULL,
    ruta_id                 INTEGER,
    hito_id                 INTEGER,
    CONSTRAINT pk_evaluacion PRIMARY KEY (id),
    CONSTRAINT fk_evaluacion_visitante FOREIGN KEY (visitante_id)
        REFERENCES visitante (id) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_evaluacion_ruta FOREIGN KEY (ruta_id)
        REFERENCES ruta (id) ON UPDATE CASCADE ON DELETE SET NULL,
    CONSTRAINT fk_evaluacion_hito FOREIGN KEY (hito_id)
        REFERENCES hito (id) ON UPDATE CASCADE ON DELETE SET NULL,
    -- RN-02: calificacion y indice_seguridad entre 1 y 5 (validado por trigger, aquí solo esquema)
    CONSTRAINT chk_evaluacion_calificacion CHECK (calificacion BETWEEN 1 AND 5),
    CONSTRAINT chk_evaluacion_indice_seguridad CHECK (indice_seguridad BETWEEN 1 AND 5),
    -- RN-02: Exclusividad mutua: exactamente uno de ruta_id o hito_id, no ambos ni ninguno
    CONSTRAINT chk_evaluacion_exclusividad CHECK (
        (ruta_id IS NOT NULL AND hito_id IS NULL)
        OR (ruta_id IS NULL AND hito_id IS NOT NULL)
    )
);

-- Verificación
SELECT 'Tabla evaluacion creada:' AS status;
SELECT count(*) AS count FROM evaluacion
WHERE table_name = 'evaluacion';
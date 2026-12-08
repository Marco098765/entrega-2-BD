-- =====================================================================
-- RutasVenezuela — ddl.sql
-- Estructura de las 49 tablas. Sin CHECK constraints (ver constraints.sql).
-- Requiere PostgreSQL 14+.
-- Orden: territorial/hitos → rutas/vías → actores → incidencias
--        → gamificación → complementarias
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable (orden inverso a dependencias de FK)
-- =====================================================================
DROP TABLE IF EXISTS via_institucion CASCADE;
DROP TABLE IF EXISTS paso_ruta_tramo CASCADE;
DROP TABLE IF EXISTS paso_ruta CASCADE;
DROP TABLE IF EXISTS ruta_dinamica CASCADE;
DROP TABLE IF EXISTS ruta_fija CASCADE;
DROP TABLE IF EXISTS hito_institucion CASCADE;
DROP TABLE IF EXISTS visitante_insignia CASCADE;
DROP TABLE IF EXISTS visitante_nivel CASCADE;
DROP TABLE IF EXISTS insignia CASCADE;
DROP TABLE IF EXISTS nivel CASCADE;
DROP TABLE IF EXISTS movimiento CASCADE;
DROP TABLE IF EXISTS billetera CASCADE;
DROP TABLE IF EXISTS evaluacion CASCADE;
DROP TABLE IF EXISTS visita_hito CASCADE;
DROP TABLE IF EXISTS recorrido CASCADE;
DROP TABLE IF EXISTS incidencia_prorroga CASCADE;
DROP TABLE IF EXISTS incidencia CASCADE;
DROP TABLE IF EXISTS credencial_digital CASCADE;
DROP TABLE IF EXISTS experiencia_servicio CASCADE;
DROP TABLE IF EXISTS experiencia_hito CASCADE;
DROP TABLE IF EXISTS experiencia_promocional CASCADE;
DROP TABLE IF EXISTS guia_ruta CASCADE;
DROP TABLE IF EXISTS institucion CASCADE;
DROP TABLE IF EXISTS horario_comercial CASCADE;
DROP TABLE IF EXISTS comercio_horario CASCADE;
DROP TABLE IF EXISTS comercio CASCADE;
DROP TABLE IF EXISTS guia_idioma CASCADE;
DROP TABLE IF EXISTS guia_especialidad CASCADE;
DROP TABLE IF EXISTS guia CASCADE;
DROP TABLE IF EXISTS visitante_accesibilidad CASCADE;
DROP TABLE IF EXISTS visitante CASCADE;
DROP TABLE IF EXISTS prestador CASCADE;
DROP TABLE IF EXISTS cuenta CASCADE;
DROP TABLE IF EXISTS parada_hito CASCADE;
DROP TABLE IF EXISTS parada_via CASCADE;
DROP TABLE IF EXISTS parada_transporte CASCADE;
DROP TABLE IF EXISTS tramo_via_modo CASCADE;
DROP TABLE IF EXISTS tramo_via CASCADE;
DROP TABLE IF EXISTS via CASCADE;
DROP TABLE IF EXISTS ruta CASCADE;
DROP TABLE IF EXISTS anclaje_ra CASCADE;
DROP TABLE IF EXISTS hito_evento CASCADE;
DROP TABLE IF EXISTS evento CASCADE;
DROP TABLE IF EXISTS hito_categoria CASCADE;
DROP TABLE IF EXISTS categoria_hito CASCADE;
DROP TABLE IF EXISTS horario_visita CASCADE;
DROP TABLE IF EXISTS hito CASCADE;
DROP TABLE IF EXISTS parroquia CASCADE;
DROP TABLE IF EXISTS municipio CASCADE;
DROP TABLE IF EXISTS estado CASCADE;


-- =====================================================================
-- §1. DOMINIO TERRITORIAL Y HITOS
-- =====================================================================
CREATE TABLE estado (
    nombre_estado VARCHAR(60) NOT NULL,
    CONSTRAINT pk_estado PRIMARY KEY (nombre_estado)
);

CREATE TABLE municipio (
    nombre_municipio VARCHAR(80) NOT NULL,
    nombre_estado    VARCHAR(60) NOT NULL,
    CONSTRAINT pk_municipio PRIMARY KEY (nombre_municipio, nombre_estado),
    CONSTRAINT fk_municipio_estado FOREIGN KEY (nombre_estado)
        REFERENCES estado (nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE parroquia (
    nombre_parroquia VARCHAR(80) NOT NULL,
    nombre_municipio VARCHAR(80) NOT NULL,
    nombre_estado    VARCHAR(60) NOT NULL,
    CONSTRAINT pk_parroquia PRIMARY KEY (nombre_parroquia, nombre_municipio, nombre_estado),
    CONSTRAINT fk_parroquia_municipio FOREIGN KEY (nombre_municipio, nombre_estado)
        REFERENCES municipio (nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE hito (
    nombre_hito        VARCHAR(150) NOT NULL,
    nombre_parroquia   VARCHAR(80)  NOT NULL,
    nombre_municipio   VARCHAR(80)  NOT NULL,
    nombre_estado      VARCHAR(60)  NOT NULL,
    descripcion        TEXT,
    estado_operativo   VARCHAR(30)  NOT NULL,
    libre_acceso       BOOLEAN      NOT NULL,
    estado_conservacion VARCHAR(20) NOT NULL,
    activo              BOOLEAN     NOT NULL DEFAULT TRUE,
    latitud            NUMERIC(9,6) NOT NULL,
    longitud           NUMERIC(9,6) NOT NULL,
    elevacion          NUMERIC(8,2) NOT NULL,
    CONSTRAINT pk_hito PRIMARY KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado),
    CONSTRAINT fk_hito_parroquia FOREIGN KEY (nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES parroquia (nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE horario_visita (
    nombre_hito      VARCHAR(150) NOT NULL,
    nombre_parroquia VARCHAR(80)  NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    dia_semana       VARCHAR(10)  NOT NULL,
    hora_apertura    TIME         NOT NULL,
    hora_cierre      TIME         NOT NULL,
    CONSTRAINT pk_horario_visita PRIMARY KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, dia_semana, hora_apertura),
    CONSTRAINT fk_horario_visita_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE categoria_hito (
    nombre_categoria VARCHAR(60) NOT NULL,
    descripcion      TEXT,
    CONSTRAINT pk_categoria_hito PRIMARY KEY (nombre_categoria)
);

CREATE TABLE hito_categoria (
    nombre_hito      VARCHAR(150) NOT NULL,
    nombre_parroquia VARCHAR(80)  NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    nombre_categoria VARCHAR(60)  NOT NULL,
    CONSTRAINT pk_hito_categoria PRIMARY KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_categoria),
    CONSTRAINT fk_hito_categoria_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_hito_categoria_categoria_hito FOREIGN KEY (nombre_categoria)
        REFERENCES categoria_hito (nombre_categoria) ON UPDATE CASCADE
);

CREATE TABLE evento (
    nombre_evento  VARCHAR(150) NOT NULL,
    fecha_inicio   DATE         NOT NULL,
    descripcion    TEXT,
    tipo_actividad VARCHAR(60)  NOT NULL,
    fecha_fin      DATE,
    CONSTRAINT pk_evento PRIMARY KEY (nombre_evento, fecha_inicio)
);

CREATE TABLE hito_evento (
    nombre_hito         VARCHAR(150) NOT NULL,
    nombre_parroquia    VARCHAR(80)  NOT NULL,
    nombre_municipio    VARCHAR(80)  NOT NULL,
    nombre_estado       VARCHAR(60)  NOT NULL,
    nombre_evento       VARCHAR(150) NOT NULL,
    fecha_inicio_evento DATE         NOT NULL,
    CONSTRAINT pk_hito_evento PRIMARY KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_evento, fecha_inicio_evento),
    CONSTRAINT fk_hito_evento_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_hito_evento_evento FOREIGN KEY (nombre_evento, fecha_inicio_evento)
        REFERENCES evento (nombre_evento, fecha_inicio) ON UPDATE CASCADE
);

CREATE TABLE anclaje_ra (
    nombre_hito        VARCHAR(150) NOT NULL,
    nombre_parroquia   VARCHAR(80)  NOT NULL,
    nombre_municipio   VARCHAR(80)  NOT NULL,
    nombre_estado      VARCHAR(60)  NOT NULL,
    nro_anclaje        INTEGER      NOT NULL,
    latitud            NUMERIC(9,6) NOT NULL,
    longitud           NUMERIC(9,6) NOT NULL,
    altitud            NUMERIC(8,2) NOT NULL,
    azimut             NUMERIC(6,2) NOT NULL,
    inclinacion        NUMERIC(6,2) NOT NULL,
    rotacion           NUMERIC(6,2) NOT NULL,
    id_recurso_3d      VARCHAR(100) NOT NULL,
    radio_activacion_m NUMERIC(8,2) NOT NULL,
    escala             NUMERIC(8,3) NOT NULL,
    CONSTRAINT pk_anclaje_ra PRIMARY KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nro_anclaje),
    CONSTRAINT fk_anclaje_ra_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE
);


-- =====================================================================
-- §2. DOMINIO DE RUTAS Y VÍAS
-- =====================================================================
CREATE TABLE ruta (
    id                     INTEGER GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    nombre_ruta            VARCHAR(150) NOT NULL,
    nombre_municipio       VARCHAR(80)  NOT NULL,
    nombre_estado          VARCHAR(60)  NOT NULL,
    descripcion            TEXT,
    mejor_horario_inicio   TIME         NOT NULL,
    nivel_dificultad       VARCHAR(20)  NOT NULL,
    activo                 BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_ruta PRIMARY KEY (id),
    CONSTRAINT uq_ruta_composite UNIQUE (nombre_ruta, nombre_municipio, nombre_estado),
    CONSTRAINT fk_ruta_municipio FOREIGN KEY (nombre_municipio, nombre_estado)
        REFERENCES municipio (nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE via (
    nombre_via       VARCHAR(150) NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    tipo_via         VARCHAR(20)  NOT NULL,
    estado_operativo VARCHAR(30)  NOT NULL,
    activo           BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_via PRIMARY KEY (nombre_via, nombre_municipio, nombre_estado),
    CONSTRAINT fk_via_municipio FOREIGN KEY (nombre_municipio, nombre_estado)
        REFERENCES municipio (nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE tramo_via (
    nombre_via                 VARCHAR(150)  NOT NULL,
    nombre_municipio_via       VARCHAR(80)   NOT NULL,
    nombre_estado_via          VARCHAR(60)   NOT NULL,
    nro_tramo                  INTEGER       NOT NULL,
    longitud_m                 NUMERIC(10,2) NOT NULL,
    condicion_terreno          VARCHAR(20)   NOT NULL,
    tiene_escalinata           BOOLEAN       NOT NULL,
    origen_latitud             NUMERIC(9,6)  NOT NULL,
    origen_longitud            NUMERIC(9,6)  NOT NULL,
    origen_elevacion           NUMERIC(8,2)  NOT NULL,
    destino_latitud            NUMERIC(9,6)  NOT NULL,
    destino_longitud           NUMERIC(9,6)  NOT NULL,
    destino_elevacion          NUMERIC(8,2)  NOT NULL,
    nombre_parroquia           VARCHAR(80)   NOT NULL,
    nombre_municipio_parroquia VARCHAR(80)   NOT NULL,
    nombre_estado_parroquia    VARCHAR(60)   NOT NULL,
    desnivel_m                 NUMERIC(8,2)  GENERATED ALWAYS AS (destino_elevacion - origen_elevacion) STORED,
    CONSTRAINT pk_tramo_via PRIMARY KEY (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo),
    CONSTRAINT fk_tramo_via_via FOREIGN KEY (nombre_via, nombre_municipio_via, nombre_estado_via)
        REFERENCES via (nombre_via, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_tramo_via_parroquia FOREIGN KEY (nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia)
        REFERENCES parroquia (nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE tramo_via_modo (
    nombre_via           VARCHAR(150) NOT NULL,
    nombre_municipio_via VARCHAR(80)  NOT NULL,
    nombre_estado_via    VARCHAR(60)  NOT NULL,
    nro_tramo            INTEGER      NOT NULL,
    modo_permitido       VARCHAR(30)  NOT NULL,
    CONSTRAINT pk_tramo_via_modo PRIMARY KEY (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, modo_permitido),
    CONSTRAINT fk_tramo_via_modo_tramo_via FOREIGN KEY (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo)
        REFERENCES tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE parada_transporte (
    cod_terminal               VARCHAR(20)   NOT NULL,
    nombre                     VARCHAR(150)  NOT NULL,
    modalidad                  VARCHAR(30)   NOT NULL,
    tarifa_basica              NUMERIC(10,2) NOT NULL,
    nivel_accesibilidad        VARCHAR(10)   NOT NULL,
    estado_disponibilidad      VARCHAR(25)   NOT NULL,
    frecuencia_paso_min        INTEGER       NOT NULL,
    aforo_maximo               INTEGER       NOT NULL,
    latitud                    NUMERIC(9,6)  NOT NULL,
    longitud                   NUMERIC(9,6)  NOT NULL,
    elevacion                  NUMERIC(8,2)  NOT NULL,
    hora_apertura              TIME          NOT NULL,
    hora_cierre                TIME          NOT NULL,
    tiene_techo                BOOLEAN       NOT NULL,
    tiene_iluminacion          BOOLEAN       NOT NULL,
    tiene_taquilla             BOOLEAN       NOT NULL,
    tiene_vigilancia           BOOLEAN       NOT NULL,
    tiene_estacionamiento      BOOLEAN       NOT NULL,
    tiene_resguardo_bicicletas BOOLEAN       NOT NULL,
    activo                     BOOLEAN       NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_parada_transporte PRIMARY KEY (cod_terminal)
);

CREATE TABLE parada_via (
    cod_terminal     VARCHAR(20)  NOT NULL,
    nombre_via       VARCHAR(150) NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    CONSTRAINT pk_parada_via PRIMARY KEY (cod_terminal, nombre_via, nombre_municipio, nombre_estado),
    CONSTRAINT fk_parada_via_parada_transporte FOREIGN KEY (cod_terminal)
        REFERENCES parada_transporte (cod_terminal) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_parada_via_via FOREIGN KEY (nombre_via, nombre_municipio, nombre_estado)
        REFERENCES via (nombre_via, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE parada_hito (
    cod_terminal     VARCHAR(20)  NOT NULL,
    nombre_hito      VARCHAR(150) NOT NULL,
    nombre_parroquia VARCHAR(80)  NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    CONSTRAINT pk_parada_hito PRIMARY KEY (cod_terminal, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado),
    CONSTRAINT fk_parada_hito_parada_transporte FOREIGN KEY (cod_terminal)
        REFERENCES parada_transporte (cod_terminal) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_parada_hito_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);


-- =====================================================================
-- §3. DOMINIO DE ACTORES Y COMERCIAL
-- =====================================================================
CREATE TABLE cuenta (
    id_cuenta    INTEGER      GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    contrasena   VARCHAR(255) NOT NULL,
    tipo_miembro VARCHAR(15)  NOT NULL,
    CONSTRAINT pk_cuenta PRIMARY KEY (id_cuenta)
);

CREATE TABLE prestador (
    id_prestador INTEGER     GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    tipo_miembro VARCHAR(10) NOT NULL,
    CONSTRAINT pk_prestador PRIMARY KEY (id_prestador)
);

CREATE TABLE visitante (
    tipo_documento      VARCHAR(10) NOT NULL,
    numero_documento    VARCHAR(20) NOT NULL,
    nombres             VARCHAR(80) NOT NULL,
    apellidos           VARCHAR(80) NOT NULL,
    pais_origen         VARCHAR(60) NOT NULL,
    idioma_nativo       VARCHAR(40) NOT NULL,
    telefono_emergencia VARCHAR(20) NOT NULL,
    grupo_sanguineo     VARCHAR(3)  NOT NULL,
    puntos_experiencia  INTEGER     NOT NULL DEFAULT 0,
    password_hash       VARCHAR(255) NOT NULL,
    activo              BOOLEAN     NOT NULL DEFAULT TRUE,
    id_cuenta           INTEGER     NOT NULL,
    CONSTRAINT pk_visitante PRIMARY KEY (tipo_documento, numero_documento),
    CONSTRAINT uq_visitante_id_cuenta UNIQUE (id_cuenta),
    CONSTRAINT fk_visitante_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE
);

CREATE TABLE visitante_accesibilidad (
    tipo_documento          VARCHAR(10)  NOT NULL,
    numero_documento        VARCHAR(20)  NOT NULL,
    necesidad_accesibilidad VARCHAR(100) NOT NULL,
    CONSTRAINT pk_visitante_accesibilidad PRIMARY KEY (tipo_documento, numero_documento, necesidad_accesibilidad),
    CONSTRAINT fk_visitante_accesibilidad_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE guia (
    nro_rtn                  VARCHAR(20)   NOT NULL,
    codigo_licencia          VARCHAR(30)   NOT NULL,
    acreditacion_oficial     VARCHAR(100)  NOT NULL,
    anios_trayectoria        INTEGER       NOT NULL,
    tarifa_horaria           NUMERIC(10,2) NOT NULL,
    zona_geografica_asignada VARCHAR(100)  NOT NULL,
    password_hash            VARCHAR(255)  NOT NULL,
    activo                   BOOLEAN       NOT NULL DEFAULT TRUE,
    id_cuenta                INTEGER       NOT NULL,
    id_prestador             INTEGER       NOT NULL,
    CONSTRAINT pk_guia PRIMARY KEY (nro_rtn, codigo_licencia),
    CONSTRAINT uq_guia_id_cuenta UNIQUE (id_cuenta),
    CONSTRAINT uq_guia_id_prestador UNIQUE (id_prestador),
    CONSTRAINT fk_guia_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE,
    CONSTRAINT fk_guia_prestador FOREIGN KEY (id_prestador)
        REFERENCES prestador (id_prestador) ON UPDATE CASCADE
);

CREATE TABLE guia_especialidad (
    nro_rtn         VARCHAR(20) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,
    especialidad    VARCHAR(80) NOT NULL,
    CONSTRAINT pk_guia_especialidad PRIMARY KEY (nro_rtn, codigo_licencia, especialidad),
    CONSTRAINT fk_guia_especialidad_guia FOREIGN KEY (nro_rtn, codigo_licencia)
        REFERENCES guia (nro_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE guia_idioma (
    nro_rtn         VARCHAR(20) NOT NULL,
    codigo_licencia VARCHAR(30) NOT NULL,
    idioma          VARCHAR(40) NOT NULL,
    CONSTRAINT pk_guia_idioma PRIMARY KEY (nro_rtn, codigo_licencia, idioma),
    CONSTRAINT fk_guia_idioma_guia FOREIGN KEY (nro_rtn, codigo_licencia)
        REFERENCES guia (nro_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE comercio (
    rif                   VARCHAR(12)   NOT NULL,
    razon_social          VARCHAR(150)  NOT NULL,
    categoria_comercial   VARCHAR(30)   NOT NULL,
    aforo                 INTEGER       NOT NULL,
    nro_permiso_sanitario VARCHAR(30)   NOT NULL,
    cuenta_bancaria       VARCHAR(30)   NOT NULL,
    latitud               NUMERIC(9,6)  NOT NULL,
    longitud              NUMERIC(9,6)  NOT NULL,
    elevacion             NUMERIC(8,2)  NOT NULL,
    nombre_parroquia      VARCHAR(80)   NOT NULL,
    nombre_municipio      VARCHAR(80)   NOT NULL,
    nombre_estado         VARCHAR(60)   NOT NULL,
    password_hash         VARCHAR(255)  NOT NULL,
    activo                BOOLEAN       NOT NULL DEFAULT TRUE,
    id_cuenta             INTEGER       NOT NULL,
    id_prestador          INTEGER       NOT NULL,
    CONSTRAINT pk_comercio PRIMARY KEY (rif),
    CONSTRAINT uq_comercio_razon_social UNIQUE (razon_social),
    CONSTRAINT uq_comercio_id_cuenta UNIQUE (id_cuenta),
    CONSTRAINT uq_comercio_id_prestador UNIQUE (id_prestador),
    CONSTRAINT fk_comercio_parroquia FOREIGN KEY (nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES parroquia (nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE,
    CONSTRAINT fk_comercio_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE,
    CONSTRAINT fk_comercio_prestador FOREIGN KEY (id_prestador)
        REFERENCES prestador (id_prestador) ON UPDATE CASCADE
);

CREATE TABLE comercio_horario (
    rif           VARCHAR(12) NOT NULL,
    dia_semana    VARCHAR(10) NOT NULL,
    hora_apertura TIME        NOT NULL,
    hora_cierre   TIME        NOT NULL,
    CONSTRAINT pk_comercio_horario PRIMARY KEY (rif, dia_semana, hora_apertura),
    CONSTRAINT fk_comercio_horario_comercio FOREIGN KEY (rif)
        REFERENCES comercio (rif) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE horario_comercial (
    rif           VARCHAR(12) NOT NULL,
    dia_semana    VARCHAR(10) NOT NULL,
    hora_apertura TIME        NOT NULL,
    hora_cierre   TIME        NOT NULL,
    CONSTRAINT pk_horario_comercial PRIMARY KEY (rif, dia_semana, hora_apertura),
    CONSTRAINT fk_horario_comercial_comercio FOREIGN KEY (rif)
        REFERENCES comercio (rif) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE institucion (
    rif_institucional    VARCHAR(12)  NOT NULL,
    denominacion_oficial VARCHAR(200) NOT NULL,
    nivel_territorial    VARCHAR(15)  NOT NULL,
    funcionario_enlace   VARCHAR(100) NOT NULL,
    decreto_adscripcion  VARCHAR(100) NOT NULL,
    password_hash        VARCHAR(255) NOT NULL,
    activo               BOOLEAN      NOT NULL DEFAULT TRUE,
    id_cuenta            INTEGER      NOT NULL,
    CONSTRAINT pk_institucion PRIMARY KEY (rif_institucional),
    CONSTRAINT uq_institucion_denominacion_oficial UNIQUE (denominacion_oficial),
    CONSTRAINT uq_institucion_id_cuenta UNIQUE (id_cuenta),
    CONSTRAINT fk_institucion_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE
);

CREATE TABLE guia_ruta (
    nro_rtn          VARCHAR(20)  NOT NULL,
    codigo_licencia  VARCHAR(30)  NOT NULL,
    nombre_ruta      VARCHAR(150) NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    CONSTRAINT pk_guia_ruta PRIMARY KEY (nro_rtn, codigo_licencia, nombre_ruta, nombre_municipio, nombre_estado),
    CONSTRAINT fk_guia_ruta_guia FOREIGN KEY (nro_rtn, codigo_licencia)
        REFERENCES guia (nro_rtn, codigo_licencia) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_guia_ruta_ruta FOREIGN KEY (nombre_ruta, nombre_municipio, nombre_estado)
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE experiencia_promocional (
    titulo               VARCHAR(150)  NOT NULL,
    fecha_activacion     DATE          NOT NULL,
    descripcion          TEXT,
    precio_total         NUMERIC(12,2) NOT NULL,
    cupo_maximo          INTEGER       NOT NULL,
    porcentaje_descuento NUMERIC(5,2)  NOT NULL,
    fecha_vencimiento    DATE          NOT NULL,
    codigo_promocional   VARCHAR(30),
    rif_comercio         VARCHAR(12)   NULL,
    nro_rtn_guia         VARCHAR(20)   NULL,
    codigo_licencia_guia VARCHAR(30)   NULL,
    nombre_ruta          VARCHAR(150)  NOT NULL,
    nombre_municipio     VARCHAR(80)   NOT NULL,
    nombre_estado        VARCHAR(60)   NOT NULL,
    activo               BOOLEAN       NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_experiencia_promocional PRIMARY KEY (titulo, fecha_activacion),
    CONSTRAINT uq_experiencia_promocional_codigo_promocional UNIQUE (codigo_promocional),
    CONSTRAINT fk_experiencia_promocional_comercio FOREIGN KEY (rif_comercio)
        REFERENCES comercio (rif) ON UPDATE CASCADE,
    CONSTRAINT fk_experiencia_promocional_guia FOREIGN KEY (nro_rtn_guia, codigo_licencia_guia)
        REFERENCES guia (nro_rtn, codigo_licencia) ON UPDATE CASCADE,
    CONSTRAINT fk_experiencia_promocional_ruta FOREIGN KEY (nombre_ruta, nombre_municipio, nombre_estado)
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE experiencia_hito (
    titulo           VARCHAR(150) NOT NULL,
    fecha_activacion DATE         NOT NULL,
    nombre_hito      VARCHAR(150) NOT NULL,
    nombre_parroquia VARCHAR(80)  NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    CONSTRAINT pk_experiencia_hito PRIMARY KEY (titulo, fecha_activacion, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado),
    CONSTRAINT fk_experiencia_hito_experiencia_promocional FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_promocional (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_experiencia_hito_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE experiencia_servicio (
    titulo           VARCHAR(150) NOT NULL,
    fecha_activacion DATE         NOT NULL,
    rif_comercio     VARCHAR(12)  NOT NULL,
    CONSTRAINT pk_experiencia_servicio PRIMARY KEY (titulo, fecha_activacion, rif_comercio),
    CONSTRAINT fk_experiencia_servicio_experiencia_promocional FOREIGN KEY (titulo, fecha_activacion)
        REFERENCES experiencia_promocional (titulo, fecha_activacion) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_experiencia_servicio_comercio FOREIGN KEY (rif_comercio)
        REFERENCES comercio (rif) ON UPDATE CASCADE
);

CREATE TABLE credencial_digital (
    id                     INTEGER GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    codigo_verificacion    VARCHAR(30) UNIQUE NOT NULL,
    fecha_hora_programada  TIMESTAMP NOT NULL,
    monto                  NUMERIC(12,2) NOT NULL,
    beneficiarios          INTEGER NOT NULL DEFAULT 1,
    estado                 VARCHAR(15) NOT NULL DEFAULT 'emitido',
    fecha_hora_canje       TIMESTAMP,
    visitante_id           INTEGER,
    hito_id                VARCHAR(150),
    nombre_parroquia_hito  VARCHAR(80),
    nombre_municipio_hito  VARCHAR(80),
    nombre_estado_hito     VARCHAR(60),
    rif_comercio           VARCHAR(12),
    nro_rtn_guia           VARCHAR(20),
    codigo_licencia_guia   VARCHAR(30),
    activo                 BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_credencial_digital PRIMARY KEY (id)
);

-- FK to visitante
ALTER TABLE credencial_digital ADD CONSTRAINT fk_credencial_digital_visitante
    FOREIGN KEY (visitante_id) REFERENCES visitante (id_cuenta);

-- FK to hito (via name-based reference)
ALTER TABLE credencial_digital ADD CONSTRAINT fk_credencial_digital_hito
    FOREIGN KEY (hito_id, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) MATCH FULL ON UPDATE CASCADE;

-- FK to comercio
ALTER TABLE credencial_digital ADD CONSTRAINT fk_credencial_digital_comercio
    FOREIGN KEY (rif_comercio) REFERENCES comercio (rif) ON UPDATE CASCADE;

-- FK to guia (via nro_rtn + codigo_licencia)
ALTER TABLE credencial_digital ADD CONSTRAINT fk_credencial_digital_guia
    FOREIGN KEY (nro_rtn_guia, codigo_licencia_guia) REFERENCES guia (nro_rtn, codigo_licencia) ON UPDATE CASCADE;


-- =====================================================================
-- §4. DOMINIO DE INCIDENCIAS, RECORRIDOS Y EVALUACIONES
-- =====================================================================
CREATE TABLE incidencia (
    numero_reporte            INTEGER     GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    fecha_hora_deteccion      TIMESTAMP   NOT NULL,
    fecha_estimada_resolucion DATE        NOT NULL,
    descripcion               TEXT        NOT NULL,
    tipo_incidencia           VARCHAR(30) NOT NULL,
    estado_reporte            VARCHAR(15) NOT NULL DEFAULT 'preliminar',
    nivel_severidad           VARCHAR(10) NOT NULL,
    fecha_hora_confirmacion   TIMESTAMP,
    fecha_hora_cierre         TIMESTAMP,
    id_cuenta_genera          INTEGER     NOT NULL,
    rif_institucion_confirma  VARCHAR(12),
    rif_institucion_cierra    VARCHAR(12),
    nombre_hito               VARCHAR(150),
    nombre_parroquia_hito     VARCHAR(80),
    nombre_municipio_hito     VARCHAR(80),
    nombre_estado_hito        VARCHAR(60),
    nombre_via                VARCHAR(150),
    nombre_municipio_via      VARCHAR(80),
    nombre_estado_via         VARCHAR(60),
    nro_tramo                 INTEGER,
    activo                    BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_incidencia PRIMARY KEY (numero_reporte),
    CONSTRAINT fk_incidencia_cuenta FOREIGN KEY (id_cuenta_genera)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE,
    CONSTRAINT fk_incidencia_institucion FOREIGN KEY (rif_institucion_confirma)
        REFERENCES institucion (rif_institucional) ON UPDATE CASCADE,
    CONSTRAINT fk_incidencia_institucion_2 FOREIGN KEY (rif_institucion_cierra)
        REFERENCES institucion (rif_institucional) ON UPDATE CASCADE,
    CONSTRAINT fk_incidencia_hito FOREIGN KEY (nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) MATCH FULL ON UPDATE CASCADE,
    CONSTRAINT fk_incidencia_tramo_via FOREIGN KEY (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo)
        REFERENCES tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo) MATCH FULL ON UPDATE CASCADE
);

CREATE TABLE incidencia_prorroga (
    numero_reporte         INTEGER   NOT NULL,
    nueva_fecha_resolucion DATE      NOT NULL,
    justificacion          TEXT      NOT NULL,
    fecha_registro         TIMESTAMP NOT NULL,
    CONSTRAINT pk_incidencia_prorroga PRIMARY KEY (numero_reporte, nueva_fecha_resolucion),
    CONSTRAINT fk_incidencia_prorroga_incidencia FOREIGN KEY (numero_reporte)
        REFERENCES incidencia (numero_reporte) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE recorrido (
    tipo_documento    VARCHAR(10)  NOT NULL,
    numero_documento  VARCHAR(20)  NOT NULL,
    nombre_ruta       VARCHAR(150) NOT NULL,
    nombre_municipio  VARCHAR(80)  NOT NULL,
    nombre_estado     VARCHAR(60)  NOT NULL,
    fecha_hora_inicio TIMESTAMP    NOT NULL,
    fecha_hora_fin    TIMESTAMP,
    completado        BOOLEAN      NOT NULL DEFAULT FALSE,
    CONSTRAINT pk_recorrido PRIMARY KEY (tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado, fecha_hora_inicio),
    CONSTRAINT fk_recorrido_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE,
    CONSTRAINT fk_recorrido_ruta FOREIGN KEY (nombre_ruta, nombre_municipio, nombre_estado)
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE visita_hito (
    tipo_documento    VARCHAR(10)  NOT NULL,
    numero_documento  VARCHAR(20)  NOT NULL,
    nombre_hito       VARCHAR(150) NOT NULL,
    nombre_parroquia  VARCHAR(80)  NOT NULL,
    nombre_municipio  VARCHAR(80)  NOT NULL,
    nombre_estado     VARCHAR(60)  NOT NULL,
    fecha_hora_visita TIMESTAMP    NOT NULL,
    completada        BOOLEAN      NOT NULL DEFAULT FALSE,
    CONSTRAINT pk_visita_hito PRIMARY KEY (tipo_documento, numero_documento, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, fecha_hora_visita),
    CONSTRAINT fk_visita_hito_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE,
    CONSTRAINT fk_visita_hito_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE
);

CREATE TABLE evaluacion (
    codigo_resena         VARCHAR(20) NOT NULL,
    calificacion          SMALLINT    NOT NULL,
    indice_seguridad      SMALLINT    NOT NULL,
    fecha_emision         DATE        NOT NULL,
    opinion               TEXT,
    verificada            BOOLEAN     NOT NULL DEFAULT FALSE,
    activo                BOOLEAN     NOT NULL DEFAULT TRUE,
    tipo_documento        VARCHAR(10) NOT NULL,
    numero_documento      VARCHAR(20) NOT NULL,
    nombre_ruta           VARCHAR(150),
    nombre_municipio_ruta VARCHAR(80),
    nombre_estado_ruta    VARCHAR(60),
    nombre_hito           VARCHAR(150),
    nombre_parroquia_hito VARCHAR(80),
    nombre_municipio_hito VARCHAR(80),
    nombre_estado_hito    VARCHAR(60),
    CONSTRAINT pk_evaluacion PRIMARY KEY (codigo_resena),
    CONSTRAINT fk_evaluacion_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE,
    CONSTRAINT fk_evaluacion_ruta FOREIGN KEY (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta)
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) MATCH FULL ON UPDATE CASCADE,
    CONSTRAINT fk_evaluacion_hito FOREIGN KEY (nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) MATCH FULL ON UPDATE CASCADE
);


-- =====================================================================
-- §5. DOMINIO DE GAMIFICACIÓN Y BILLETERA
-- =====================================================================
CREATE TABLE billetera (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    saldo            NUMERIC(12,2) NOT NULL DEFAULT 0,
    CONSTRAINT pk_billetera PRIMARY KEY (tipo_documento, numero_documento),
    CONSTRAINT fk_billetera_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE movimiento (
    nro_movimiento   INTEGER       GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    tipo_documento   VARCHAR(10)   NOT NULL,
    numero_documento VARCHAR(20)   NOT NULL,
    monto            NUMERIC(12,2) NOT NULL,
    tipo_movimiento  VARCHAR(15)   NOT NULL,
    fecha_hora       TIMESTAMP     NOT NULL,
    CONSTRAINT pk_movimiento PRIMARY KEY (nro_movimiento),
    CONSTRAINT fk_movimiento_billetera FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES billetera (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE nivel (
    nombre_nivel      VARCHAR(60) NOT NULL,
    puntos_requeridos INTEGER     NOT NULL,
    descripcion       TEXT,
    CONSTRAINT pk_nivel PRIMARY KEY (nombre_nivel)
);

CREATE TABLE insignia (
    nombre_insignia VARCHAR(60) NOT NULL,
    descripcion     TEXT,
    CONSTRAINT pk_insignia PRIMARY KEY (nombre_insignia)
);

CREATE TABLE visitante_nivel (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    nombre_nivel     VARCHAR(60) NOT NULL,
    fecha_obtencion  TIMESTAMP   NOT NULL,
    CONSTRAINT pk_visitante_nivel PRIMARY KEY (tipo_documento, numero_documento, nombre_nivel),
    CONSTRAINT fk_visitante_nivel_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_visitante_nivel_nivel FOREIGN KEY (nombre_nivel)
        REFERENCES nivel (nombre_nivel) ON UPDATE CASCADE
);

CREATE TABLE visitante_insignia (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    nombre_insignia  VARCHAR(60) NOT NULL,
    fecha_obtencion  TIMESTAMP   NOT NULL,
    CONSTRAINT pk_visitante_insignia PRIMARY KEY (tipo_documento, numero_documento, nombre_insignia),
    CONSTRAINT fk_visitante_insignia_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_visitante_insignia_insignia FOREIGN KEY (nombre_insignia)
        REFERENCES insignia (nombre_insignia) ON UPDATE CASCADE
);


-- =====================================================================
-- §6. TABLAS COMPLEMENTARIAS
-- =====================================================================
CREATE TABLE hito_institucion (
    nombre_hito       VARCHAR(150) NOT NULL,
    nombre_parroquia  VARCHAR(80)  NOT NULL,
    nombre_municipio  VARCHAR(80)  NOT NULL,
    nombre_estado     VARCHAR(60)  NOT NULL,
    rif_institucional VARCHAR(12)  NOT NULL,
    CONSTRAINT pk_hito_institucion PRIMARY KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, rif_institucional),
    CONSTRAINT fk_hito_institucion_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_hito_institucion_institucion FOREIGN KEY (rif_institucional)
        REFERENCES institucion (rif_institucional) ON UPDATE CASCADE
);

CREATE TABLE ruta_fija (
    nombre_ruta              VARCHAR(150) NOT NULL,
    nombre_municipio         VARCHAR(80)  NOT NULL,
    nombre_estado            VARCHAR(60)  NOT NULL,
    rif_institucion_curadora VARCHAR(12)  NOT NULL,
    CONSTRAINT pk_ruta_fija PRIMARY KEY (nombre_ruta, nombre_municipio, nombre_estado),
    CONSTRAINT fk_ruta_fija_ruta FOREIGN KEY (nombre_ruta, nombre_municipio, nombre_estado)
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_ruta_fija_institucion FOREIGN KEY (rif_institucion_curadora)
        REFERENCES institucion (rif_institucional) ON UPDATE CASCADE
);

CREATE TABLE ruta_dinamica (
    nombre_ruta      VARCHAR(150) NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    fecha_creacion   TIMESTAMP    NOT NULL,
    tipo_documento   VARCHAR(10)  NOT NULL,
    numero_documento VARCHAR(20)  NOT NULL,
    CONSTRAINT pk_ruta_dinamica PRIMARY KEY (nombre_ruta, nombre_municipio, nombre_estado),
    CONSTRAINT fk_ruta_dinamica_ruta FOREIGN KEY (nombre_ruta, nombre_municipio, nombre_estado)
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_ruta_dinamica_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE
);

CREATE TABLE paso_ruta (
    nombre_ruta           VARCHAR(150) NOT NULL,
    nombre_municipio_ruta VARCHAR(80)  NOT NULL,
    nombre_estado_ruta    VARCHAR(60)  NOT NULL,
    nro_orden             INTEGER      NOT NULL,
    modo_traslado         VARCHAR(30)  NOT NULL,
    tiempo_estimado_min   INTEGER      NOT NULL,
    nombre_hito           VARCHAR(150),
    nombre_parroquia_hito VARCHAR(80),
    nombre_municipio_hito VARCHAR(80),
    nombre_estado_hito    VARCHAR(60),
    cod_terminal          VARCHAR(20),
    CONSTRAINT pk_paso_ruta PRIMARY KEY (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden),
    CONSTRAINT fk_paso_ruta_ruta FOREIGN KEY (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta)
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_paso_ruta_hito FOREIGN KEY (nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) MATCH FULL ON UPDATE CASCADE,
    CONSTRAINT fk_paso_ruta_parada_transporte FOREIGN KEY (cod_terminal)
        REFERENCES parada_transporte (cod_terminal) ON UPDATE CASCADE
);

CREATE TABLE paso_ruta_tramo (
    nombre_ruta           VARCHAR(150) NOT NULL,
    nombre_municipio_ruta VARCHAR(80)  NOT NULL,
    nombre_estado_ruta    VARCHAR(60)  NOT NULL,
    nro_orden             INTEGER      NOT NULL,
    nombre_via            VARCHAR(150) NOT NULL,
    nombre_municipio_via  VARCHAR(80)  NOT NULL,
    nombre_estado_via     VARCHAR(60)  NOT NULL,
    nro_tramo             INTEGER      NOT NULL,
    orden_tramo           INTEGER      NOT NULL,
    CONSTRAINT pk_paso_ruta_tramo PRIMARY KEY (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo),
    CONSTRAINT uq_paso_ruta_tramo_orden UNIQUE (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden, orden_tramo),
    CONSTRAINT fk_paso_ruta_tramo_paso_ruta FOREIGN KEY (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden)
        REFERENCES paso_ruta (nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_paso_ruta_tramo_tramo_via FOREIGN KEY (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo)
        REFERENCES tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo) ON UPDATE CASCADE
);

CREATE TABLE via_institucion (
    nombre_via        VARCHAR(150) NOT NULL,
    nombre_municipio  VARCHAR(80)  NOT NULL,
    nombre_estado     VARCHAR(60)  NOT NULL,
    rif_institucional VARCHAR(12)  NOT NULL,
    CONSTRAINT pk_via_institucion PRIMARY KEY (nombre_via, nombre_municipio, nombre_estado, rif_institucional),
    CONSTRAINT fk_via_institucion_via FOREIGN KEY (nombre_via, nombre_municipio, nombre_estado)
        REFERENCES via (nombre_via, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_via_institucion_institucion FOREIGN KEY (rif_institucional)
        REFERENCES institucion (rif_institucional) ON UPDATE CASCADE
);

-- =====================================================================
-- VISTA UNIFICADA PARA AUTENTICACIÓN (Módulo 007 - Actores y Autenticación)
-- =====================================================================
CREATE OR REPLACE VIEW vista_actores_login AS
SELECT
    tipo_documento || ':' || numero_documento AS identificador,
    password_hash,
    'visitante' AS rol,
    activo
FROM visitante
UNION ALL
SELECT
    nro_rtn || ':' || codigo_licencia AS identificador,
    password_hash,
    'guia' AS rol,
    activo
FROM guia
UNION ALL
SELECT
    rif AS identificador,
    password_hash,
    'comercio' AS rol,
    activo
FROM comercio
UNION ALL
SELECT
    rif_institucional AS identificador,
    password_hash,
    'institucion' AS rol,
    activo
FROM institucion;

-- ============================================================================
-- ddl.sql
-- Creación de tablas y dominios.
-- Aquí van: CREATE DOMAIN, CREATE TABLE, ... (estructura de la base de datos).
-- No contiene datos; los datos de prueba van en seed_data.sql.
-- ============================================================================

-- =====================================================================
-- RutasVenezuela — Segunda Entrega — DDL Definitivo v5
-- PostgreSQL 14+
-- Incluye: DROP re-ejecutable + 49 tablas + triggers de validación P1-P3
-- =====================================================================


-- =====================================================================
-- §0. DROP — eliminar en orden inverso a dependencias de FK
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

-- Limpiar funciones si ya existían
DROP FUNCTION IF EXISTS fn_validar_subtipo_cuenta() CASCADE;
DROP FUNCTION IF EXISTS fn_validar_subtipo_prestador() CASCADE;
DROP FUNCTION IF EXISTS fn_validar_cuenta_genera_incidencia() CASCADE;
DROP FUNCTION IF EXISTS fn_validar_incidencia_preliminar() CASCADE;


-- =====================================================================
-- §1.1. Dominio territorial y hitos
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
    latitud            NUMERIC(9,6) NOT NULL,
    longitud           NUMERIC(9,6) NOT NULL,
    elevacion          NUMERIC(8,2) NOT NULL,
    CONSTRAINT pk_hito PRIMARY KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado),
    CONSTRAINT fk_hito_parroquia FOREIGN KEY (nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES parroquia (nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE,
    CONSTRAINT ck_hito_estado_operativo CHECK (estado_operativo IN ('disponible','en_restauracion','clausurado_temporalmente','cerrado_permanentemente')),
    CONSTRAINT ck_hito_estado_conservacion CHECK (estado_conservacion IN ('excelente','bueno','regular','deficiente','critico')),
    CONSTRAINT ck_hito_coords CHECK (latitud BETWEEN -90 AND 90 AND longitud BETWEEN -180 AND 180)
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
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_horario_visita_dia_semana CHECK (dia_semana IN ('lunes','martes','miercoles','jueves','viernes','sabado','domingo')),
    CONSTRAINT ck_horario_visita_horas CHECK (hora_cierre > hora_apertura)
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
    CONSTRAINT pk_evento PRIMARY KEY (nombre_evento, fecha_inicio),
    CONSTRAINT ck_evento_fechas CHECK (fecha_fin IS NULL OR fecha_fin >= fecha_inicio)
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
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_anclaje_ra_coords CHECK (latitud BETWEEN -90 AND 90 AND longitud BETWEEN -180 AND 180),
    CONSTRAINT ck_anclaje_ra_orientacion CHECK (azimut >= 0 AND azimut < 360 AND inclinacion BETWEEN -90 AND 90 AND rotacion >= 0 AND rotacion < 360),
    CONSTRAINT ck_anclaje_ra_radio_escala CHECK (radio_activacion_m > 0 AND escala > 0)
);


-- =====================================================================
-- §1.2. Dominio de rutas y vías
-- =====================================================================
CREATE TABLE ruta (
    nombre_ruta          VARCHAR(150) NOT NULL,
    nombre_municipio     VARCHAR(80)  NOT NULL,
    nombre_estado        VARCHAR(60)  NOT NULL,
    descripcion          TEXT,
    mejor_horario_inicio TIME         NOT NULL,
    nivel_dificultad     VARCHAR(20)  NOT NULL,
    CONSTRAINT pk_ruta PRIMARY KEY (nombre_ruta, nombre_municipio, nombre_estado),
    CONSTRAINT fk_ruta_municipio FOREIGN KEY (nombre_municipio, nombre_estado)
        REFERENCES municipio (nombre_municipio, nombre_estado) ON UPDATE CASCADE,
    CONSTRAINT ck_ruta_nivel_dificultad CHECK (nivel_dificultad IN ('facil','moderado','dificil','extremo'))
);

CREATE TABLE via (
    nombre_via       VARCHAR(150) NOT NULL,
    nombre_municipio VARCHAR(80)  NOT NULL,
    nombre_estado    VARCHAR(60)  NOT NULL,
    tipo_via         VARCHAR(20)  NOT NULL,
    estado_operativo VARCHAR(30)  NOT NULL,
    CONSTRAINT pk_via PRIMARY KEY (nombre_via, nombre_municipio, nombre_estado),
    CONSTRAINT fk_via_municipio FOREIGN KEY (nombre_municipio, nombre_estado)
        REFERENCES municipio (nombre_municipio, nombre_estado) ON UPDATE CASCADE,
    CONSTRAINT ck_via_tipo_via CHECK (tipo_via IN ('calle','avenida','bulevar','camineria','sendero','puente')),
    CONSTRAINT ck_via_estado_operativo CHECK (estado_operativo IN ('operativa','cierre_parcial','cierre_total'))
);

CREATE TABLE tramo_via (
    nombre_via                 VARCHAR(150) NOT NULL,
    nombre_municipio_via       VARCHAR(80)  NOT NULL,
    nombre_estado_via          VARCHAR(60)  NOT NULL,
    nro_tramo                  INTEGER      NOT NULL,
    longitud_m                 NUMERIC(10,2) NOT NULL,
    condicion_terreno          VARCHAR(20)  NOT NULL,
    tiene_escalinata           BOOLEAN      NOT NULL,
    origen_latitud             NUMERIC(9,6) NOT NULL,
    origen_longitud            NUMERIC(9,6) NOT NULL,
    origen_elevacion           NUMERIC(8,2) NOT NULL,
    destino_latitud            NUMERIC(9,6) NOT NULL,
    destino_longitud           NUMERIC(9,6) NOT NULL,
    destino_elevacion          NUMERIC(8,2) NOT NULL,
    nombre_parroquia           VARCHAR(80)  NOT NULL,
    nombre_municipio_parroquia VARCHAR(80)  NOT NULL,
    nombre_estado_parroquia    VARCHAR(60)  NOT NULL,
    desnivel_m                 NUMERIC(8,2) GENERATED ALWAYS AS (destino_elevacion - origen_elevacion) STORED,
    CONSTRAINT pk_tramo_via PRIMARY KEY (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo),
    CONSTRAINT fk_tramo_via_via FOREIGN KEY (nombre_via, nombre_municipio_via, nombre_estado_via)
        REFERENCES via (nombre_via, nombre_municipio, nombre_estado) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT fk_tramo_via_parroquia FOREIGN KEY (nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia)
        REFERENCES parroquia (nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE,
    CONSTRAINT ck_tramo_via_condicion_terreno CHECK (condicion_terreno IN ('asfalto','concreto','adoquin','tierra','grava','rocoso')),
    CONSTRAINT ck_tramo_via_primer_tramo CHECK (nro_tramo <> 1 OR (nombre_municipio_parroquia = nombre_municipio_via AND nombre_estado_parroquia = nombre_estado_via)),
    CONSTRAINT ck_tramo_via_nro CHECK (nro_tramo >= 1),
    CONSTRAINT ck_tramo_via_longitud CHECK (longitud_m > 0),
    CONSTRAINT ck_tramo_via_coords CHECK (origen_latitud BETWEEN -90 AND 90 AND destino_latitud BETWEEN -90 AND 90
                                        AND origen_longitud BETWEEN -180 AND 180 AND destino_longitud BETWEEN -180 AND 180)
);

CREATE TABLE tramo_via_modo (
    nombre_via           VARCHAR(150) NOT NULL,
    nombre_municipio_via VARCHAR(80)  NOT NULL,
    nombre_estado_via    VARCHAR(60)  NOT NULL,
    nro_tramo            INTEGER      NOT NULL,
    modo_permitido       VARCHAR(30)  NOT NULL,
    CONSTRAINT pk_tramo_via_modo PRIMARY KEY (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, modo_permitido),
    CONSTRAINT fk_tramo_via_modo_tramo_via FOREIGN KEY (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo)
        REFERENCES tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_tramo_via_modo_modo_permitido CHECK (modo_permitido IN ('a_pie','bicicleta','transporte_publico','vehiculo_adaptado'))
);

CREATE TABLE parada_transporte (
    cod_terminal               VARCHAR(20)  NOT NULL,
    nombre                     VARCHAR(150) NOT NULL,
    modalidad                  VARCHAR(30)  NOT NULL,
    tarifa_basica              NUMERIC(10,2) NOT NULL,
    nivel_accesibilidad        VARCHAR(10)  NOT NULL,
    estado_disponibilidad      VARCHAR(25)  NOT NULL,
    frecuencia_paso_min        INTEGER      NOT NULL,
    aforo_maximo               INTEGER      NOT NULL,
    latitud                    NUMERIC(9,6) NOT NULL,
    longitud                   NUMERIC(9,6) NOT NULL,
    elevacion                  NUMERIC(8,2) NOT NULL,
    hora_apertura              TIME         NOT NULL,
    hora_cierre                TIME         NOT NULL,
    tiene_techo                BOOLEAN      NOT NULL,
    tiene_iluminacion          BOOLEAN      NOT NULL,
    tiene_taquilla             BOOLEAN      NOT NULL,
    tiene_vigilancia           BOOLEAN      NOT NULL,
    tiene_estacionamiento      BOOLEAN      NOT NULL,
    tiene_resguardo_bicicletas BOOLEAN      NOT NULL,
    CONSTRAINT pk_parada_transporte PRIMARY KEY (cod_terminal),
    CONSTRAINT ck_parada_transporte_modalidad CHECK (modalidad IN ('metro','autobus_urbano','embarcadero','teleferico')),
    CONSTRAINT ck_parada_transporte_nivel_accesibilidad CHECK (nivel_accesibilidad IN ('total','parcial','ninguna')),
    CONSTRAINT ck_parada_transporte_estado_disponibilidad CHECK (estado_disponibilidad IN ('activa','en_mantenimiento','fuera_de_servicio')),
    CONSTRAINT ck_parada_transporte_horas CHECK (hora_cierre > hora_apertura),
    CONSTRAINT ck_parada_transporte_tarifa CHECK (tarifa_basica >= 0),
    CONSTRAINT ck_parada_transporte_frecuencia CHECK (frecuencia_paso_min >= 1),
    CONSTRAINT ck_parada_transporte_aforo CHECK (aforo_maximo >= 1),
    CONSTRAINT ck_parada_transporte_coords CHECK (latitud BETWEEN -90 AND 90 AND longitud BETWEEN -180 AND 180)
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
-- §1.3. Dominio de actores y comercial
-- =====================================================================
CREATE TABLE cuenta (
    id_cuenta    INTEGER GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    contrasena   VARCHAR(255) NOT NULL,
    tipo_miembro VARCHAR(15)  NOT NULL,
    CONSTRAINT pk_cuenta PRIMARY KEY (id_cuenta),
    CONSTRAINT ck_cuenta_tipo_miembro CHECK (tipo_miembro IN ('VISITANTE','GUIA','COMERCIO','INSTITUCION'))
);

CREATE TABLE prestador (
    id_prestador INTEGER GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    tipo_miembro VARCHAR(10) NOT NULL,
    CONSTRAINT pk_prestador PRIMARY KEY (id_prestador),
    CONSTRAINT ck_prestador_tipo_miembro CHECK (tipo_miembro IN ('GUIA','COMERCIO'))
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
    id_cuenta           INTEGER     NOT NULL,
    CONSTRAINT pk_visitante PRIMARY KEY (tipo_documento, numero_documento),
    CONSTRAINT uq_visitante_id_cuenta UNIQUE (id_cuenta),
    CONSTRAINT fk_visitante_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE,
    CONSTRAINT ck_visitante_tipo_documento CHECK (tipo_documento IN ('cedula','pasaporte')),
    CONSTRAINT ck_visitante_grupo_sanguineo CHECK (grupo_sanguineo IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')),
    CONSTRAINT ck_visitante_puntos CHECK (puntos_experiencia >= 0)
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
    nro_rtn                  VARCHAR(20) NOT NULL,
    codigo_licencia          VARCHAR(30) NOT NULL,
    acreditacion_oficial     VARCHAR(100) NOT NULL,
    anios_trayectoria        INTEGER NOT NULL,
    tarifa_horaria           NUMERIC(10,2) NOT NULL,
    zona_geografica_asignada VARCHAR(100) NOT NULL,
    id_cuenta                INTEGER NOT NULL,
    id_prestador             INTEGER NOT NULL,
    CONSTRAINT pk_guia PRIMARY KEY (nro_rtn, codigo_licencia),
    CONSTRAINT uq_guia_id_cuenta UNIQUE (id_cuenta),
    CONSTRAINT uq_guia_id_prestador UNIQUE (id_prestador),
    CONSTRAINT fk_guia_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE,
    CONSTRAINT fk_guia_prestador FOREIGN KEY (id_prestador)
        REFERENCES prestador (id_prestador) ON UPDATE CASCADE,
    CONSTRAINT ck_guia_valores CHECK (anios_trayectoria >= 0 AND tarifa_horaria >= 0)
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
    rif                   VARCHAR(12)  NOT NULL,
    razon_social          VARCHAR(150) NOT NULL,
    categoria_comercial   VARCHAR(30)  NOT NULL,
    aforo                 INTEGER      NOT NULL,
    nro_permiso_sanitario VARCHAR(30)  NOT NULL,
    cuenta_bancaria       VARCHAR(30)  NOT NULL,
    latitud               NUMERIC(9,6) NOT NULL,
    longitud              NUMERIC(9,6) NOT NULL,
    elevacion             NUMERIC(8,2) NOT NULL,
    nombre_parroquia      VARCHAR(80)  NOT NULL,
    nombre_municipio      VARCHAR(80)  NOT NULL,
    nombre_estado         VARCHAR(60)  NOT NULL,
    id_cuenta             INTEGER      NOT NULL,
    id_prestador          INTEGER      NOT NULL,
    CONSTRAINT pk_comercio PRIMARY KEY (rif),
    CONSTRAINT uq_comercio_razon_social UNIQUE (razon_social),
    CONSTRAINT uq_comercio_id_cuenta UNIQUE (id_cuenta),
    CONSTRAINT uq_comercio_id_prestador UNIQUE (id_prestador),
    CONSTRAINT fk_comercio_parroquia FOREIGN KEY (nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES parroquia (nombre_parroquia, nombre_municipio, nombre_estado) ON UPDATE CASCADE,
    CONSTRAINT fk_comercio_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE,
    CONSTRAINT fk_comercio_prestador FOREIGN KEY (id_prestador)
        REFERENCES prestador (id_prestador) ON UPDATE CASCADE,
    CONSTRAINT ck_comercio_categoria_comercial CHECK (categoria_comercial IN ('gastronomico','sanitario','alquiler_equipos','artesania','otro')),
    CONSTRAINT ck_comercio_aforo CHECK (aforo >= 1),
    CONSTRAINT ck_comercio_coords CHECK (latitud BETWEEN -90 AND 90 AND longitud BETWEEN -180 AND 180)
);

CREATE TABLE comercio_horario (
    rif           VARCHAR(12) NOT NULL,
    dia_semana    VARCHAR(10) NOT NULL,
    hora_apertura TIME NOT NULL,
    hora_cierre   TIME NOT NULL,
    CONSTRAINT pk_comercio_horario PRIMARY KEY (rif, dia_semana, hora_apertura),
    CONSTRAINT fk_comercio_horario_comercio FOREIGN KEY (rif)
        REFERENCES comercio (rif) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_comercio_horario_dia_semana CHECK (dia_semana IN ('lunes','martes','miercoles','jueves','viernes','sabado','domingo')),
    CONSTRAINT ck_comercio_horario_horas CHECK (hora_cierre > hora_apertura)
);

CREATE TABLE institucion (
    rif_institucional    VARCHAR(12)  NOT NULL,
    denominacion_oficial VARCHAR(200) NOT NULL,
    nivel_territorial    VARCHAR(15)  NOT NULL,
    funcionario_enlace   VARCHAR(100) NOT NULL,
    decreto_adscripcion  VARCHAR(100) NOT NULL,
    id_cuenta            INTEGER      NOT NULL,
    CONSTRAINT pk_institucion PRIMARY KEY (rif_institucional),
    CONSTRAINT uq_institucion_denominacion_oficial UNIQUE (denominacion_oficial),
    CONSTRAINT uq_institucion_id_cuenta UNIQUE (id_cuenta),
    CONSTRAINT fk_institucion_cuenta FOREIGN KEY (id_cuenta)
        REFERENCES cuenta (id_cuenta) ON UPDATE CASCADE,
    CONSTRAINT ck_institucion_nivel_territorial CHECK (nivel_territorial IN ('nacional','estadal','municipal'))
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
    titulo               VARCHAR(150) NOT NULL,
    fecha_activacion     DATE         NOT NULL,
    descripcion          TEXT,
    precio_total         NUMERIC(12,2) NOT NULL,
    cupo_maximo          INTEGER      NOT NULL,
    porcentaje_descuento NUMERIC(5,2) NOT NULL,
    fecha_vencimiento    DATE         NOT NULL,
    codigo_promocional   VARCHAR(30),
    rif_comercio         VARCHAR(12)  NOT NULL,
    nro_rtn_guia         VARCHAR(20)  NOT NULL,
    codigo_licencia_guia VARCHAR(30)  NOT NULL,
    nombre_ruta          VARCHAR(150) NOT NULL,
    nombre_municipio     VARCHAR(80)  NOT NULL,
    nombre_estado        VARCHAR(60)  NOT NULL,
    CONSTRAINT pk_experiencia_promocional PRIMARY KEY (titulo, fecha_activacion),
    CONSTRAINT uq_experiencia_promocional_codigo_promocional UNIQUE (codigo_promocional),
    CONSTRAINT fk_experiencia_promocional_comercio FOREIGN KEY (rif_comercio)
        REFERENCES comercio (rif) ON UPDATE CASCADE,
    CONSTRAINT fk_experiencia_promocional_guia FOREIGN KEY (nro_rtn_guia, codigo_licencia_guia)
        REFERENCES guia (nro_rtn, codigo_licencia) ON UPDATE CASCADE,
    CONSTRAINT fk_experiencia_promocional_ruta FOREIGN KEY (nombre_ruta, nombre_municipio, nombre_estado)
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) ON UPDATE CASCADE,
    CONSTRAINT ck_experiencia_promocional_fechas CHECK (fecha_vencimiento > fecha_activacion),
    CONSTRAINT ck_experiencia_promocional_cupo CHECK (cupo_maximo >= 1),
    CONSTRAINT ck_experiencia_promocional_descuento CHECK (porcentaje_descuento BETWEEN 0 AND 100),
    CONSTRAINT ck_experiencia_promocional_precio CHECK (precio_total >= 0)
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
    codigo_verificacion    VARCHAR(30) NOT NULL,
    fecha_hora_visita      TIMESTAMP   NOT NULL,
    monto_abonado          NUMERIC(12,2) NOT NULL,
    cantidad_beneficiarios INTEGER     NOT NULL,
    estado_pase            VARCHAR(15) NOT NULL DEFAULT 'emitido',
    fecha_hora_canje       TIMESTAMP,
    tipo_documento         VARCHAR(10) NOT NULL,
    numero_documento       VARCHAR(20) NOT NULL,
    nombre_hito            VARCHAR(150),
    nombre_parroquia       VARCHAR(80),
    nombre_municipio       VARCHAR(80),
    nombre_estado          VARCHAR(60),
    rif_comercio           VARCHAR(12),
    id_prestador           INTEGER     NOT NULL,
    CONSTRAINT pk_credencial_digital PRIMARY KEY (codigo_verificacion),
    CONSTRAINT fk_credencial_digital_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE,
    CONSTRAINT fk_credencial_digital_hito FOREIGN KEY (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado)
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) MATCH FULL ON UPDATE CASCADE,
    CONSTRAINT fk_credencial_digital_comercio FOREIGN KEY (rif_comercio)
        REFERENCES comercio (rif) ON UPDATE CASCADE,
    CONSTRAINT fk_credencial_digital_prestador FOREIGN KEY (id_prestador)
        REFERENCES prestador (id_prestador) ON UPDATE CASCADE,
    CONSTRAINT ck_credencial_digital_estado_pase CHECK (estado_pase IN ('emitido','canjeado','cancelado','vencido')),
    CONSTRAINT ck_credencial_digital_hito_o_comercio CHECK (
        (nombre_hito IS NOT NULL AND nombre_parroquia IS NOT NULL AND nombre_municipio IS NOT NULL AND nombre_estado IS NOT NULL AND rif_comercio IS NULL)
        OR
        (nombre_hito IS NULL AND nombre_parroquia IS NULL AND nombre_municipio IS NULL AND nombre_estado IS NULL AND rif_comercio IS NOT NULL)
    ),
    CONSTRAINT ck_credencial_digital_canje CHECK ((estado_pase = 'canjeado') = (fecha_hora_canje IS NOT NULL)),
    CONSTRAINT ck_credencial_digital_beneficiarios CHECK (cantidad_beneficiarios >= 1),
    CONSTRAINT ck_credencial_digital_monto CHECK (monto_abonado >= 0)
);


-- =====================================================================
-- §1.4. Dominio de incidencias, recorridos y evaluaciones
-- =====================================================================
CREATE TABLE incidencia (
    numero_reporte            INTEGER GENERATED BY DEFAULT AS IDENTITY NOT NULL,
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
        REFERENCES tramo_via (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo) MATCH FULL ON UPDATE CASCADE,
    CONSTRAINT ck_incidencia_tipo_incidencia CHECK (tipo_incidencia IN ('restauracion','falla_suministro','manifestacion','derrumbe','otro')),
    CONSTRAINT ck_incidencia_estado_reporte CHECK (estado_reporte IN ('preliminar','activo','resuelto','rechazado')),
    CONSTRAINT ck_incidencia_nivel_severidad CHECK (nivel_severidad IN ('bajo','medio','critico')),
    CONSTRAINT ck_incidencia_hito_o_tramo CHECK (
        (nombre_hito IS NOT NULL AND nombre_parroquia_hito IS NOT NULL AND nombre_municipio_hito IS NOT NULL AND nombre_estado_hito IS NOT NULL
         AND nombre_via IS NULL AND nombre_municipio_via IS NULL AND nombre_estado_via IS NULL AND nro_tramo IS NULL)
        OR
        (nombre_hito IS NULL AND nombre_parroquia_hito IS NULL AND nombre_municipio_hito IS NULL AND nombre_estado_hito IS NULL
         AND nombre_via IS NOT NULL AND nombre_municipio_via IS NOT NULL AND nombre_estado_via IS NOT NULL AND nro_tramo IS NOT NULL)
    ),
    CONSTRAINT ck_incidencia_estado_fechas CHECK (
        (estado_reporte = 'preliminar' AND rif_institucion_confirma IS NULL AND fecha_hora_confirmacion IS NULL AND rif_institucion_cierra IS NULL AND fecha_hora_cierre IS NULL)
        OR
        (estado_reporte = 'activo'    AND rif_institucion_confirma IS NOT NULL AND fecha_hora_confirmacion IS NOT NULL AND rif_institucion_cierra IS NULL AND fecha_hora_cierre IS NULL)
        OR
        (estado_reporte = 'resuelto'  AND rif_institucion_confirma IS NOT NULL AND fecha_hora_confirmacion IS NOT NULL AND rif_institucion_cierra IS NOT NULL AND fecha_hora_cierre IS NOT NULL)
        OR
        (estado_reporte = 'rechazado' AND rif_institucion_confirma IS NULL AND fecha_hora_confirmacion IS NULL AND rif_institucion_cierra IS NOT NULL AND fecha_hora_cierre IS NOT NULL)
    ),
    CONSTRAINT ck_incidencia_orden_fechas CHECK (
        (fecha_hora_confirmacion IS NULL OR fecha_hora_confirmacion >= fecha_hora_deteccion)
        AND (fecha_hora_cierre IS NULL OR fecha_hora_cierre >= COALESCE(fecha_hora_confirmacion, fecha_hora_deteccion))
    )
);

CREATE TABLE incidencia_prorroga (
    numero_reporte         INTEGER NOT NULL,
    nueva_fecha_resolucion DATE    NOT NULL,
    justificacion          TEXT    NOT NULL,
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
        REFERENCES ruta (nombre_ruta, nombre_municipio, nombre_estado) ON UPDATE CASCADE,
    CONSTRAINT ck_recorrido_fechas CHECK (fecha_hora_fin IS NULL OR fecha_hora_fin >= fecha_hora_inicio),
    CONSTRAINT ck_recorrido_completado CHECK (NOT completado OR fecha_hora_fin IS NOT NULL)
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
        REFERENCES hito (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) MATCH FULL ON UPDATE CASCADE,
    CONSTRAINT ck_evaluacion_rangos CHECK (calificacion BETWEEN 1 AND 5 AND indice_seguridad BETWEEN 1 AND 5),
    CONSTRAINT ck_evaluacion_ruta_o_hito CHECK (
        (nombre_ruta IS NOT NULL AND nombre_municipio_ruta IS NOT NULL AND nombre_estado_ruta IS NOT NULL
         AND nombre_hito IS NULL AND nombre_parroquia_hito IS NULL AND nombre_municipio_hito IS NULL AND nombre_estado_hito IS NULL)
        OR
        (nombre_ruta IS NULL AND nombre_municipio_ruta IS NULL AND nombre_estado_ruta IS NULL
         AND nombre_hito IS NOT NULL AND nombre_parroquia_hito IS NOT NULL AND nombre_municipio_hito IS NOT NULL AND nombre_estado_hito IS NOT NULL)
    )
);


-- =====================================================================
-- §1.5. Dominio de gamificación y billetera
-- =====================================================================
CREATE TABLE billetera (
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    saldo            NUMERIC(12,2) NOT NULL DEFAULT 0,
    CONSTRAINT pk_billetera PRIMARY KEY (tipo_documento, numero_documento),
    CONSTRAINT fk_billetera_visitante FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES visitante (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_billetera_saldo CHECK (saldo >= 0)
);

CREATE TABLE movimiento (
    nro_movimiento   INTEGER GENERATED BY DEFAULT AS IDENTITY NOT NULL,
    tipo_documento   VARCHAR(10) NOT NULL,
    numero_documento VARCHAR(20) NOT NULL,
    monto            NUMERIC(12,2) NOT NULL,
    tipo_movimiento  VARCHAR(15) NOT NULL,
    fecha_hora       TIMESTAMP   NOT NULL,
    CONSTRAINT pk_movimiento PRIMARY KEY (nro_movimiento),
    CONSTRAINT fk_movimiento_billetera FOREIGN KEY (tipo_documento, numero_documento)
        REFERENCES billetera (tipo_documento, numero_documento) ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT ck_movimiento_tipo_movimiento CHECK (tipo_movimiento IN ('recarga','pago','reembolso','premio')),
    CONSTRAINT ck_movimiento_monto CHECK (monto > 0)
);

CREATE TABLE nivel (
    nombre_nivel      VARCHAR(60) NOT NULL,
    puntos_requeridos INTEGER     NOT NULL,
    descripcion       TEXT,
    CONSTRAINT pk_nivel PRIMARY KEY (nombre_nivel),
    CONSTRAINT ck_nivel_puntos CHECK (puntos_requeridos >= 0)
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
-- §1.6. Tablas complementarias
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
        REFERENCES parada_transporte (cod_terminal) ON UPDATE CASCADE,
    CONSTRAINT ck_paso_ruta_modo_traslado CHECK (modo_traslado IN ('a_pie','bicicleta','transporte_publico','vehiculo_adaptado')),
    CONSTRAINT ck_paso_ruta_hito_o_parada CHECK (
        (nombre_hito IS NOT NULL AND nombre_parroquia_hito IS NOT NULL AND nombre_municipio_hito IS NOT NULL AND nombre_estado_hito IS NOT NULL AND cod_terminal IS NULL)
        OR
        (nombre_hito IS NULL AND nombre_parroquia_hito IS NULL AND nombre_municipio_hito IS NULL AND nombre_estado_hito IS NULL AND cod_terminal IS NOT NULL)
    ),
    CONSTRAINT ck_paso_ruta_orden CHECK (nro_orden >= 1),
    CONSTRAINT ck_paso_ruta_tiempo CHECK (tiempo_estimado_min >= 0)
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
-- §2. Triggers de validación (P1, P1b, P2, P3)
-- =====================================================================

-- §2.1. P1 — Validar que el subtipo coincida con cuenta.tipo_miembro
CREATE OR REPLACE FUNCTION fn_validar_subtipo_cuenta()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo_esperado VARCHAR(15) := TG_ARGV[0];
    v_tipo_real     VARCHAR(15);
BEGIN
    SELECT tipo_miembro INTO v_tipo_real FROM cuenta WHERE id_cuenta = NEW.id_cuenta;
    IF v_tipo_real IS NULL THEN
        RAISE EXCEPTION 'Cuenta % no existe', NEW.id_cuenta;
    END IF;
    IF v_tipo_real <> v_tipo_esperado THEN
        RAISE EXCEPTION 'Cuenta % es de tipo %, se esperaba % para la tabla %',
            NEW.id_cuenta, v_tipo_real, v_tipo_esperado, TG_TABLE_NAME;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_visitante_tipo_cuenta
    BEFORE INSERT OR UPDATE OF id_cuenta ON visitante
    FOR EACH ROW EXECUTE FUNCTION fn_validar_subtipo_cuenta('VISITANTE');

CREATE TRIGGER trg_guia_tipo_cuenta
    BEFORE INSERT OR UPDATE OF id_cuenta ON guia
    FOR EACH ROW EXECUTE FUNCTION fn_validar_subtipo_cuenta('GUIA');

CREATE TRIGGER trg_comercio_tipo_cuenta
    BEFORE INSERT OR UPDATE OF id_cuenta ON comercio
    FOR EACH ROW EXECUTE FUNCTION fn_validar_subtipo_cuenta('COMERCIO');

CREATE TRIGGER trg_institucion_tipo_cuenta
    BEFORE INSERT OR UPDATE OF id_cuenta ON institucion
    FOR EACH ROW EXECUTE FUNCTION fn_validar_subtipo_cuenta('INSTITUCION');

-- §2.2. P1b — Validar que el subtipo coincida con prestador.tipo_miembro
CREATE OR REPLACE FUNCTION fn_validar_subtipo_prestador()
RETURNS TRIGGER AS $$
DECLARE
    v_tipo_esperado VARCHAR(15) := TG_ARGV[0];
    v_tipo_real     VARCHAR(15);
BEGIN
    SELECT tipo_miembro INTO v_tipo_real FROM prestador WHERE id_prestador = NEW.id_prestador;
    IF v_tipo_real IS NULL THEN
        RAISE EXCEPTION 'Prestador % no existe', NEW.id_prestador;
    END IF;
    IF v_tipo_real <> v_tipo_esperado THEN
        RAISE EXCEPTION 'Prestador % es de tipo %, se esperaba % para la tabla %',
            NEW.id_prestador, v_tipo_real, v_tipo_esperado, TG_TABLE_NAME;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_guia_tipo_prestador
    BEFORE INSERT OR UPDATE OF id_prestador ON guia
    FOR EACH ROW EXECUTE FUNCTION fn_validar_subtipo_prestador('GUIA');

CREATE TRIGGER trg_comercio_tipo_prestador
    BEFORE INSERT OR UPDATE OF id_prestador ON comercio
    FOR EACH ROW EXECUTE FUNCTION fn_validar_subtipo_prestador('COMERCIO');

-- §2.3. P2 — Incidencia solo puede ser generada por VISITANTE, GUIA o INSTITUCION
CREATE OR REPLACE FUNCTION fn_validar_cuenta_genera_incidencia()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM visitante   WHERE id_cuenta = NEW.id_cuenta_genera
        UNION ALL
        SELECT 1 FROM guia        WHERE id_cuenta = NEW.id_cuenta_genera
        UNION ALL
        SELECT 1 FROM institucion WHERE id_cuenta = NEW.id_cuenta_genera
    ) THEN
        RAISE EXCEPTION 'Cuenta % no es un usuario reportante válido (visitante, guía o institución)', NEW.id_cuenta_genera;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_incidencia_cuenta_valida
    BEFORE INSERT OR UPDATE OF id_cuenta_genera ON incidencia
    FOR EACH ROW EXECUTE FUNCTION fn_validar_cuenta_genera_incidencia();

-- §2.4. P3 — R-H: incidencia generada por visitante/guía inicia en 'preliminar'
CREATE OR REPLACE FUNCTION fn_validar_incidencia_preliminar()
RETURNS TRIGGER AS $$
DECLARE
    v_es_regular BOOLEAN;
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM visitante WHERE id_cuenta = NEW.id_cuenta_genera
        UNION ALL
        SELECT 1 FROM guia      WHERE id_cuenta = NEW.id_cuenta_genera
    ) INTO v_es_regular;
    IF v_es_regular AND NEW.estado_reporte <> 'preliminar' THEN
        RAISE EXCEPTION 'Incidencia generada por visitante o guía debe iniciar en estado preliminar (recibido: %)', NEW.estado_reporte;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_incidencia_estado_preliminar
    BEFORE INSERT ON incidencia
    FOR EACH ROW EXECUTE FUNCTION fn_validar_incidencia_preliminar();

-- =====================================================================
-- §9. ÍNDICES DE APOYO PARA EL LISTADO FILTRADO DE HITOS (W-02)
--    Aceleran los filtros por territorio y por categoría del observatorio.
--    No alteran ninguna regla de negocio.
-- =====================================================================
CREATE INDEX IF NOT EXISTS idx_hito_territorio
    ON hito (nombre_estado, nombre_municipio, nombre_parroquia, nombre_hito);

CREATE INDEX IF NOT EXISTS idx_hito_categoria_por_categoria
    ON hito_categoria (nombre_categoria, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado);

-- =====================================================================
-- FIN DEL SCRIPT
-- =====================================================================
-- ============================================================================
-- procedures.sql
-- Procedimientos almacenados.
-- Aquí van: CREATE PROCEDURE ... (operaciones transaccionales reutilizables).
-- ============================================================================

-- =====================================================================
-- RutasVenezuela — Fase 3 — Procedimientos Almacenados
-- Requiere: DDL v5 (Fase 1) + Funciones/Triggers (Fase 2)
-- =====================================================================

-- Extensión necesaria para hashing bcrypt
CREATE EXTENSION IF NOT EXISTS pgcrypto;


-- =====================================================================
-- §0. DROP re-ejecutable
-- =====================================================================
DROP FUNCTION IF EXISTS sp_autenticar CASCADE;
DROP FUNCTION IF EXISTS sp_cambiar_contrasena CASCADE;
DROP FUNCTION IF EXISTS sp_visitante_registrar CASCADE;
DROP FUNCTION IF EXISTS sp_guia_registrar CASCADE;
DROP FUNCTION IF EXISTS sp_comercio_registrar CASCADE;
DROP FUNCTION IF EXISTS sp_institucion_registrar CASCADE;
DROP FUNCTION IF EXISTS sp_hito_crear CASCADE;
DROP FUNCTION IF EXISTS sp_hito_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_hito_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_categoria_hito_asignar CASCADE;
DROP FUNCTION IF EXISTS sp_categoria_hito_desasignar CASCADE;
DROP FUNCTION IF EXISTS sp_horario_visita_agregar CASCADE;
DROP FUNCTION IF EXISTS sp_horario_visita_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_anclaje_ra_crear CASCADE;
DROP FUNCTION IF EXISTS sp_anclaje_ra_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_parada_crear CASCADE;
DROP FUNCTION IF EXISTS sp_parada_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_parada_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_ruta_fija_crear CASCADE;
DROP FUNCTION IF EXISTS sp_ruta_fija_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_ruta_fija_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_ruta_dinamica_crear CASCADE;
DROP FUNCTION IF EXISTS sp_ruta_dinamica_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_ruta_dinamica_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_paso_ruta_agregar CASCADE;
DROP FUNCTION IF EXISTS sp_paso_ruta_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_paso_ruta_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_guia_adscribir_ruta CASCADE;
DROP FUNCTION IF EXISTS sp_guia_desadscribir_ruta CASCADE;
DROP FUNCTION IF EXISTS sp_experiencia_crear CASCADE;
DROP FUNCTION IF EXISTS sp_experiencia_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_experiencia_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_credencial_adquirir CASCADE;
DROP FUNCTION IF EXISTS sp_credencial_canjear CASCADE;
DROP FUNCTION IF EXISTS sp_credencial_cancelar CASCADE;
DROP FUNCTION IF EXISTS sp_credencial_vencer_expiradas CASCADE;
DROP FUNCTION IF EXISTS sp_recorrido_iniciar CASCADE;
DROP FUNCTION IF EXISTS sp_recorrido_finalizar CASCADE;
DROP FUNCTION IF EXISTS sp_visita_hito_registrar CASCADE;
DROP FUNCTION IF EXISTS sp_incidencia_reportar CASCADE;
DROP FUNCTION IF EXISTS sp_incidencia_confirmar CASCADE;
DROP FUNCTION IF EXISTS sp_incidencia_prorroga_registrar CASCADE;
DROP FUNCTION IF EXISTS sp_incidencia_cerrar CASCADE;
DROP FUNCTION IF EXISTS sp_incidencia_rechazar CASCADE;
DROP FUNCTION IF EXISTS sp_evaluacion_registrar CASCADE;
DROP FUNCTION IF EXISTS sp_billetera_movimiento_registrar CASCADE;
DROP FUNCTION IF EXISTS sp_visitante_acreditar_nivel CASCADE;
DROP FUNCTION IF EXISTS fn_hito_listar CASCADE;
DROP FUNCTION IF EXISTS fn_hito_listar_filtrado CASCADE;
DROP FUNCTION IF EXISTS fn_incidencia_listar CASCADE;
DROP FUNCTION IF EXISTS fn_incidencia_listar_filtrado CASCADE;
DROP FUNCTION IF EXISTS fn_ruta_listar CASCADE;
DROP FUNCTION IF EXISTS fn_credencial_listar CASCADE;
DROP FUNCTION IF EXISTS fn_evaluacion_listar CASCADE;
DROP FUNCTION IF EXISTS fn_experiencia_listar CASCADE;
DROP FUNCTION IF EXISTS sp_reporte_afluencia CASCADE;
DROP FUNCTION IF EXISTS sp_reporte_incidencias CASCADE;
DROP FUNCTION IF EXISTS sp_reporte_calidad CASCADE;
-- Autor: Azael Charco (Grupo 7) — DROPs de procedimientos y listados adicionales
DROP FUNCTION IF EXISTS sp_visitante_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_visitante_accesibilidad_agregar CASCADE;
DROP FUNCTION IF EXISTS sp_visitante_accesibilidad_eliminar CASCADE;
DROP FUNCTION IF EXISTS sp_institucion_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_anclaje_ra_actualizar CASCADE;
DROP FUNCTION IF EXISTS sp_parada_via_asignar CASCADE;
DROP FUNCTION IF EXISTS sp_parada_via_desasignar CASCADE;
DROP FUNCTION IF EXISTS sp_parada_hito_asignar CASCADE;
DROP FUNCTION IF EXISTS sp_parada_hito_desasignar CASCADE;
DROP FUNCTION IF EXISTS fn_parada_listar CASCADE;
DROP FUNCTION IF EXISTS fn_via_listar CASCADE;
DROP FUNCTION IF EXISTS fn_anclaje_ra_listar CASCADE;
DROP FUNCTION IF EXISTS fn_visitante_listar CASCADE;
DROP FUNCTION IF EXISTS fn_institucion_listar CASCADE;


-- =====================================================================
-- §1. SEGURIDAD Y AUTENTICACIÓN
-- =====================================================================

-- ---------------------------------------------------------------------
-- §1.1. Autenticar con identificador (cédula/RTN/RIF) + contraseña
--       Devuelve id_cuenta, tipo_miembro y datos básicos.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_autenticar(
    p_identificador VARCHAR,
    p_contrasena    VARCHAR
) RETURNS TABLE(
    id_cuenta     INT,
    tipo_miembro  VARCHAR,
    nombre_visible VARCHAR
) AS $$
DECLARE
    v_id_cuenta INT;
BEGIN
    -- Buscar la cuenta por cualquiera de los identificadores posibles
    SELECT c.id_cuenta INTO v_id_cuenta
    FROM cuenta c
    LEFT JOIN visitante   v  ON v.id_cuenta  = c.id_cuenta
    LEFT JOIN guia        g  ON g.id_cuenta  = c.id_cuenta
    LEFT JOIN comercio    co ON co.id_cuenta = c.id_cuenta
    LEFT JOIN institucion i  ON i.id_cuenta  = c.id_cuenta
    WHERE v.numero_documento   = p_identificador
       OR g.nro_rtn            = p_identificador
       OR co.rif               = p_identificador
       OR i.rif_institucional  = p_identificador
    LIMIT 1;

    IF v_id_cuenta IS NULL THEN
        RAISE EXCEPTION 'Credenciales inválidas';
    END IF;

    -- Verificar contraseña con bcrypt
    IF NOT EXISTS (
        SELECT 1 FROM cuenta c2
        WHERE c2.id_cuenta = v_id_cuenta
          AND c2.contrasena = crypt(p_contrasena, c2.contrasena)
    ) THEN
        RAISE EXCEPTION 'Credenciales inválidas';
    END IF;

    RETURN QUERY
    SELECT
        c.id_cuenta,
        c.tipo_miembro,
        COALESCE(
            (SELECT v.nombres || ' ' || v.apellidos FROM visitante v WHERE v.id_cuenta = c.id_cuenta),
            (SELECT g.nro_rtn FROM guia g WHERE g.id_cuenta = c.id_cuenta),
            (SELECT co.razon_social FROM comercio co WHERE co.id_cuenta = c.id_cuenta),
            (SELECT i.denominacion_oficial FROM institucion i WHERE i.id_cuenta = c.id_cuenta)
        )::VARCHAR AS nombre_visible
    FROM cuenta c
    WHERE c.id_cuenta = v_id_cuenta;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- ---------------------------------------------------------------------
-- §1.2. Cambiar contraseña verificando la actual (RF-CRUD-21)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_cambiar_contrasena(
    p_id_cuenta     INT,
    p_contrasena_actual VARCHAR,
    p_contrasena_nueva  VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    IF p_contrasena_nueva IS NULL OR length(p_contrasena_nueva) < 8 THEN
        RAISE EXCEPTION 'La nueva contraseña debe tener al menos 8 caracteres';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM cuenta
        WHERE id_cuenta = p_id_cuenta
          AND contrasena = crypt(p_contrasena_actual, contrasena)
    ) THEN
        RAISE EXCEPTION 'Contraseña actual incorrecta';
    END IF;

    UPDATE cuenta
       SET contrasena = crypt(p_contrasena_nueva, gen_salt('bf'))
     WHERE id_cuenta = p_id_cuenta;

    RETURN TRUE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;


-- =====================================================================
-- §2. REGISTRO ATÓMICO DE ACTORES (cuenta + subtipo en una sola tx)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §2.1. Registrar visitante (RF-CRUD-22)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_visitante_registrar(
    p_tipo_documento     VARCHAR,
    p_numero_documento   VARCHAR,
    p_nombres            VARCHAR,
    p_apellidos          VARCHAR,
    p_pais_origen        VARCHAR,
    p_idioma_nativo      VARCHAR,
    p_telefono_emergencia VARCHAR,
    p_grupo_sanguineo    VARCHAR,
    p_contrasena         VARCHAR
) RETURNS INT AS $$
DECLARE
    v_id_cuenta INT;
BEGIN
    INSERT INTO cuenta (contrasena, tipo_miembro)
    VALUES (crypt(p_contrasena, gen_salt('bf')), 'VISITANTE')
    RETURNING id_cuenta INTO v_id_cuenta;

    INSERT INTO visitante (
        tipo_documento, numero_documento, nombres, apellidos,
        pais_origen, idioma_nativo, telefono_emergencia, grupo_sanguineo,
        id_cuenta
    ) VALUES (
        p_tipo_documento, p_numero_documento, p_nombres, p_apellidos,
        p_pais_origen, p_idioma_nativo, p_telefono_emergencia, p_grupo_sanguineo,
        v_id_cuenta
    );

    RETURN v_id_cuenta;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §2.2. Registrar guía (RF-CRUD-23)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_guia_registrar(
    p_nro_rtn              VARCHAR,
    p_codigo_licencia      VARCHAR,
    p_acreditacion_oficial VARCHAR,
    p_anios_trayectoria    INT,
    p_tarifa_horaria       NUMERIC,
    p_zona_geografica      VARCHAR,
    p_contrasena           VARCHAR
) RETURNS INT AS $$
DECLARE
    v_id_cuenta    INT;
    v_id_prestador INT;
BEGIN
    INSERT INTO cuenta (contrasena, tipo_miembro)
    VALUES (crypt(p_contrasena, gen_salt('bf')), 'GUIA')
    RETURNING id_cuenta INTO v_id_cuenta;

    INSERT INTO prestador (tipo_miembro) VALUES ('GUIA')
    RETURNING id_prestador INTO v_id_prestador;

    INSERT INTO guia (
        nro_rtn, codigo_licencia, acreditacion_oficial,
        anios_trayectoria, tarifa_horaria, zona_geografica_asignada,
        id_cuenta, id_prestador
    ) VALUES (
        p_nro_rtn, p_codigo_licencia, p_acreditacion_oficial,
        p_anios_trayectoria, p_tarifa_horaria, p_zona_geografica,
        v_id_cuenta, v_id_prestador
    );

    RETURN v_id_cuenta;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §2.3. Registrar comercio (RF-CRUD-24)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_comercio_registrar(
    p_rif                   VARCHAR,
    p_razon_social          VARCHAR,
    p_categoria_comercial   VARCHAR,
    p_aforo                 INT,
    p_nro_permiso_sanitario VARCHAR,
    p_cuenta_bancaria       VARCHAR,
    p_latitud               NUMERIC,
    p_longitud              NUMERIC,
    p_elevacion             NUMERIC,
    p_nombre_parroquia      VARCHAR,
    p_nombre_municipio      VARCHAR,
    p_nombre_estado         VARCHAR,
    p_contrasena            VARCHAR
) RETURNS INT AS $$
DECLARE
    v_id_cuenta    INT;
    v_id_prestador INT;
BEGIN
    INSERT INTO cuenta (contrasena, tipo_miembro)
    VALUES (crypt(p_contrasena, gen_salt('bf')), 'COMERCIO')
    RETURNING id_cuenta INTO v_id_cuenta;

    INSERT INTO prestador (tipo_miembro) VALUES ('COMERCIO')
    RETURNING id_prestador INTO v_id_prestador;

    INSERT INTO comercio (
        rif, razon_social, categoria_comercial, aforo,
        nro_permiso_sanitario, cuenta_bancaria,
        latitud, longitud, elevacion,
        nombre_parroquia, nombre_municipio, nombre_estado,
        id_cuenta, id_prestador
    ) VALUES (
        p_rif, p_razon_social, p_categoria_comercial, p_aforo,
        p_nro_permiso_sanitario, p_cuenta_bancaria,
        p_latitud, p_longitud, p_elevacion,
        p_nombre_parroquia, p_nombre_municipio, p_nombre_estado,
        v_id_cuenta, v_id_prestador
    );

    RETURN v_id_cuenta;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §2.4. Registrar institución (RF-CRUD-25)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_institucion_registrar(
    p_rif_institucional    VARCHAR,
    p_denominacion_oficial VARCHAR,
    p_nivel_territorial    VARCHAR,
    p_funcionario_enlace   VARCHAR,
    p_decreto_adscripcion  VARCHAR,
    p_contrasena           VARCHAR
) RETURNS INT AS $$
DECLARE
    v_id_cuenta INT;
BEGIN
    INSERT INTO cuenta (contrasena, tipo_miembro)
    VALUES (crypt(p_contrasena, gen_salt('bf')), 'INSTITUCION')
    RETURNING id_cuenta INTO v_id_cuenta;

    INSERT INTO institucion (
        rif_institucional, denominacion_oficial, nivel_territorial,
        funcionario_enlace, decreto_adscripcion, id_cuenta
    ) VALUES (
        p_rif_institucional, p_denominacion_oficial, p_nivel_territorial,
        p_funcionario_enlace, p_decreto_adscripcion, v_id_cuenta
    );

    RETURN v_id_cuenta;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §2.5. Actualizar perfil de visitante (RF-CRUD-22)
--       Autor: Azael Charco (Grupo 7)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_visitante_actualizar(
    p_tipo_documento      VARCHAR,
    p_numero_documento    VARCHAR,
    p_nombres             VARCHAR,
    p_apellidos           VARCHAR,
    p_pais_origen         VARCHAR,
    p_idioma_nativo       VARCHAR,
    p_telefono_emergencia VARCHAR,
    p_grupo_sanguineo     VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE visitante
       SET nombres             = p_nombres,
           apellidos           = p_apellidos,
           pais_origen         = p_pais_origen,
           idioma_nativo       = p_idioma_nativo,
           telefono_emergencia = p_telefono_emergencia,
           grupo_sanguineo     = p_grupo_sanguineo
     WHERE tipo_documento   = p_tipo_documento
       AND numero_documento = p_numero_documento;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Visitante %-% no encontrado', p_tipo_documento, p_numero_documento;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §2.6. Gestionar necesidades de accesibilidad del visitante (RF-CRUD-22)
--       Autor: Azael Charco (Grupo 7)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_visitante_accesibilidad_agregar(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR,
    p_necesidad        VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO visitante_accesibilidad (
        tipo_documento, numero_documento, necesidad_accesibilidad
    ) VALUES (
        p_tipo_documento, p_numero_documento, p_necesidad
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_visitante_accesibilidad_eliminar(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR,
    p_necesidad        VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM visitante_accesibilidad
     WHERE tipo_documento          = p_tipo_documento
       AND numero_documento        = p_numero_documento
       AND necesidad_accesibilidad = p_necesidad;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Especificación de accesibilidad no encontrada';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §2.7. Actualizar ficha institucional (RF-CRUD-25)
--       Autor: Azael Charco (Grupo 7)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_institucion_actualizar(
    p_rif_institucional    VARCHAR,
    p_denominacion_oficial VARCHAR,
    p_nivel_territorial    VARCHAR,
    p_funcionario_enlace   VARCHAR,
    p_decreto_adscripcion  VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE institucion
       SET denominacion_oficial = p_denominacion_oficial,
           nivel_territorial    = p_nivel_territorial,
           funcionario_enlace   = p_funcionario_enlace,
           decreto_adscripcion  = p_decreto_adscripcion
     WHERE rif_institucional = p_rif_institucional;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Institución % no encontrada', p_rif_institucional;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §3. CRUD DE HITOS Y CATÁLOGO
-- =====================================================================

-- ---------------------------------------------------------------------
-- §3.1. Crear hito (RF-CRUD-01, 02). Si libre_acceso=FALSE, el caller
--       debe agregar horarios en la misma transacción.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_hito_crear(
    p_nombre_hito        VARCHAR,
    p_nombre_parroquia   VARCHAR,
    p_nombre_municipio   VARCHAR,
    p_nombre_estado      VARCHAR,
    p_descripcion        TEXT,
    p_estado_operativo   VARCHAR,
    p_libre_acceso       BOOLEAN,
    p_estado_conservacion VARCHAR,
    p_latitud            NUMERIC,
    p_longitud           NUMERIC,
    p_elevacion          NUMERIC
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO hito (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        descripcion, estado_operativo, libre_acceso, estado_conservacion,
        latitud, longitud, elevacion
    ) VALUES (
        p_nombre_hito, p_nombre_parroquia, p_nombre_municipio, p_nombre_estado,
        p_descripcion, p_estado_operativo, p_libre_acceso, p_estado_conservacion,
        p_latitud, p_longitud, p_elevacion
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §3.2. Actualizar hito
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_hito_actualizar(
    p_nombre_hito        VARCHAR,
    p_nombre_parroquia   VARCHAR,
    p_nombre_municipio   VARCHAR,
    p_nombre_estado      VARCHAR,
    p_descripcion        TEXT,
    p_estado_operativo   VARCHAR,
    p_libre_acceso       BOOLEAN,
    p_estado_conservacion VARCHAR,
    p_latitud            NUMERIC,
    p_longitud           NUMERIC,
    p_elevacion          NUMERIC
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE hito
       SET descripcion        = p_descripcion,
           estado_operativo   = p_estado_operativo,
           libre_acceso       = p_libre_acceso,
           estado_conservacion = p_estado_conservacion,
           latitud            = p_latitud,
           longitud           = p_longitud,
           elevacion          = p_elevacion
     WHERE nombre_hito      = p_nombre_hito
       AND nombre_parroquia = p_nombre_parroquia
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Hito % no encontrado', p_nombre_hito;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §3.3. Eliminar hito
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_hito_eliminar(
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM hito
     WHERE nombre_hito      = p_nombre_hito
       AND nombre_parroquia = p_nombre_parroquia
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Hito % no encontrado', p_nombre_hito;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §3.4. Asignar / desasignar categoría (RF-CRUD-04)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_categoria_hito_asignar(
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_nombre_categoria VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO hito_categoria (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_categoria
    ) VALUES (
        p_nombre_hito, p_nombre_parroquia, p_nombre_municipio, p_nombre_estado, p_nombre_categoria
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_categoria_hito_desasignar(
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_nombre_categoria VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM hito_categoria
     WHERE nombre_hito      = p_nombre_hito
       AND nombre_parroquia = p_nombre_parroquia
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado
       AND nombre_categoria = p_nombre_categoria;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Relación hito-categoría no encontrada';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §3.5. Horarios de visita (RF-CRUD-03)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_horario_visita_agregar(
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_dia_semana       VARCHAR,
    p_hora_apertura    TIME,
    p_hora_cierre      TIME
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO horario_visita (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        dia_semana, hora_apertura, hora_cierre
    ) VALUES (
        p_nombre_hito, p_nombre_parroquia, p_nombre_municipio, p_nombre_estado,
        p_dia_semana, p_hora_apertura, p_hora_cierre
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_horario_visita_eliminar(
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_dia_semana       VARCHAR,
    p_hora_apertura    TIME
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM horario_visita
     WHERE nombre_hito      = p_nombre_hito
       AND nombre_parroquia = p_nombre_parroquia
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado
       AND dia_semana       = p_dia_semana
       AND hora_apertura    = p_hora_apertura;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Horario no encontrado';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §3.6. Anclajes RA (RF-CRUD-05)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_anclaje_ra_crear(
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_nro_anclaje      INT,
    p_latitud          NUMERIC,
    p_longitud         NUMERIC,
    p_altitud          NUMERIC,
    p_azimut           NUMERIC,
    p_inclinacion      NUMERIC,
    p_rotacion         NUMERIC,
    p_id_recurso_3d    VARCHAR,
    p_radio_activacion NUMERIC,
    p_escala           NUMERIC
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO anclaje_ra (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        nro_anclaje, latitud, longitud, altitud,
        azimut, inclinacion, rotacion,
        id_recurso_3d, radio_activacion_m, escala
    ) VALUES (
        p_nombre_hito, p_nombre_parroquia, p_nombre_municipio, p_nombre_estado,
        p_nro_anclaje, p_latitud, p_longitud, p_altitud,
        p_azimut, p_inclinacion, p_rotacion,
        p_id_recurso_3d, p_radio_activacion, p_escala
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_anclaje_ra_eliminar(
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_nro_anclaje      INT
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM anclaje_ra
     WHERE nombre_hito      = p_nombre_hito
       AND nombre_parroquia = p_nombre_parroquia
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado
       AND nro_anclaje      = p_nro_anclaje;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Anclaje no encontrado';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- Actualización de anclaje RA (RF-CRUD-05) — Autor: Azael Charco (Grupo 7)
CREATE OR REPLACE FUNCTION sp_anclaje_ra_actualizar(
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_nro_anclaje      INT,
    p_latitud          NUMERIC,
    p_longitud         NUMERIC,
    p_altitud          NUMERIC,
    p_azimut           NUMERIC,
    p_inclinacion      NUMERIC,
    p_rotacion         NUMERIC,
    p_id_recurso_3d    VARCHAR,
    p_radio_activacion NUMERIC,
    p_escala           NUMERIC
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE anclaje_ra
       SET latitud            = p_latitud,
           longitud           = p_longitud,
           altitud            = p_altitud,
           azimut             = p_azimut,
           inclinacion        = p_inclinacion,
           rotacion           = p_rotacion,
           id_recurso_3d      = p_id_recurso_3d,
           radio_activacion_m = p_radio_activacion,
           escala             = p_escala
     WHERE nombre_hito      = p_nombre_hito
       AND nombre_parroquia = p_nombre_parroquia
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado
       AND nro_anclaje      = p_nro_anclaje;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Anclaje RA #% no encontrado para el hito %', p_nro_anclaje, p_nombre_hito;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §3.7. Paradas de Transporte y Equipamiento (RF-CRUD-06, RF-CRUD-07)
--       Autor: Azael Charco (Grupo 7)
--       Nota: si estado_disponibilidad = 'activa', asociar al menos una
--       vía habilitada vía sp_parada_via_asignar en la misma transacción.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_parada_crear(
    p_cod_terminal               VARCHAR,
    p_nombre                     VARCHAR,
    p_modalidad                  VARCHAR,
    p_tarifa_basica              NUMERIC,
    p_nivel_accesibilidad        VARCHAR,
    p_estado_disponibilidad      VARCHAR,
    p_frecuencia_paso_min        INT,
    p_aforo_maximo               INT,
    p_latitud                    NUMERIC,
    p_longitud                   NUMERIC,
    p_elevacion                  NUMERIC,
    p_hora_apertura              TIME,
    p_hora_cierre                TIME,
    p_tiene_techo                BOOLEAN DEFAULT FALSE,
    p_tiene_iluminacion          BOOLEAN DEFAULT FALSE,
    p_tiene_taquilla             BOOLEAN DEFAULT FALSE,
    p_tiene_vigilancia           BOOLEAN DEFAULT FALSE,
    p_tiene_estacionamiento      BOOLEAN DEFAULT FALSE,
    p_tiene_resguardo_bicicletas BOOLEAN DEFAULT FALSE
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO parada_transporte (
        cod_terminal, nombre, modalidad, tarifa_basica,
        nivel_accesibilidad, estado_disponibilidad,
        frecuencia_paso_min, aforo_maximo,
        latitud, longitud, elevacion,
        hora_apertura, hora_cierre,
        tiene_techo, tiene_iluminacion, tiene_taquilla,
        tiene_vigilancia, tiene_estacionamiento, tiene_resguardo_bicicletas
    ) VALUES (
        p_cod_terminal, p_nombre, p_modalidad, p_tarifa_basica,
        p_nivel_accesibilidad, p_estado_disponibilidad,
        p_frecuencia_paso_min, p_aforo_maximo,
        p_latitud, p_longitud, p_elevacion,
        p_hora_apertura, p_hora_cierre,
        p_tiene_techo, p_tiene_iluminacion, p_tiene_taquilla,
        p_tiene_vigilancia, p_tiene_estacionamiento, p_tiene_resguardo_bicicletas
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_parada_actualizar(
    p_cod_terminal               VARCHAR,
    p_nombre                     VARCHAR,
    p_modalidad                  VARCHAR,
    p_tarifa_basica              NUMERIC,
    p_nivel_accesibilidad        VARCHAR,
    p_estado_disponibilidad      VARCHAR,
    p_frecuencia_paso_min        INT,
    p_aforo_maximo               INT,
    p_latitud                    NUMERIC,
    p_longitud                   NUMERIC,
    p_elevacion                  NUMERIC,
    p_hora_apertura              TIME,
    p_hora_cierre                TIME,
    p_tiene_techo                BOOLEAN,
    p_tiene_iluminacion          BOOLEAN,
    p_tiene_taquilla             BOOLEAN,
    p_tiene_vigilancia           BOOLEAN,
    p_tiene_estacionamiento      BOOLEAN,
    p_tiene_resguardo_bicicletas BOOLEAN
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE parada_transporte
       SET nombre                     = p_nombre,
           modalidad                  = p_modalidad,
           tarifa_basica              = p_tarifa_basica,
           nivel_accesibilidad        = p_nivel_accesibilidad,
           estado_disponibilidad      = p_estado_disponibilidad,
           frecuencia_paso_min        = p_frecuencia_paso_min,
           aforo_maximo               = p_aforo_maximo,
           latitud                    = p_latitud,
           longitud                   = p_longitud,
           elevacion                  = p_elevacion,
           hora_apertura              = p_hora_apertura,
           hora_cierre                = p_hora_cierre,
           tiene_techo                = p_tiene_techo,
           tiene_iluminacion          = p_tiene_iluminacion,
           tiene_taquilla             = p_tiene_taquilla,
           tiene_vigilancia           = p_tiene_vigilancia,
           tiene_estacionamiento      = p_tiene_estacionamiento,
           tiene_resguardo_bicicletas = p_tiene_resguardo_bicicletas
     WHERE cod_terminal = p_cod_terminal;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Parada de transporte % no encontrada', p_cod_terminal;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_parada_eliminar(
    p_cod_terminal VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM parada_transporte
     WHERE cod_terminal = p_cod_terminal;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Parada de transporte % no encontrada', p_cod_terminal;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_parada_via_asignar(
    p_cod_terminal     VARCHAR,
    p_nombre_via       VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO parada_via (
        cod_terminal, nombre_via, nombre_municipio, nombre_estado
    ) VALUES (
        p_cod_terminal, p_nombre_via, p_nombre_municipio, p_nombre_estado
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_parada_via_desasignar(
    p_cod_terminal     VARCHAR,
    p_nombre_via       VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM parada_via
     WHERE cod_terminal     = p_cod_terminal
       AND nombre_via       = p_nombre_via
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Relación parada-vía no encontrada';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_parada_hito_asignar(
    p_cod_terminal     VARCHAR,
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO parada_hito (
        cod_terminal, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado
    ) VALUES (
        p_cod_terminal, p_nombre_hito, p_nombre_parroquia, p_nombre_municipio, p_nombre_estado
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_parada_hito_desasignar(
    p_cod_terminal     VARCHAR,
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM parada_hito
     WHERE cod_terminal     = p_cod_terminal
       AND nombre_hito      = p_nombre_hito
       AND nombre_parroquia = p_nombre_parroquia
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Relación parada-hito no encontrada';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §4. CRUD DE RUTAS Y VÍAS
-- =====================================================================

-- ---------------------------------------------------------------------
-- §4.1. Crear ruta fija (RF-CRUD-08)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_ruta_fija_crear(
    p_nombre_ruta        VARCHAR,
    p_nombre_municipio   VARCHAR,
    p_nombre_estado      VARCHAR,
    p_descripcion        TEXT,
    p_mejor_horario      TIME,
    p_nivel_dificultad   VARCHAR,
    p_rif_institucion    VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado,
                      descripcion, mejor_horario_inicio, nivel_dificultad)
    VALUES (p_nombre_ruta, p_nombre_municipio, p_nombre_estado,
            p_descripcion, p_mejor_horario, p_nivel_dificultad);

    INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado,
                           rif_institucion_curadora)
    VALUES (p_nombre_ruta, p_nombre_municipio, p_nombre_estado, p_rif_institucion);
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_ruta_fija_actualizar(
    p_nombre_ruta        VARCHAR,
    p_nombre_municipio   VARCHAR,
    p_nombre_estado      VARCHAR,
    p_descripcion        TEXT,
    p_mejor_horario      TIME,
    p_nivel_dificultad   VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE ruta
       SET descripcion         = p_descripcion,
           mejor_horario_inicio = p_mejor_horario,
           nivel_dificultad    = p_nivel_dificultad
     WHERE nombre_ruta      = p_nombre_ruta
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ruta % no encontrada', p_nombre_ruta;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_ruta_fija_eliminar(
    p_nombre_ruta      VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM ruta
     WHERE nombre_ruta      = p_nombre_ruta
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ruta % no encontrada', p_nombre_ruta;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §4.2. Crear ruta dinámica (RF-CRUD-09)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_ruta_dinamica_crear(
    p_nombre_ruta        VARCHAR,
    p_nombre_municipio   VARCHAR,
    p_nombre_estado      VARCHAR,
    p_descripcion        TEXT,
    p_mejor_horario      TIME,
    p_nivel_dificultad   VARCHAR,
    p_tipo_documento     VARCHAR,
    p_numero_documento   VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado,
                      descripcion, mejor_horario_inicio, nivel_dificultad)
    VALUES (p_nombre_ruta, p_nombre_municipio, p_nombre_estado,
            p_descripcion, p_mejor_horario, p_nivel_dificultad);

    INSERT INTO ruta_dinamica (nombre_ruta, nombre_municipio, nombre_estado,
                               fecha_creacion, tipo_documento, numero_documento)
    VALUES (p_nombre_ruta, p_nombre_municipio, p_nombre_estado,
            CURRENT_TIMESTAMP, p_tipo_documento, p_numero_documento);
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_ruta_dinamica_actualizar(
    p_nombre_ruta        VARCHAR,
    p_nombre_municipio   VARCHAR,
    p_nombre_estado      VARCHAR,
    p_descripcion        TEXT,
    p_mejor_horario      TIME,
    p_nivel_dificultad   VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    -- Solo se puede actualizar la ruta dinámica (no la fija)
    IF EXISTS (SELECT 1 FROM ruta_fija
               WHERE nombre_ruta = p_nombre_ruta
                 AND nombre_municipio = p_nombre_municipio
                 AND nombre_estado = p_nombre_estado) THEN
        RAISE EXCEPTION 'No se puede modificar una ruta fija con este procedimiento';
    END IF;

    UPDATE ruta
       SET descripcion         = p_descripcion,
           mejor_horario_inicio = p_mejor_horario,
           nivel_dificultad    = p_nivel_dificultad
     WHERE nombre_ruta      = p_nombre_ruta
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ruta % no encontrada', p_nombre_ruta;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_ruta_dinamica_eliminar(
    p_nombre_ruta      VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ruta_dinamica
        WHERE nombre_ruta = p_nombre_ruta
          AND nombre_municipio = p_nombre_municipio
          AND nombre_estado = p_nombre_estado
          AND tipo_documento = p_tipo_documento
          AND numero_documento = p_numero_documento
    ) THEN
        RAISE EXCEPTION 'Ruta dinámica no encontrada o no pertenece al autor';
    END IF;

    DELETE FROM ruta
     WHERE nombre_ruta = p_nombre_ruta
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado = p_nombre_estado;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §4.3. Pasos de la ruta (RF-CRUD-10) — XOR hito/parada
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_paso_ruta_agregar(
    p_nombre_ruta         VARCHAR,
    p_nombre_municipio    VARCHAR,
    p_nombre_estado       VARCHAR,
    p_nro_orden           INT,
    p_modo_traslado       VARCHAR,
    p_tiempo_estimado     INT,
    p_nombre_hito         VARCHAR DEFAULT NULL,
    p_parroquia_hito      VARCHAR DEFAULT NULL,
    p_municipio_hito      VARCHAR DEFAULT NULL,
    p_estado_hito         VARCHAR DEFAULT NULL,
    p_cod_terminal        VARCHAR DEFAULT NULL
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO paso_ruta (
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
        nro_orden, modo_traslado, tiempo_estimado_min,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
        cod_terminal
    ) VALUES (
        p_nombre_ruta, p_nombre_municipio, p_nombre_estado,
        p_nro_orden, p_modo_traslado, p_tiempo_estimado,
        p_nombre_hito, p_parroquia_hito, p_municipio_hito, p_estado_hito,
        p_cod_terminal
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_paso_ruta_actualizar(
    p_nombre_ruta         VARCHAR,
    p_nombre_municipio    VARCHAR,
    p_nombre_estado       VARCHAR,
    p_nro_orden           INT,
    p_modo_traslado       VARCHAR,
    p_tiempo_estimado     INT
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE paso_ruta
       SET modo_traslado       = p_modo_traslado,
           tiempo_estimado_min = p_tiempo_estimado
     WHERE nombre_ruta           = p_nombre_ruta
       AND nombre_municipio_ruta = p_nombre_municipio
       AND nombre_estado_ruta    = p_nombre_estado
       AND nro_orden             = p_nro_orden;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Paso % de la ruta % no encontrado', p_nro_orden, p_nombre_ruta;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_paso_ruta_eliminar(
    p_nombre_ruta      VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_nro_orden        INT
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM paso_ruta
     WHERE nombre_ruta           = p_nombre_ruta
       AND nombre_municipio_ruta = p_nombre_municipio
       AND nombre_estado_ruta    = p_nombre_estado
       AND nro_orden             = p_nro_orden;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Paso % no encontrado', p_nro_orden;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §4.4. Adscripción de guías (RF-CRUD-12)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_guia_adscribir_ruta(
    p_nro_rtn         VARCHAR,
    p_codigo_licencia VARCHAR,
    p_nombre_ruta     VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado   VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO guia_ruta (nro_rtn, codigo_licencia, nombre_ruta,
                          nombre_municipio, nombre_estado)
    VALUES (p_nro_rtn, p_codigo_licencia, p_nombre_ruta,
            p_nombre_municipio, p_nombre_estado);
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_guia_desadscribir_ruta(
    p_nro_rtn         VARCHAR,
    p_codigo_licencia VARCHAR,
    p_nombre_ruta     VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado   VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM guia_ruta
     WHERE nro_rtn          = p_nro_rtn
       AND codigo_licencia  = p_codigo_licencia
       AND nombre_ruta      = p_nombre_ruta
       AND nombre_municipio = p_nombre_municipio
       AND nombre_estado    = p_nombre_estado;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Adscripción no encontrada';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §5. EXPERIENCIAS PROMOCIONALES (RF-CRUD-17, 18)
-- =====================================================================

CREATE OR REPLACE FUNCTION sp_experiencia_crear(
    p_titulo             VARCHAR,
    p_fecha_activacion   DATE,
    p_descripcion        TEXT,
    p_precio_total       NUMERIC,
    p_cupo_maximo        INT,
    p_porcentaje_descuento NUMERIC,
    p_fecha_vencimiento  DATE,
    p_codigo_promocional VARCHAR,
    p_rif_comercio       VARCHAR,
    p_nro_rtn_guia       VARCHAR,
    p_codigo_licencia    VARCHAR,
    p_nombre_ruta        VARCHAR,
    p_nombre_municipio   VARCHAR,
    p_nombre_estado      VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    INSERT INTO experiencia_promocional (
        titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
        porcentaje_descuento, fecha_vencimiento, codigo_promocional,
        rif_comercio, nro_rtn_guia, codigo_licencia_guia,
        nombre_ruta, nombre_municipio, nombre_estado
    ) VALUES (
        p_titulo, p_fecha_activacion, p_descripcion, p_precio_total, p_cupo_maximo,
        p_porcentaje_descuento, p_fecha_vencimiento, p_codigo_promocional,
        p_rif_comercio, p_nro_rtn_guia, p_codigo_licencia,
        p_nombre_ruta, p_nombre_municipio, p_nombre_estado
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_experiencia_actualizar(
    p_titulo             VARCHAR,
    p_fecha_activacion   DATE,
    p_descripcion        TEXT,
    p_precio_total       NUMERIC,
    p_cupo_maximo        INT,
    p_porcentaje_descuento NUMERIC,
    p_fecha_vencimiento  DATE
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE experiencia_promocional
       SET descripcion          = p_descripcion,
           precio_total         = p_precio_total,
           cupo_maximo          = p_cupo_maximo,
           porcentaje_descuento = p_porcentaje_descuento,
           fecha_vencimiento    = p_fecha_vencimiento
     WHERE titulo           = p_titulo
       AND fecha_activacion = p_fecha_activacion;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Experiencia no encontrada';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION sp_experiencia_eliminar(
    p_titulo           VARCHAR,
    p_fecha_activacion DATE
) RETURNS BOOLEAN AS $$
BEGIN
    DELETE FROM experiencia_promocional
     WHERE titulo = p_titulo AND fecha_activacion = p_fecha_activacion;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Experiencia no encontrada';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §6. CREDENCIALES DIGITALES (RF-CRUD-19, 20)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §6.1. Adquirir credencial. Genera código único.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_credencial_adquirir(
    p_tipo_documento    VARCHAR,
    p_numero_documento  VARCHAR,
    p_fecha_hora_visita TIMESTAMP,
    p_monto             NUMERIC,
    p_beneficiarios     INT,
    p_id_prestador      INT,
    p_nombre_hito       VARCHAR DEFAULT NULL,
    p_nombre_parroquia  VARCHAR DEFAULT NULL,
    p_nombre_municipio  VARCHAR DEFAULT NULL,
    p_nombre_estado     VARCHAR DEFAULT NULL,
    p_rif_comercio      VARCHAR DEFAULT NULL
) RETURNS VARCHAR AS $$
DECLARE
    v_codigo VARCHAR(30);
BEGIN
    v_codigo := 'CRED-' || UPPER(SUBSTR(
        MD5(random()::text || clock_timestamp()::text || p_numero_documento),
        1, 12));

    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_visita, monto_abonado,
        cantidad_beneficiarios, estado_pase,
        tipo_documento, numero_documento,
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        rif_comercio, id_prestador
    ) VALUES (
        v_codigo, p_fecha_hora_visita, p_monto,
        p_beneficiarios, 'emitido',
        p_tipo_documento, p_numero_documento,
        p_nombre_hito, p_nombre_parroquia, p_nombre_municipio, p_nombre_estado,
        p_rif_comercio, p_id_prestador
    );

    RETURN v_codigo;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §6.2. Canjear credencial (RF-CRUD-20). El trigger valida el horario.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_credencial_canjear(
    p_codigo_verificacion VARCHAR,
    p_id_prestador_validador INT
) RETURNS TIMESTAMP AS $$
DECLARE
    v_estado     VARCHAR(15);
    v_momento    TIMESTAMP := CURRENT_TIMESTAMP;
BEGIN
    -- Lock pesimista
    SELECT estado_pase INTO v_estado
    FROM credencial_digital
    WHERE codigo_verificacion = p_codigo_verificacion
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Credencial % no encontrada', p_codigo_verificacion;
    END IF;

    IF v_estado <> 'emitido' THEN
        RAISE EXCEPTION 'Credencial en estado %, no se puede canjear', v_estado;
    END IF;

    -- Validar que el prestador coincida
    IF NOT EXISTS (
        SELECT 1 FROM credencial_digital
        WHERE codigo_verificacion = p_codigo_verificacion
          AND id_prestador = p_id_prestador_validador
    ) THEN
        RAISE EXCEPTION 'El prestador % no es el validador autorizado de esta credencial',
            p_id_prestador_validador;
    END IF;

    -- El trigger trg_credencial_canje_horario valida el horario
    UPDATE credencial_digital
       SET estado_pase = 'canjeado',
           fecha_hora_canje = v_momento
     WHERE codigo_verificacion = p_codigo_verificacion;

    RETURN v_momento;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §6.3. Cancelar credencial
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_credencial_cancelar(
    p_codigo_verificacion VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE credencial_digital
       SET estado_pase = 'cancelado'
     WHERE codigo_verificacion = p_codigo_verificacion
       AND estado_pase = 'emitido';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Credencial % no encontrada o ya canjeada/cancelada', p_codigo_verificacion;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §6.4. Marcar como vencidas las credenciales no usadas (job)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_credencial_vencer_expiradas()
RETURNS INT AS $$
DECLARE
    v_count INT;
BEGIN
    UPDATE credencial_digital
       SET estado_pase = 'vencido'
     WHERE estado_pase = 'emitido'
       AND fecha_hora_visita < CURRENT_TIMESTAMP;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §7. RECORRIDOS Y VISITAS (RF-CRUD-11, 15, 16)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §7.1. Iniciar un recorrido
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_recorrido_iniciar(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR,
    p_nombre_ruta      VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR
) RETURNS TIMESTAMP AS $$
DECLARE
    v_momento TIMESTAMP := CURRENT_TIMESTAMP;
BEGIN
    INSERT INTO recorrido (
        tipo_documento, numero_documento,
        nombre_ruta, nombre_municipio, nombre_estado,
        fecha_hora_inicio, completado
    ) VALUES (
        p_tipo_documento, p_numero_documento,
        p_nombre_ruta, p_nombre_municipio, p_nombre_estado,
        v_momento, FALSE
    );
    RETURN v_momento;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §7.2. Finalizar un recorrido (marcar completado)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_recorrido_finalizar(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR,
    p_nombre_ruta      VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_fecha_hora_inicio TIMESTAMP
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE recorrido
       SET fecha_hora_fin = CURRENT_TIMESTAMP,
           completado     = TRUE
     WHERE tipo_documento    = p_tipo_documento
       AND numero_documento  = p_numero_documento
       AND nombre_ruta       = p_nombre_ruta
       AND nombre_municipio  = p_nombre_municipio
       AND nombre_estado     = p_nombre_estado
       AND fecha_hora_inicio = p_fecha_hora_inicio;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Recorrido no encontrado';
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §7.3. Registrar visita a un hito
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_visita_hito_registrar(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR,
    p_nombre_hito      VARCHAR,
    p_nombre_parroquia VARCHAR,
    p_nombre_municipio VARCHAR,
    p_nombre_estado    VARCHAR,
    p_completada       BOOLEAN DEFAULT TRUE
) RETURNS TIMESTAMP AS $$
DECLARE
    v_momento TIMESTAMP := CURRENT_TIMESTAMP;
BEGIN
    INSERT INTO visita_hito (
        tipo_documento, numero_documento,
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        fecha_hora_visita, completada
    ) VALUES (
        p_tipo_documento, p_numero_documento,
        p_nombre_hito, p_nombre_parroquia, p_nombre_municipio, p_nombre_estado,
        v_momento, p_completada
    );
    RETURN v_momento;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §8. INCIDENCIAS (RF-CRUD-13, 14)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §8.1. Reportar incidencia (RF-CRUD-13).
--       El trigger valida que la cuenta sea reportante y estado preliminar.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_incidencia_reportar(
    p_id_cuenta_genera       INT,
    p_fecha_estimada_resolucion DATE,
    p_descripcion            TEXT,
    p_tipo_incidencia        VARCHAR,
    p_nivel_severidad        VARCHAR,
    p_nombre_hito            VARCHAR DEFAULT NULL,
    p_nombre_parroquia       VARCHAR DEFAULT NULL,
    p_nombre_municipio       VARCHAR DEFAULT NULL,
    p_nombre_estado          VARCHAR DEFAULT NULL,
    p_nombre_via             VARCHAR DEFAULT NULL,
    p_nombre_municipio_via   VARCHAR DEFAULT NULL,
    p_nombre_estado_via      VARCHAR DEFAULT NULL,
    p_nro_tramo              INT DEFAULT NULL
) RETURNS INT AS $$
DECLARE
    v_numero INT;
BEGIN
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion,
        descripcion, tipo_incidencia, estado_reporte, nivel_severidad,
        id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo
    ) VALUES (
        CURRENT_TIMESTAMP, p_fecha_estimada_resolucion,
        p_descripcion, p_tipo_incidencia, 'preliminar', p_nivel_severidad,
        p_id_cuenta_genera,
        p_nombre_hito, p_nombre_parroquia, p_nombre_municipio, p_nombre_estado,
        p_nombre_via, p_nombre_municipio_via, p_nombre_estado_via, p_nro_tramo
    ) RETURNING numero_reporte INTO v_numero;

    RETURN v_numero;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §8.2. Institución confirma incidencia (preliminar → activo)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_incidencia_confirmar(
    p_numero_reporte   INT,
    p_rif_institucion  VARCHAR,
    p_nivel_severidad  VARCHAR DEFAULT NULL
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE incidencia
       SET estado_reporte            = 'activo',
           rif_institucion_confirma  = p_rif_institucion,
           fecha_hora_confirmacion   = CURRENT_TIMESTAMP,
           nivel_severidad           = COALESCE(p_nivel_severidad, nivel_severidad)
     WHERE numero_reporte = p_numero_reporte
       AND estado_reporte = 'preliminar';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Incidencia % no encontrada o no está en estado preliminar', p_numero_reporte;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §8.3. Registrar prórroga
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_incidencia_prorroga_registrar(
    p_numero_reporte       INT,
    p_nueva_fecha_resolucion DATE,
    p_justificacion        TEXT
) RETURNS BOOLEAN AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM incidencia WHERE numero_reporte = p_numero_reporte
                   AND estado_reporte IN ('preliminar','activo')) THEN
        RAISE EXCEPTION 'Incidencia no encontrada o ya cerrada';
    END IF;

    INSERT INTO incidencia_prorroga (
        numero_reporte, nueva_fecha_resolucion, justificacion, fecha_registro
    ) VALUES (
        p_numero_reporte, p_nueva_fecha_resolucion, p_justificacion, CURRENT_TIMESTAMP
    );
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §8.4. Cierre formal (activo → resuelto)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_incidencia_cerrar(
    p_numero_reporte  INT,
    p_rif_institucion VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE incidencia
       SET estado_reporte         = 'resuelto',
           rif_institucion_cierra = p_rif_institucion,
           fecha_hora_cierre      = CURRENT_TIMESTAMP
     WHERE numero_reporte = p_numero_reporte
       AND estado_reporte = 'activo';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Incidencia % no encontrada o no está activa', p_numero_reporte;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §8.5. Rechazo de incidencia
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_incidencia_rechazar(
    p_numero_reporte  INT,
    p_rif_institucion VARCHAR
) RETURNS BOOLEAN AS $$
BEGIN
    UPDATE incidencia
       SET estado_reporte         = 'rechazado',
           rif_institucion_cierra = p_rif_institucion,
           fecha_hora_cierre      = CURRENT_TIMESTAMP
     WHERE numero_reporte = p_numero_reporte
       AND estado_reporte = 'preliminar';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Incidencia % no encontrada o no está preliminar', p_numero_reporte;
    END IF;
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §9. EVALUACIONES (RF-CRUD-15, 16)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §9.1. Registrar evaluación. El trigger valida R-E (recorrido/visita).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_evaluacion_registrar(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR,
    p_calificacion     SMALLINT,
    p_indice_seguridad SMALLINT,
    p_opinion          TEXT,
    p_nombre_ruta      VARCHAR DEFAULT NULL,
    p_nombre_municipio_ruta VARCHAR DEFAULT NULL,
    p_nombre_estado_ruta    VARCHAR DEFAULT NULL,
    p_nombre_hito      VARCHAR DEFAULT NULL,
    p_nombre_parroquia_hito VARCHAR DEFAULT NULL,
    p_nombre_municipio_hito VARCHAR DEFAULT NULL,
    p_nombre_estado_hito    VARCHAR DEFAULT NULL
) RETURNS VARCHAR AS $$
DECLARE
    v_codigo VARCHAR(20);
BEGIN
    v_codigo := 'EV-' || UPPER(SUBSTR(MD5(random()::text || clock_timestamp()::text), 1, 10));

    INSERT INTO evaluacion (
        codigo_resena, calificacion, indice_seguridad, fecha_emision, opinion, verificada,
        tipo_documento, numero_documento,
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        v_codigo, p_calificacion, p_indice_seguridad, CURRENT_DATE, p_opinion, TRUE,
        p_tipo_documento, p_numero_documento,
        p_nombre_ruta, p_nombre_municipio_ruta, p_nombre_estado_ruta,
        p_nombre_hito, p_nombre_parroquia_hito, p_nombre_municipio_hito, p_nombre_estado_hito
    );

    RETURN v_codigo;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §10. BILLETERA Y GAMIFICACIÓN
-- =====================================================================

-- ---------------------------------------------------------------------
-- §10.1. Registrar movimiento y actualizar saldo
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_billetera_movimiento_registrar(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR,
    p_monto            NUMERIC,
    p_tipo_movimiento  VARCHAR,
    p_descripcion      TEXT DEFAULT NULL
) RETURNS INT AS $$
DECLARE
    v_nro INT;
    v_saldo_actual NUMERIC;
BEGIN
    -- Asegurar que existe la billetera
    INSERT INTO billetera (tipo_documento, numero_documento, saldo)
    VALUES (p_tipo_documento, p_numero_documento, 0)
    ON CONFLICT DO NOTHING;

    SELECT saldo INTO v_saldo_actual
    FROM billetera
    WHERE tipo_documento = p_tipo_documento
      AND numero_documento = p_numero_documento
    FOR UPDATE;

    -- Para pagos, validar saldo suficiente
    IF p_tipo_movimiento = 'pago' AND v_saldo_actual < p_monto THEN
        RAISE EXCEPTION 'Saldo insuficiente. Disponible: %, requerido: %',
            v_saldo_actual, p_monto;
    END IF;

    INSERT INTO movimiento (
        tipo_documento, numero_documento, monto, tipo_movimiento, fecha_hora
    ) VALUES (
        p_tipo_documento, p_numero_documento, p_monto, p_tipo_movimiento, CURRENT_TIMESTAMP
    ) RETURNING nro_movimiento INTO v_nro;

    -- Actualizar saldo
    UPDATE billetera
       SET saldo = CASE
           WHEN p_tipo_movimiento IN ('recarga','reembolso','premio') THEN saldo + p_monto
           WHEN p_tipo_movimiento = 'pago' THEN saldo - p_monto
           ELSE saldo
       END
     WHERE tipo_documento = p_tipo_documento
       AND numero_documento = p_numero_documento;

    RETURN v_nro;
END;
$$ LANGUAGE plpgsql;


-- ---------------------------------------------------------------------
-- §10.2. Acreditar nivel al visitante si cumple los puntos
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_visitante_acreditar_nivel(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR
) RETURNS INT AS $$
DECLARE
    v_puntos INT;
    v_count  INT := 0;
BEGIN
    SELECT puntos_experiencia INTO v_puntos
    FROM visitante
    WHERE tipo_documento = p_tipo_documento
      AND numero_documento = p_numero_documento;

    IF v_puntos IS NULL THEN
        RAISE EXCEPTION 'Visitante no encontrado';
    END IF;

    INSERT INTO visitante_nivel (tipo_documento, numero_documento, nombre_nivel, fecha_obtencion)
    SELECT p_tipo_documento, p_numero_documento, n.nombre_nivel, CURRENT_TIMESTAMP
    FROM nivel n
    WHERE n.puntos_requeridos <= v_puntos
      AND NOT EXISTS (
          SELECT 1 FROM visitante_nivel vn
          WHERE vn.tipo_documento = p_tipo_documento
            AND vn.numero_documento = p_numero_documento
            AND vn.nombre_nivel = n.nombre_nivel
      );

    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$$ LANGUAGE plpgsql;


-- =====================================================================
-- §11. LISTADOS CON PAGINACIÓN, BÚSQUEDA Y ORDENAMIENTO
--      (requisito obligatorio de la entrega)
-- =====================================================================

-- ---------------------------------------------------------------------
-- §11.1. Listar hitos (paginado + búsqueda + orden)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_hito_listar(
    p_busqueda   TEXT DEFAULT NULL,
    p_orden_col  TEXT DEFAULT 'nombre_hito',
    p_orden_dir  TEXT DEFAULT 'ASC',
    p_pagina     INT  DEFAULT 1,
    p_tamano     INT  DEFAULT 20
) RETURNS TABLE(
    nombre_hito        VARCHAR,
    nombre_parroquia   VARCHAR,
    nombre_municipio   VARCHAR,
    nombre_estado      VARCHAR,
    descripcion        TEXT,
    estado_operativo   VARCHAR,
    estado_conservacion VARCHAR,
    libre_acceso       BOOLEAN,
    latitud            NUMERIC,
    longitud           NUMERIC,
    total              BIGINT
) AS $$
DECLARE
    v_offset INT := GREATEST(0, (p_pagina - 1) * p_tamano);
    v_dir    TEXT := CASE WHEN UPPER(p_orden_dir) = 'DESC' THEN 'DESC' ELSE 'ASC' END;
BEGIN
    RETURN QUERY
    SELECT h.nombre_hito, h.nombre_parroquia, h.nombre_municipio, h.nombre_estado,
           h.descripcion, h.estado_operativo, h.estado_conservacion,
           h.libre_acceso, h.latitud, h.longitud,
           COUNT(*) OVER() AS total
    FROM hito h
    WHERE p_busqueda IS NULL
       OR h.nombre_hito ILIKE '%' || p_busqueda || '%'
       OR h.descripcion ILIKE '%' || p_busqueda || '%'
    ORDER BY
        CASE WHEN p_orden_col = 'nombre_hito' AND v_dir = 'ASC'  THEN h.nombre_hito   END ASC,
        CASE WHEN p_orden_col = 'nombre_hito' AND v_dir = 'DESC' THEN h.nombre_hito   END DESC,
        CASE WHEN p_orden_col = 'estado_operativo' AND v_dir = 'ASC'  THEN h.estado_operativo END ASC,
        CASE WHEN p_orden_col = 'estado_operativo' AND v_dir = 'DESC' THEN h.estado_operativo END DESC,
        CASE WHEN p_orden_col = 'nombre_estado' AND v_dir = 'ASC'  THEN h.nombre_estado END ASC,
        CASE WHEN p_orden_col = 'nombre_estado' AND v_dir = 'DESC' THEN h.nombre_estado END DESC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.1b. Listar hitos con filtros avanzados y agregados (W-02)
--          Complementa fn_hito_listar sin modificar su firma.
--          SECURITY INVOKER: respeta los privilegios del rol activo.
--          p_libre_acceso NULL = "todos" (tri-estado).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_hito_listar_filtrado(
    p_busqueda          TEXT    DEFAULT NULL,
    p_nombre_estado     TEXT    DEFAULT NULL,
    p_nombre_municipio  TEXT    DEFAULT NULL,
    p_nombre_parroquia  TEXT    DEFAULT NULL,
    p_nombre_categoria  TEXT    DEFAULT NULL,
    p_estado_operativo  TEXT    DEFAULT NULL,
    p_libre_acceso      BOOLEAN DEFAULT NULL,
    p_orden_col         TEXT    DEFAULT 'nombre_hito',
    p_orden_dir         TEXT    DEFAULT 'ASC',
    p_pagina            INT     DEFAULT 1,
    p_tamano            INT     DEFAULT 20
) RETURNS TABLE(
    nombre_hito         VARCHAR,
    nombre_parroquia    VARCHAR,
    nombre_municipio    VARCHAR,
    nombre_estado       VARCHAR,
    descripcion         TEXT,
    estado_operativo    VARCHAR,
    estado_conservacion VARCHAR,
    libre_acceso        BOOLEAN,
    latitud             NUMERIC,
    longitud            NUMERIC,
    elevacion           NUMERIC,
    categorias          TEXT,
    total_anclajes      BIGINT,
    total               BIGINT
) AS $$
DECLARE
    v_busqueda  TEXT := NULLIF(BTRIM(COALESCE(p_busqueda, '')), '');
    v_estado    TEXT := NULLIF(BTRIM(COALESCE(p_nombre_estado, '')), '');
    v_municipio TEXT := NULLIF(BTRIM(COALESCE(p_nombre_municipio, '')), '');
    v_parroquia TEXT := NULLIF(BTRIM(COALESCE(p_nombre_parroquia, '')), '');
    v_categoria TEXT := NULLIF(BTRIM(COALESCE(p_nombre_categoria, '')), '');
    v_estado_op TEXT := NULLIF(BTRIM(COALESCE(p_estado_operativo, '')), '');
    v_dir       TEXT := CASE
                            WHEN UPPER(COALESCE(p_orden_dir, 'ASC')) = 'DESC' THEN 'DESC'
                            ELSE 'ASC'
                        END;
    v_pagina    INT  := GREATEST(1, COALESCE(p_pagina, 1));
    v_tamano    INT  := GREATEST(1, LEAST(COALESCE(p_tamano, 20), 200));
    v_offset    INT;
BEGIN
    v_offset := (v_pagina - 1) * v_tamano;

    RETURN QUERY
    SELECT
        h.nombre_hito,
        h.nombre_parroquia,
        h.nombre_municipio,
        h.nombre_estado,
        h.descripcion,
        h.estado_operativo,
        h.estado_conservacion,
        h.libre_acceso,
        h.latitud,
        h.longitud,
        h.elevacion,
        COALESCE((
            SELECT STRING_AGG(hc.nombre_categoria, ', ' ORDER BY hc.nombre_categoria)
            FROM hito_categoria hc
            WHERE hc.nombre_hito      = h.nombre_hito
              AND hc.nombre_parroquia = h.nombre_parroquia
              AND hc.nombre_municipio = h.nombre_municipio
              AND hc.nombre_estado    = h.nombre_estado
        ), '') AS categorias,
        (
            SELECT COUNT(*)
            FROM anclaje_ra a
            WHERE a.nombre_hito      = h.nombre_hito
              AND a.nombre_parroquia = h.nombre_parroquia
              AND a.nombre_municipio = h.nombre_municipio
              AND a.nombre_estado    = h.nombre_estado
        ) AS total_anclajes,
        COUNT(*) OVER() AS total
    FROM hito h
    WHERE (v_busqueda IS NULL
           OR h.nombre_hito ILIKE '%' || v_busqueda || '%'
           OR h.descripcion ILIKE '%' || v_busqueda || '%')
      AND (v_estado IS NULL    OR h.nombre_estado    = v_estado)
      AND (v_municipio IS NULL OR h.nombre_municipio = v_municipio)
      AND (v_parroquia IS NULL OR h.nombre_parroquia = v_parroquia)
      AND (v_estado_op IS NULL OR h.estado_operativo = v_estado_op)
      AND (p_libre_acceso IS NULL OR h.libre_acceso  = p_libre_acceso)
      AND (v_categoria IS NULL OR EXISTS (
              SELECT 1
              FROM hito_categoria hc2
              WHERE hc2.nombre_hito      = h.nombre_hito
                AND hc2.nombre_parroquia = h.nombre_parroquia
                AND hc2.nombre_municipio = h.nombre_municipio
                AND hc2.nombre_estado    = h.nombre_estado
                AND hc2.nombre_categoria = v_categoria
          ))
    ORDER BY
        CASE WHEN p_orden_col = 'nombre_hito'         AND v_dir = 'ASC'  THEN h.nombre_hito         END ASC,
        CASE WHEN p_orden_col = 'nombre_hito'         AND v_dir = 'DESC' THEN h.nombre_hito         END DESC,
        CASE WHEN p_orden_col = 'estado_operativo'    AND v_dir = 'ASC'  THEN h.estado_operativo    END ASC,
        CASE WHEN p_orden_col = 'estado_operativo'    AND v_dir = 'DESC' THEN h.estado_operativo    END DESC,
        CASE WHEN p_orden_col = 'nombre_estado'       AND v_dir = 'ASC'  THEN h.nombre_estado       END ASC,
        CASE WHEN p_orden_col = 'nombre_estado'       AND v_dir = 'DESC' THEN h.nombre_estado       END DESC,
        CASE WHEN p_orden_col = 'nombre_municipio'    AND v_dir = 'ASC'  THEN h.nombre_municipio    END ASC,
        CASE WHEN p_orden_col = 'nombre_municipio'    AND v_dir = 'DESC' THEN h.nombre_municipio    END DESC,
        CASE WHEN p_orden_col = 'nombre_parroquia'    AND v_dir = 'ASC'  THEN h.nombre_parroquia    END ASC,
        CASE WHEN p_orden_col = 'nombre_parroquia'    AND v_dir = 'DESC' THEN h.nombre_parroquia    END DESC,
        CASE WHEN p_orden_col = 'elevacion'           AND v_dir = 'ASC'  THEN h.elevacion           END ASC,
        CASE WHEN p_orden_col = 'elevacion'           AND v_dir = 'DESC' THEN h.elevacion           END DESC,
        CASE WHEN p_orden_col = 'estado_conservacion' AND v_dir = 'ASC'  THEN h.estado_conservacion END ASC,
        CASE WHEN p_orden_col = 'estado_conservacion' AND v_dir = 'DESC' THEN h.estado_conservacion END DESC,
        CASE WHEN p_orden_col = 'libre_acceso'        AND v_dir = 'ASC'  THEN h.libre_acceso        END ASC,
        CASE WHEN p_orden_col = 'libre_acceso'        AND v_dir = 'DESC' THEN h.libre_acceso        END DESC,
        h.nombre_hito ASC,
        h.nombre_parroquia ASC,
        h.nombre_municipio ASC,
        h.nombre_estado ASC
    LIMIT v_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION fn_hito_listar_filtrado(
    TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, BOOLEAN, TEXT, TEXT, INT, INT
) IS 'W-02: listado paginado de hitos con filtros por territorio, categoría, estado operativo y libre acceso; devuelve categorías agregadas y total de anclajes RA.';


-- ---------------------------------------------------------------------
-- §11.2. Listar incidencias
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_incidencia_listar(
    p_busqueda   TEXT DEFAULT NULL,
    p_estado     TEXT DEFAULT NULL,
    p_orden_col  TEXT DEFAULT 'fecha_hora_deteccion',
    p_orden_dir  TEXT DEFAULT 'DESC',
    p_pagina     INT  DEFAULT 1,
    p_tamano     INT  DEFAULT 20
) RETURNS TABLE(
    numero_reporte          INT,
    descripcion             TEXT,
    tipo_incidencia         VARCHAR,
    estado_reporte          VARCHAR,
    nivel_severidad         VARCHAR,
    fecha_hora_deteccion    TIMESTAMP,
    fecha_estimada_resolucion DATE,
    total                   BIGINT
) AS $$
DECLARE
    v_offset INT := GREATEST(0, (p_pagina - 1) * p_tamano);
    v_dir    TEXT := CASE WHEN UPPER(p_orden_dir) = 'DESC' THEN 'DESC' ELSE 'ASC' END;
BEGIN
    RETURN QUERY
    SELECT i.numero_reporte, i.descripcion, i.tipo_incidencia,
           i.estado_reporte, i.nivel_severidad,
           i.fecha_hora_deteccion, i.fecha_estimada_resolucion,
           COUNT(*) OVER() AS total
    FROM incidencia i
    WHERE (p_busqueda IS NULL OR i.descripcion ILIKE '%' || p_busqueda || '%')
      AND (p_estado IS NULL OR i.estado_reporte = p_estado)
    ORDER BY
        CASE WHEN p_orden_col = 'fecha_hora_deteccion' AND v_dir = 'ASC'  THEN i.fecha_hora_deteccion END ASC,
        CASE WHEN p_orden_col = 'fecha_hora_deteccion' AND v_dir = 'DESC' THEN i.fecha_hora_deteccion END DESC,
        CASE WHEN p_orden_col = 'nivel_severidad' AND v_dir = 'ASC'  THEN i.nivel_severidad END ASC,
        CASE WHEN p_orden_col = 'nivel_severidad' AND v_dir = 'DESC' THEN i.nivel_severidad END DESC,
        CASE WHEN p_orden_col = 'estado_reporte' AND v_dir = 'ASC'  THEN i.estado_reporte END ASC,
        CASE WHEN p_orden_col = 'estado_reporte' AND v_dir = 'DESC' THEN i.estado_reporte END DESC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.2b. Listar incidencias con filtros y datos del Panel W-05
--          Autor: Azael Charco (Grupo 7)
--          SECURITY INVOKER: respeta los privilegios del rol activo.
--          p_id_cuenta permite que un visitante vea solo sus reportes.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_incidencia_listar_filtrado(
    p_busqueda      TEXT DEFAULT NULL,
    p_estado        TEXT DEFAULT NULL,
    p_severidad     TEXT DEFAULT NULL,
    p_tipo          TEXT DEFAULT NULL,
    p_destino_tipo  TEXT DEFAULT NULL,
    p_id_cuenta     INT  DEFAULT NULL,
    p_solo_vencidas BOOLEAN DEFAULT FALSE,
    p_orden_col     TEXT DEFAULT 'fecha_hora_deteccion',
    p_orden_dir     TEXT DEFAULT 'DESC',
    p_pagina        INT  DEFAULT 1,
    p_tamano        INT  DEFAULT 20
) RETURNS TABLE(
    numero_reporte            INT,
    descripcion               TEXT,
    tipo_incidencia           VARCHAR,
    estado_reporte            VARCHAR,
    nivel_severidad           VARCHAR,
    fecha_hora_deteccion      TIMESTAMP,
    fecha_estimada_resolucion DATE,
    fecha_hora_confirmacion   TIMESTAMP,
    fecha_hora_cierre         TIMESTAMP,
    id_cuenta_genera          INT,
    reportante                VARCHAR,
    destino_tipo              VARCHAR,
    destino                   TEXT,
    nombre_hito               VARCHAR,
    nombre_parroquia_hito     VARCHAR,
    nombre_municipio_hito     VARCHAR,
    nombre_estado_hito        VARCHAR,
    nombre_via                VARCHAR,
    nombre_municipio_via      VARCHAR,
    nombre_estado_via         VARCHAR,
    nro_tramo                 INT,
    rif_institucion_confirma  VARCHAR,
    rif_institucion_cierra    VARCHAR,
    institucion_confirma      VARCHAR,
    institucion_cierra        VARCHAR,
    cantidad_prorrogas        BIGINT,
    ultima_prorroga           DATE,
    fecha_vencida             BOOLEAN,
    vencida                   BOOLEAN,
    dias_vencida              INT,
    tiempo_resolucion         INTERVAL,
    total                     BIGINT
) AS $$
DECLARE
    v_busqueda  TEXT := NULLIF(BTRIM(COALESCE(p_busqueda, '')), '');
    v_estado    TEXT := NULLIF(BTRIM(COALESCE(p_estado, '')), '');
    v_severidad TEXT := NULLIF(BTRIM(COALESCE(p_severidad, '')), '');
    v_tipo      TEXT := NULLIF(BTRIM(COALESCE(p_tipo, '')), '');
    v_destino   TEXT := NULLIF(BTRIM(COALESCE(p_destino_tipo, '')), '');
    v_dir       TEXT := CASE
                            WHEN UPPER(COALESCE(p_orden_dir, 'DESC')) = 'ASC' THEN 'ASC'
                            ELSE 'DESC'
                        END;
    v_pagina    INT  := GREATEST(1, COALESCE(p_pagina, 1));
    v_tamano    INT  := GREATEST(1, LEAST(COALESCE(p_tamano, 20), 200));
    v_offset    INT;
BEGIN
    v_offset := (v_pagina - 1) * v_tamano;

    RETURN QUERY
    SELECT
        v.numero_reporte,
        v.descripcion,
        v.tipo_incidencia,
        v.estado_reporte,
        v.nivel_severidad,
        v.fecha_hora_deteccion,
        v.fecha_estimada_resolucion,
        v.fecha_hora_confirmacion,
        v.fecha_hora_cierre,
        v.id_cuenta_genera,
        v.reportante,
        v.destino_tipo,
        v.destino,
        v.nombre_hito,
        v.nombre_parroquia_hito,
        v.nombre_municipio_hito,
        v.nombre_estado_hito,
        v.nombre_via,
        v.nombre_municipio_via,
        v.nombre_estado_via,
        v.nro_tramo,
        v.rif_institucion_confirma,
        v.rif_institucion_cierra,
        v.institucion_confirma,
        v.institucion_cierra,
        v.cantidad_prorrogas,
        v.ultima_prorroga,
        v.fecha_vencida,
        v.vencida,
        v.dias_vencida,
        v.tiempo_resolucion,
        COUNT(*) OVER() AS total
    FROM v_incidencia_panel v
    WHERE (v_busqueda IS NULL
           OR v.descripcion ILIKE '%' || v_busqueda || '%'
           OR v.destino ILIKE '%' || v_busqueda || '%'
           OR v.reportante ILIKE '%' || v_busqueda || '%')
      AND (v_estado IS NULL OR v.estado_reporte = v_estado)
      AND (v_severidad IS NULL OR v.nivel_severidad = v_severidad)
      AND (v_tipo IS NULL OR v.tipo_incidencia = v_tipo)
      AND (v_destino IS NULL OR v.destino_tipo = v_destino)
      AND (p_id_cuenta IS NULL OR v.id_cuenta_genera = p_id_cuenta)
      AND (NOT COALESCE(p_solo_vencidas, FALSE) OR v.vencida)
    ORDER BY
        CASE WHEN p_orden_col = 'numero_reporte' AND v_dir = 'ASC' THEN v.numero_reporte END ASC,
        CASE WHEN p_orden_col = 'numero_reporte' AND v_dir = 'DESC' THEN v.numero_reporte END DESC,
        CASE WHEN p_orden_col = 'fecha_hora_deteccion' AND v_dir = 'ASC' THEN v.fecha_hora_deteccion END ASC,
        CASE WHEN p_orden_col = 'fecha_hora_deteccion' AND v_dir = 'DESC' THEN v.fecha_hora_deteccion END DESC,
        CASE WHEN p_orden_col = 'fecha_estimada_resolucion' AND v_dir = 'ASC' THEN v.fecha_estimada_resolucion END ASC,
        CASE WHEN p_orden_col = 'fecha_estimada_resolucion' AND v_dir = 'DESC' THEN v.fecha_estimada_resolucion END DESC,
        CASE WHEN p_orden_col = 'nivel_severidad' AND v_dir = 'ASC' THEN v.nivel_severidad END ASC,
        CASE WHEN p_orden_col = 'nivel_severidad' AND v_dir = 'DESC' THEN v.nivel_severidad END DESC,
        CASE WHEN p_orden_col = 'estado_reporte' AND v_dir = 'ASC' THEN v.estado_reporte END ASC,
        CASE WHEN p_orden_col = 'estado_reporte' AND v_dir = 'DESC' THEN v.estado_reporte END DESC,
        CASE WHEN p_orden_col = 'tipo_incidencia' AND v_dir = 'ASC' THEN v.tipo_incidencia END ASC,
        CASE WHEN p_orden_col = 'tipo_incidencia' AND v_dir = 'DESC' THEN v.tipo_incidencia END DESC,
        CASE WHEN p_orden_col = 'dias_vencida' AND v_dir = 'ASC' THEN v.dias_vencida END ASC NULLS LAST,
        CASE WHEN p_orden_col = 'dias_vencida' AND v_dir = 'DESC' THEN v.dias_vencida END DESC NULLS LAST,
        v.numero_reporte DESC
    LIMIT v_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION fn_incidencia_listar_filtrado(
    TEXT, TEXT, TEXT, TEXT, TEXT, INT, BOOLEAN, TEXT, TEXT, INT, INT
) IS 'W-05: listado paginado y filtrable de incidencias con destino, reportante, prórrogas y estado de vencimiento.';


-- ---------------------------------------------------------------------
-- §11.3. Listar rutas
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_ruta_listar(
    p_busqueda   TEXT DEFAULT NULL,
    p_orden_col  TEXT DEFAULT 'nombre_ruta',
    p_orden_dir  TEXT DEFAULT 'ASC',
    p_pagina     INT  DEFAULT 1,
    p_tamano     INT  DEFAULT 20
) RETURNS TABLE(
    nombre_ruta       VARCHAR,
    nombre_municipio  VARCHAR,
    nombre_estado     VARCHAR,
    descripcion       TEXT,
    nivel_dificultad  VARCHAR,
    es_fija           BOOLEAN,
    total             BIGINT
) AS $$
DECLARE
    v_offset INT := GREATEST(0, (p_pagina - 1) * p_tamano);
    v_dir    TEXT := CASE WHEN UPPER(p_orden_dir) = 'DESC' THEN 'DESC' ELSE 'ASC' END;
BEGIN
    RETURN QUERY
    SELECT r.nombre_ruta, r.nombre_municipio, r.nombre_estado,
           r.descripcion, r.nivel_dificultad,
           EXISTS (SELECT 1 FROM ruta_fija rf
                   WHERE rf.nombre_ruta = r.nombre_ruta
                     AND rf.nombre_municipio = r.nombre_municipio
                     AND rf.nombre_estado = r.nombre_estado) AS es_fija,
           COUNT(*) OVER() AS total
    FROM ruta r
    WHERE p_busqueda IS NULL
       OR r.nombre_ruta ILIKE '%' || p_busqueda || '%'
       OR r.descripcion ILIKE '%' || p_busqueda || '%'
    ORDER BY
        CASE WHEN p_orden_col = 'nombre_ruta' AND v_dir = 'ASC'  THEN r.nombre_ruta END ASC,
        CASE WHEN p_orden_col = 'nombre_ruta' AND v_dir = 'DESC' THEN r.nombre_ruta END DESC,
        CASE WHEN p_orden_col = 'nivel_dificultad' AND v_dir = 'ASC'  THEN r.nivel_dificultad END ASC,
        CASE WHEN p_orden_col = 'nivel_dificultad' AND v_dir = 'DESC' THEN r.nivel_dificultad END DESC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.4. Listar credenciales de un visitante
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_credencial_listar(
    p_tipo_documento   VARCHAR,
    p_numero_documento VARCHAR,
    p_estado           TEXT DEFAULT NULL,
    p_pagina           INT DEFAULT 1,
    p_tamano           INT DEFAULT 20
) RETURNS TABLE(
    codigo_verificacion VARCHAR,
    fecha_hora_visita   TIMESTAMP,
    monto_abonado       NUMERIC,
    cantidad_beneficiarios INT,
    estado_pase         VARCHAR,
    fecha_hora_canje    TIMESTAMP,
    destino             TEXT,
    total               BIGINT
) AS $$
DECLARE
    v_offset INT := GREATEST(0, (p_pagina - 1) * p_tamano);
BEGIN
    RETURN QUERY
    SELECT c.codigo_verificacion, c.fecha_hora_visita, c.monto_abonado,
           c.cantidad_beneficiarios, c.estado_pase, c.fecha_hora_canje,
           COALESCE(c.nombre_hito, c.rif_comercio)::TEXT AS destino,
           COUNT(*) OVER() AS total
    FROM credencial_digital c
    WHERE c.tipo_documento   = p_tipo_documento
      AND c.numero_documento = p_numero_documento
      AND (p_estado IS NULL OR c.estado_pase = p_estado)
    ORDER BY c.fecha_hora_visita DESC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.5. Listar evaluaciones
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_evaluacion_listar(
    p_tipo_destino VARCHAR,      -- 'RUTA' o 'HITO'
    p_nombre_ruta  VARCHAR DEFAULT NULL,
    p_municipio_ruta VARCHAR DEFAULT NULL,
    p_estado_ruta  VARCHAR DEFAULT NULL,
    p_nombre_hito  VARCHAR DEFAULT NULL,
    p_parroquia_hito VARCHAR DEFAULT NULL,
    p_municipio_hito VARCHAR DEFAULT NULL,
    p_estado_hito  VARCHAR DEFAULT NULL,
    p_pagina       INT DEFAULT 1,
    p_tamano       INT DEFAULT 20
) RETURNS TABLE(
    codigo_resena    VARCHAR,
    calificacion     SMALLINT,
    indice_seguridad SMALLINT,
    fecha_emision    DATE,
    opinion          TEXT,
    total            BIGINT
) AS $$
DECLARE
    v_offset INT := GREATEST(0, (p_pagina - 1) * p_tamano);
BEGIN
    IF UPPER(p_tipo_destino) = 'RUTA' THEN
        RETURN QUERY
        SELECT e.codigo_resena, e.calificacion, e.indice_seguridad,
               e.fecha_emision, e.opinion, COUNT(*) OVER()
        FROM evaluacion e
        WHERE e.nombre_ruta = p_nombre_ruta
          AND e.nombre_municipio_ruta = p_municipio_ruta
          AND e.nombre_estado_ruta = p_estado_ruta
        ORDER BY e.fecha_emision DESC
        LIMIT p_tamano OFFSET v_offset;
    ELSE
        RETURN QUERY
        SELECT e.codigo_resena, e.calificacion, e.indice_seguridad,
               e.fecha_emision, e.opinion, COUNT(*) OVER()
        FROM evaluacion e
        WHERE e.nombre_hito = p_nombre_hito
          AND e.nombre_parroquia_hito = p_parroquia_hito
          AND e.nombre_municipio_hito = p_municipio_hito
          AND e.nombre_estado_hito = p_estado_hito
        ORDER BY e.fecha_emision DESC
        LIMIT p_tamano OFFSET v_offset;
    END IF;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.6. Listar experiencias promocionales vigentes
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_experiencia_listar(
    p_solo_vigentes BOOLEAN DEFAULT TRUE,
    p_pagina        INT DEFAULT 1,
    p_tamano        INT DEFAULT 20
) RETURNS TABLE(
    titulo               VARCHAR,
    fecha_activacion     DATE,
    fecha_vencimiento    DATE,
    precio_total         NUMERIC,
    cupo_maximo          INT,
    porcentaje_descuento NUMERIC,
    codigo_promocional   VARCHAR,
    rif_comercio         VARCHAR,
    total                BIGINT
) AS $$
DECLARE
    v_offset INT := GREATEST(0, (p_pagina - 1) * p_tamano);
BEGIN
    RETURN QUERY
    SELECT e.titulo, e.fecha_activacion, e.fecha_vencimiento,
           e.precio_total, e.cupo_maximo, e.porcentaje_descuento,
           e.codigo_promocional, e.rif_comercio,
           COUNT(*) OVER()
    FROM experiencia_promocional e
    WHERE NOT p_solo_vigentes
       OR (CURRENT_DATE BETWEEN e.fecha_activacion AND e.fecha_vencimiento)
    ORDER BY e.fecha_vencimiento ASC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.7. Listar paradas de transporte (paginado + búsqueda + orden)
--        Autor: Azael Charco (Grupo 7)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_parada_listar(
    p_busqueda   TEXT DEFAULT NULL,
    p_modalidad  TEXT DEFAULT NULL,
    p_estado     TEXT DEFAULT NULL,
    p_orden_col  TEXT DEFAULT 'nombre',
    p_orden_dir  TEXT DEFAULT 'ASC',
    p_pagina     INT  DEFAULT 1,
    p_tamano     INT  DEFAULT 20
) RETURNS TABLE(
    cod_terminal               VARCHAR,
    nombre                     VARCHAR,
    modalidad                  VARCHAR,
    tarifa_basica              NUMERIC,
    nivel_accesibilidad        VARCHAR,
    estado_disponibilidad      VARCHAR,
    frecuencia_paso_min        INT,
    aforo_maximo               INT,
    hora_apertura              TIME,
    hora_cierre                TIME,
    tiene_techo                BOOLEAN,
    tiene_iluminacion          BOOLEAN,
    tiene_taquilla             BOOLEAN,
    tiene_vigilancia           BOOLEAN,
    tiene_estacionamiento      BOOLEAN,
    tiene_resguardo_bicicletas BOOLEAN,
    vias_asociadas             BIGINT,
    total                      BIGINT
) AS $$
DECLARE
    v_offset INT  := GREATEST(0, (p_pagina - 1) * p_tamano);
    v_dir    TEXT := CASE WHEN UPPER(p_orden_dir) = 'DESC' THEN 'DESC' ELSE 'ASC' END;
BEGIN
    RETURN QUERY
    SELECT
        p.cod_terminal,
        p.nombre,
        p.modalidad,
        p.tarifa_basica,
        p.nivel_accesibilidad,
        p.estado_disponibilidad,
        p.frecuencia_paso_min,
        p.aforo_maximo,
        p.hora_apertura,
        p.hora_cierre,
        p.tiene_techo,
        p.tiene_iluminacion,
        p.tiene_taquilla,
        p.tiene_vigilancia,
        p.tiene_estacionamiento,
        p.tiene_resguardo_bicicletas,
        (SELECT COUNT(*) FROM parada_via pv WHERE pv.cod_terminal = p.cod_terminal) AS vias_asociadas,
        COUNT(*) OVER() AS total
    FROM parada_transporte p
    WHERE (p_busqueda IS NULL
           OR p.cod_terminal ILIKE '%' || p_busqueda || '%'
           OR p.nombre       ILIKE '%' || p_busqueda || '%')
      AND (p_modalidad IS NULL OR p.modalidad = p_modalidad)
      AND (p_estado    IS NULL OR p.estado_disponibilidad = p_estado)
    ORDER BY
        CASE WHEN p_orden_col = 'cod_terminal'          AND v_dir = 'ASC'  THEN p.cod_terminal END ASC,
        CASE WHEN p_orden_col = 'cod_terminal'          AND v_dir = 'DESC' THEN p.cod_terminal END DESC,
        CASE WHEN p_orden_col = 'nombre'                AND v_dir = 'ASC'  THEN p.nombre END ASC,
        CASE WHEN p_orden_col = 'nombre'                AND v_dir = 'DESC' THEN p.nombre END DESC,
        CASE WHEN p_orden_col = 'modalidad'             AND v_dir = 'ASC'  THEN p.modalidad END ASC,
        CASE WHEN p_orden_col = 'modalidad'             AND v_dir = 'DESC' THEN p.modalidad END DESC,
        CASE WHEN p_orden_col = 'estado_disponibilidad' AND v_dir = 'ASC'  THEN p.estado_disponibilidad END ASC,
        CASE WHEN p_orden_col = 'estado_disponibilidad' AND v_dir = 'DESC' THEN p.estado_disponibilidad END DESC,
        CASE WHEN p_orden_col = 'tarifa_basica'         AND v_dir = 'ASC'  THEN p.tarifa_basica END ASC,
        CASE WHEN p_orden_col = 'tarifa_basica'         AND v_dir = 'DESC' THEN p.tarifa_basica END DESC,
        p.cod_terminal ASC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.7b. Listar vías (paginado + filtros + orden) — Sprint 3
--         Autor: Azael Charco (Grupo 7)
--         SECURITY INVOKER: respeta los privilegios del rol activo.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_via_listar(
    p_busqueda         TEXT DEFAULT NULL,
    p_nombre_estado    TEXT DEFAULT NULL,
    p_nombre_municipio TEXT DEFAULT NULL,
    p_tipo_via         TEXT DEFAULT NULL,
    p_estado_operativo TEXT DEFAULT NULL,
    p_orden_col        TEXT DEFAULT 'nombre_via',
    p_orden_dir        TEXT DEFAULT 'ASC',
    p_pagina           INT  DEFAULT 1,
    p_tamano           INT  DEFAULT 20
) RETURNS TABLE(
    nombre_via        VARCHAR,
    nombre_municipio  VARCHAR,
    nombre_estado     VARCHAR,
    tipo_via          VARCHAR,
    estado_operativo  VARCHAR,
    total_tramos      BIGINT,
    total_paradas     BIGINT,
    total             BIGINT
) AS $$
DECLARE
    v_busqueda  TEXT := NULLIF(BTRIM(COALESCE(p_busqueda, '')), '');
    v_estado    TEXT := NULLIF(BTRIM(COALESCE(p_nombre_estado, '')), '');
    v_municipio TEXT := NULLIF(BTRIM(COALESCE(p_nombre_municipio, '')), '');
    v_tipo      TEXT := NULLIF(BTRIM(COALESCE(p_tipo_via, '')), '');
    v_estado_op TEXT := NULLIF(BTRIM(COALESCE(p_estado_operativo, '')), '');
    v_dir       TEXT := CASE
                            WHEN UPPER(COALESCE(p_orden_dir, 'ASC')) = 'DESC' THEN 'DESC'
                            ELSE 'ASC'
                        END;
    v_pagina    INT  := GREATEST(1, COALESCE(p_pagina, 1));
    v_tamano    INT  := GREATEST(1, LEAST(COALESCE(p_tamano, 20), 200));
    v_offset    INT;
BEGIN
    v_offset := (v_pagina - 1) * v_tamano;

    RETURN QUERY
    SELECT
        v.nombre_via,
        v.nombre_municipio,
        v.nombre_estado,
        v.tipo_via,
        v.estado_operativo,
        (SELECT COUNT(*)
           FROM tramo_via t
          WHERE t.nombre_via          = v.nombre_via
            AND t.nombre_municipio_via = v.nombre_municipio
            AND t.nombre_estado_via    = v.nombre_estado) AS total_tramos,
        (SELECT COUNT(*)
           FROM parada_via pv
          WHERE pv.nombre_via       = v.nombre_via
            AND pv.nombre_municipio = v.nombre_municipio
            AND pv.nombre_estado    = v.nombre_estado) AS total_paradas,
        COUNT(*) OVER() AS total
    FROM via v
    WHERE (v_busqueda IS NULL
           OR v.nombre_via ILIKE '%' || v_busqueda || '%')
      AND (v_estado IS NULL    OR v.nombre_estado    = v_estado)
      AND (v_municipio IS NULL OR v.nombre_municipio = v_municipio)
      AND (v_tipo IS NULL      OR v.tipo_via         = v_tipo)
      AND (v_estado_op IS NULL OR v.estado_operativo = v_estado_op)
    ORDER BY
        CASE WHEN p_orden_col = 'nombre_via'       AND v_dir = 'ASC'  THEN v.nombre_via       END ASC,
        CASE WHEN p_orden_col = 'nombre_via'       AND v_dir = 'DESC' THEN v.nombre_via       END DESC,
        CASE WHEN p_orden_col = 'nombre_municipio' AND v_dir = 'ASC'  THEN v.nombre_municipio END ASC,
        CASE WHEN p_orden_col = 'nombre_municipio' AND v_dir = 'DESC' THEN v.nombre_municipio END DESC,
        CASE WHEN p_orden_col = 'nombre_estado'    AND v_dir = 'ASC'  THEN v.nombre_estado    END ASC,
        CASE WHEN p_orden_col = 'nombre_estado'    AND v_dir = 'DESC' THEN v.nombre_estado    END DESC,
        CASE WHEN p_orden_col = 'tipo_via'         AND v_dir = 'ASC'  THEN v.tipo_via         END ASC,
        CASE WHEN p_orden_col = 'tipo_via'         AND v_dir = 'DESC' THEN v.tipo_via         END DESC,
        CASE WHEN p_orden_col = 'estado_operativo' AND v_dir = 'ASC'  THEN v.estado_operativo END ASC,
        CASE WHEN p_orden_col = 'estado_operativo' AND v_dir = 'DESC' THEN v.estado_operativo END DESC,
        v.nombre_via ASC,
        v.nombre_municipio ASC,
        v.nombre_estado ASC
    LIMIT v_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION fn_via_listar(
    TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, INT, INT
) IS 'Sprint 3: listado paginado de vías con filtros por territorio, tipo y estado operativo; incluye conteo de tramos y paradas asociadas.';


-- ---------------------------------------------------------------------
-- §11.8. Listar anclajes RA (paginado + búsqueda + orden)
--        Autor: Azael Charco (Grupo 7)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_anclaje_ra_listar(
    p_busqueda    TEXT DEFAULT NULL,
    p_nombre_hito TEXT DEFAULT NULL,
    p_orden_col   TEXT DEFAULT 'nombre_hito',
    p_orden_dir   TEXT DEFAULT 'ASC',
    p_pagina      INT  DEFAULT 1,
    p_tamano      INT  DEFAULT 20
) RETURNS TABLE(
    nombre_hito        VARCHAR,
    nombre_parroquia   VARCHAR,
    nombre_municipio   VARCHAR,
    nombre_estado      VARCHAR,
    nro_anclaje        INT,
    id_recurso_3d      VARCHAR,
    latitud            NUMERIC,
    longitud           NUMERIC,
    altitud            NUMERIC,
    azimut             NUMERIC,
    inclinacion        NUMERIC,
    rotacion           NUMERIC,
    radio_activacion_m NUMERIC,
    escala             NUMERIC,
    total              BIGINT
) AS $$
DECLARE
    v_offset INT  := GREATEST(0, (p_pagina - 1) * p_tamano);
    v_dir    TEXT := CASE WHEN UPPER(p_orden_dir) = 'DESC' THEN 'DESC' ELSE 'ASC' END;
BEGIN
    RETURN QUERY
    SELECT
        a.nombre_hito,
        a.nombre_parroquia,
        a.nombre_municipio,
        a.nombre_estado,
        a.nro_anclaje,
        a.id_recurso_3d,
        a.latitud,
        a.longitud,
        a.altitud,
        a.azimut,
        a.inclinacion,
        a.rotacion,
        a.radio_activacion_m,
        a.escala,
        COUNT(*) OVER() AS total
    FROM anclaje_ra a
    WHERE (p_busqueda IS NULL
           OR a.nombre_hito   ILIKE '%' || p_busqueda || '%'
           OR a.id_recurso_3d ILIKE '%' || p_busqueda || '%')
      AND (p_nombre_hito IS NULL OR a.nombre_hito = p_nombre_hito)
    ORDER BY
        CASE WHEN p_orden_col = 'nombre_hito'        AND v_dir = 'ASC'  THEN a.nombre_hito END ASC,
        CASE WHEN p_orden_col = 'nombre_hito'        AND v_dir = 'DESC' THEN a.nombre_hito END DESC,
        CASE WHEN p_orden_col = 'id_recurso_3d'      AND v_dir = 'ASC'  THEN a.id_recurso_3d END ASC,
        CASE WHEN p_orden_col = 'id_recurso_3d'      AND v_dir = 'DESC' THEN a.id_recurso_3d END DESC,
        CASE WHEN p_orden_col = 'nro_anclaje'        AND v_dir = 'ASC'  THEN a.nro_anclaje END ASC,
        CASE WHEN p_orden_col = 'nro_anclaje'        AND v_dir = 'DESC' THEN a.nro_anclaje END DESC,
        CASE WHEN p_orden_col = 'radio_activacion_m' AND v_dir = 'ASC'  THEN a.radio_activacion_m END ASC,
        CASE WHEN p_orden_col = 'radio_activacion_m' AND v_dir = 'DESC' THEN a.radio_activacion_m END DESC,
        a.nombre_hito ASC, a.nro_anclaje ASC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.9. Listar visitantes (paginado + búsqueda + orden)
--        Autor: Azael Charco (Grupo 7)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_visitante_listar(
    p_busqueda  TEXT DEFAULT NULL,
    p_orden_col TEXT DEFAULT 'apellidos',
    p_orden_dir TEXT DEFAULT 'ASC',
    p_pagina    INT  DEFAULT 1,
    p_tamano    INT  DEFAULT 20
) RETURNS TABLE(
    tipo_documento      VARCHAR,
    numero_documento    VARCHAR,
    nombres             VARCHAR,
    apellidos           VARCHAR,
    pais_origen         VARCHAR,
    idioma_nativo       VARCHAR,
    telefono_emergencia VARCHAR,
    grupo_sanguineo     VARCHAR,
    puntos_experiencia  INT,
    id_cuenta           INT,
    total               BIGINT
) AS $$
DECLARE
    v_offset INT  := GREATEST(0, (p_pagina - 1) * p_tamano);
    v_dir    TEXT := CASE WHEN UPPER(p_orden_dir) = 'DESC' THEN 'DESC' ELSE 'ASC' END;
BEGIN
    RETURN QUERY
    SELECT
        v.tipo_documento,
        v.numero_documento,
        v.nombres,
        v.apellidos,
        v.pais_origen,
        v.idioma_nativo,
        v.telefono_emergencia,
        v.grupo_sanguineo,
        v.puntos_experiencia,
        v.id_cuenta,
        COUNT(*) OVER() AS total
    FROM visitante v
    WHERE p_busqueda IS NULL
       OR v.numero_documento ILIKE '%' || p_busqueda || '%'
       OR v.nombres          ILIKE '%' || p_busqueda || '%'
       OR v.apellidos        ILIKE '%' || p_busqueda || '%'
       OR v.pais_origen      ILIKE '%' || p_busqueda || '%'
    ORDER BY
        CASE WHEN p_orden_col = 'numero_documento'   AND v_dir = 'ASC'  THEN v.numero_documento END ASC,
        CASE WHEN p_orden_col = 'numero_documento'   AND v_dir = 'DESC' THEN v.numero_documento END DESC,
        CASE WHEN p_orden_col = 'apellidos'          AND v_dir = 'ASC'  THEN v.apellidos END ASC,
        CASE WHEN p_orden_col = 'apellidos'          AND v_dir = 'DESC' THEN v.apellidos END DESC,
        CASE WHEN p_orden_col = 'pais_origen'        AND v_dir = 'ASC'  THEN v.pais_origen END ASC,
        CASE WHEN p_orden_col = 'pais_origen'        AND v_dir = 'DESC' THEN v.pais_origen END DESC,
        CASE WHEN p_orden_col = 'puntos_experiencia' AND v_dir = 'ASC'  THEN v.puntos_experiencia END ASC,
        CASE WHEN p_orden_col = 'puntos_experiencia' AND v_dir = 'DESC' THEN v.puntos_experiencia END DESC,
        v.apellidos ASC, v.nombres ASC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §11.10. Listar instituciones (paginado + búsqueda + orden)
--         Autor: Azael Charco (Grupo 7)
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_institucion_listar(
    p_busqueda          TEXT DEFAULT NULL,
    p_nivel_territorial TEXT DEFAULT NULL,
    p_orden_col         TEXT DEFAULT 'denominacion_oficial',
    p_orden_dir         TEXT DEFAULT 'ASC',
    p_pagina            INT  DEFAULT 1,
    p_tamano            INT  DEFAULT 20
) RETURNS TABLE(
    rif_institucional    VARCHAR,
    denominacion_oficial VARCHAR,
    nivel_territorial    VARCHAR,
    funcionario_enlace   VARCHAR,
    decreto_adscripcion  VARCHAR,
    id_cuenta            INT,
    total                BIGINT
) AS $$
DECLARE
    v_offset INT  := GREATEST(0, (p_pagina - 1) * p_tamano);
    v_dir    TEXT := CASE WHEN UPPER(p_orden_dir) = 'DESC' THEN 'DESC' ELSE 'ASC' END;
BEGIN
    RETURN QUERY
    SELECT
        i.rif_institucional,
        i.denominacion_oficial,
        i.nivel_territorial,
        i.funcionario_enlace,
        i.decreto_adscripcion,
        i.id_cuenta,
        COUNT(*) OVER() AS total
    FROM institucion i
    WHERE (p_busqueda IS NULL
           OR i.rif_institucional    ILIKE '%' || p_busqueda || '%'
           OR i.denominacion_oficial ILIKE '%' || p_busqueda || '%'
           OR i.funcionario_enlace   ILIKE '%' || p_busqueda || '%')
      AND (p_nivel_territorial IS NULL OR i.nivel_territorial = p_nivel_territorial)
    ORDER BY
        CASE WHEN p_orden_col = 'rif_institucional'    AND v_dir = 'ASC'  THEN i.rif_institucional END ASC,
        CASE WHEN p_orden_col = 'rif_institucional'    AND v_dir = 'DESC' THEN i.rif_institucional END DESC,
        CASE WHEN p_orden_col = 'denominacion_oficial' AND v_dir = 'ASC'  THEN i.denominacion_oficial END ASC,
        CASE WHEN p_orden_col = 'denominacion_oficial' AND v_dir = 'DESC' THEN i.denominacion_oficial END DESC,
        CASE WHEN p_orden_col = 'nivel_territorial'    AND v_dir = 'ASC'  THEN i.nivel_territorial END ASC,
        CASE WHEN p_orden_col = 'nivel_territorial'    AND v_dir = 'DESC' THEN i.nivel_territorial END DESC,
        i.denominacion_oficial ASC
    LIMIT p_tamano OFFSET v_offset;
END;
$$ LANGUAGE plpgsql STABLE;


-- =====================================================================
-- §12. WRAPPERS DE REPORTES
-- =====================================================================

-- ---------------------------------------------------------------------
-- §12.1. Reporte 1 — Afluencia y demanda
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_reporte_afluencia(
    p_desde DATE,
    p_hasta DATE
) RETURNS TABLE(
    nombre_parroquia VARCHAR,
    nombre_municipio VARCHAR,
    nombre_estado    VARCHAR,
    total_visitas    BIGINT,
    nivel_demanda    TEXT
) AS $$
BEGIN
    IF p_desde > p_hasta THEN
        RAISE EXCEPTION 'Rango de fechas inválido';
    END IF;
    RETURN QUERY SELECT * FROM fn_reporte_afluencia_parroquia(p_desde, p_hasta);
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §12.2. Reporte 2 — Incidencias y tiempos de respuesta
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_reporte_incidencias()
RETURNS TABLE(
    nivel_severidad            VARCHAR,
    total_incidencias          BIGINT,
    total_resueltas            BIGINT,
    tiempo_promedio_resolucion INTERVAL
) AS $$
BEGIN
    RETURN QUERY SELECT * FROM fn_reporte_incidencias_por_severidad();
END;
$$ LANGUAGE plpgsql STABLE;


-- ---------------------------------------------------------------------
-- §12.3. Reporte 3 — Calidad turística
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sp_reporte_calidad(
    p_tipo_destino  VARCHAR,   -- 'RUTA' o 'HITO'
    p_nombre_ruta   VARCHAR DEFAULT NULL,
    p_municipio_ruta VARCHAR DEFAULT NULL,
    p_estado_ruta   VARCHAR DEFAULT NULL,
    p_nombre_hito   VARCHAR DEFAULT NULL,
    p_parroquia_hito VARCHAR DEFAULT NULL,
    p_municipio_hito VARCHAR DEFAULT NULL,
    p_estado_hito   VARCHAR DEFAULT NULL
) RETURNS TABLE(
    codigo_resena    VARCHAR,
    calificacion     SMALLINT,
    indice_seguridad SMALLINT,
    opinion          TEXT,
    fecha_emision    DATE
) AS $$
BEGIN
    IF UPPER(p_tipo_destino) = 'RUTA' THEN
        RETURN QUERY SELECT * FROM fn_reporte_calidad_ruta(
            p_nombre_ruta, p_municipio_ruta, p_estado_ruta);
    ELSIF UPPER(p_tipo_destino) = 'HITO' THEN
        RETURN QUERY SELECT * FROM fn_reporte_calidad_hito(
            p_nombre_hito, p_parroquia_hito, p_municipio_hito, p_estado_hito);
    ELSE
        RAISE EXCEPTION 'Tipo de destino debe ser RUTA o HITO';
    END IF;
END;
$$ LANGUAGE plpgsql STABLE;


-- =====================================================================
-- FIN DE LA FASE 3
-- =====================================================================
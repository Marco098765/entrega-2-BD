-- =====================================================================
-- RutasVenezuela — seed_data.sql
-- Datos de prueba para TODAS las entidades.
-- Requiere: ddl.sql + constraints.sql + functions.sql + triggers.sql
--           + procedures.sql + reportes.sql + security_roles.sql
-- EJECUTAR COMO SUPERUSUARIO O COMO rutas_owner (no como rutas_app).
-- Ejecutar sobre una base vacía (después de los scripts anteriores).
-- Contraseña de todos los usuarios de prueba: pass1234
-- =====================================================================

BEGIN;

SET CONSTRAINTS ALL DEFERRED;

DO $$
DECLARE
    v_cuenta_inst1 INT;
    v_cuenta_inst2 INT;
    v_cuenta_g1    INT;
    v_cuenta_g2    INT;
    v_cuenta_c1    INT;
    v_cuenta_c2    INT;
    v_cuenta_v1    INT;
    v_cuenta_v2    INT;
    v_cuenta_v3    INT;

    v_prest_g1     INT;
    v_prest_g2     INT;
    v_prest_c1     INT;
    v_prest_c2     INT;

    v_inc2         INT;
    v_inc3         INT;
    v_inc4         INT;

    v_hoy          TIMESTAMP := CURRENT_TIMESTAMP;
    v_rec1_ini     TIMESTAMP;
    v_rec2_ini     TIMESTAMP;
BEGIN

    -- =================================================================
    -- §1. GEOGRAFÍA
    -- =================================================================
    INSERT INTO estado (nombre_estado) VALUES
        ('Distrito Capital'), ('Miranda'), ('Aragua');

    INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES
        ('Libertador', 'Distrito Capital'),
        ('Chacao',     'Miranda'),
        ('Baruta',     'Miranda'),
        ('Girardot',   'Aragua');

    INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES
        ('Catedral',      'Libertador', 'Distrito Capital'),
        ('Altagracia',    'Libertador', 'Distrito Capital'),
        ('La Candelaria', 'Libertador', 'Distrito Capital'),
        ('Chacao',        'Chacao',     'Miranda'),
        ('Las Mercedes',  'Baruta',     'Miranda'),
        ('Las Delicias',  'Girardot',   'Aragua');


    -- =================================================================
    -- §2. CATÁLOGOS
    -- =================================================================
    INSERT INTO categoria_hito (nombre_categoria, descripcion) VALUES
        ('Religioso',    'Sitios de culto y patrimonio religioso'),
        ('Historico',    'Sitios con valor histórico'),
        ('Cultural',     'Museos, teatros y centros culturales'),
        ('Natural',      'Parques y espacios naturales'),
        ('Gastronomico', 'Sitios de interés gastronómico');

    INSERT INTO nivel (nombre_nivel, puntos_requeridos, descripcion) VALUES
        ('Viajero',    0,   'Nivel inicial'),
        ('Explorador', 100, 'Ha explorado varios destinos'),
        ('Experto',    500, 'Conocedor profundo del territorio');

    INSERT INTO insignia (nombre_insignia, descripcion) VALUES
        ('Pionero',    'Primera ruta completada'),
        ('Aventurero', 'Cinco hitos visitados'),
        ('Conocedor',  'Diez evaluaciones registradas');


    -- =================================================================
    -- §3. HITOS Y HORARIOS
    -- =================================================================
    INSERT INTO hito (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        descripcion, estado_operativo, libre_acceso, estado_conservacion,
        latitud, longitud, elevacion
    ) VALUES
        ('Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
         'Plaza histórica del centro de Caracas',
         'disponible', TRUE, 'excelente',
         10.506100, -66.914600, 900.00),

        ('Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital',
         'Templo católico histórico del siglo XVII',
         'disponible', FALSE, 'bueno',
         10.506500, -66.914000, 901.00),

        ('Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital',
         'Museo dedicado a la vida de Simón Bolívar',
         'disponible', FALSE, 'excelente',
         10.513000, -66.913000, 905.00),

        ('Panteón Nacional', 'Altagracia', 'Libertador', 'Distrito Capital',
         'Recinto sagrado con restos de próceres',
         'en_restauracion', FALSE, 'regular',
         10.513500, -66.913800, 906.00),

        ('Parque Los Caobos', 'La Candelaria', 'Libertador', 'Distrito Capital',
         'Parque urbano con museos y áreas verdes',
         'disponible', TRUE, 'bueno',
         10.500000, -66.890000, 890.00);

    -- Horarios de visita (solo hitos con libre_acceso = FALSE)
    INSERT INTO horario_visita (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        dia_semana, hora_apertura, hora_cierre
    ) VALUES
        -- Catedral: L-V 08:00-17:00
        ('Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'lunes',     '08:00', '17:00'),
        ('Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'martes',    '08:00', '17:00'),
        ('Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'miercoles', '08:00', '17:00'),
        ('Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'jueves',    '08:00', '17:00'),
        ('Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', 'viernes',   '08:00', '17:00'),

        -- Museo Bolivariano: M-S 09:00-17:00
        ('Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', 'martes',    '09:00', '17:00'),
        ('Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', 'miercoles', '09:00', '17:00'),
        ('Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', 'jueves',    '09:00', '17:00'),
        ('Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', 'viernes',   '09:00', '17:00'),
        ('Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', 'sabado',    '09:00', '17:00'),

        -- Panteón Nacional: L, M, V 09:00-16:00
        ('Panteón Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'lunes',  '09:00', '16:00'),
        ('Panteón Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'martes', '09:00', '16:00'),
        ('Panteón Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', 'viernes','09:00', '16:00');

    -- Categorías
    INSERT INTO hito_categoria (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_categoria
    ) VALUES
        ('Plaza Bolívar',       'Catedral',      'Libertador', 'Distrito Capital', 'Historico'),
        ('Catedral de Caracas', 'Catedral',      'Libertador', 'Distrito Capital', 'Religioso'),
        ('Catedral de Caracas', 'Catedral',      'Libertador', 'Distrito Capital', 'Historico'),
        ('Museo Bolivariano',   'Altagracia',    'Libertador', 'Distrito Capital', 'Cultural'),
        ('Museo Bolivariano',   'Altagracia',    'Libertador', 'Distrito Capital', 'Historico'),
        ('Panteón Nacional',    'Altagracia',    'Libertador', 'Distrito Capital', 'Historico'),
        ('Parque Los Caobos',   'La Candelaria', 'Libertador', 'Distrito Capital', 'Natural');

    -- Anclaje de Realidad Aumentada para Plaza Bolívar
    INSERT INTO anclaje_ra (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        nro_anclaje, latitud, longitud, altitud,
        azimut, inclinacion, rotacion,
        id_recurso_3d, radio_activacion_m, escala
    ) VALUES (
        'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
        1, 10.506100, -66.914600, 3.00,
        45.00, 15.00, 0.00,
        'recurso_plaza_bolivar_v1.glb', 15.00, 1.500
    );

    -- Evento y su asociación
    INSERT INTO evento (nombre_evento, fecha_inicio, descripcion, tipo_actividad, fecha_fin) VALUES
        ('Feria Histórica 2026', '2026-04-15',
         'Feria cultural en el centro histórico', 'Feria', '2026-04-20');

    INSERT INTO hito_evento (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        nombre_evento, fecha_inicio_evento
    ) VALUES (
        'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
        'Feria Histórica 2026', '2026-04-15'
    );


    -- =================================================================
    -- §4. VÍAS Y TRAMOS
    -- =================================================================
    -- Vía 1: Avenida Bolívar (operativa)
    INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
    VALUES ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 'avenida', 'operativa');

    INSERT INTO tramo_via (
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo,
        longitud_m, condicion_terreno, tiene_escalinata,
        origen_latitud, origen_longitud, origen_elevacion,
        destino_latitud, destino_longitud, destino_elevacion,
        nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia
    ) VALUES
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 1,
         800.00, 'asfalto', FALSE,
         10.510000, -66.910000, 900.00,
         10.506000, -66.910000, 900.00,
         'Catedral', 'Libertador', 'Distrito Capital'),

        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 2,
         600.00, 'asfalto', FALSE,
         10.506000, -66.910000, 900.00,
         10.503000, -66.910000, 900.00,
         'Altagracia', 'Libertador', 'Distrito Capital');

    INSERT INTO tramo_via_modo (
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, modo_permitido
    ) VALUES
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 1, 'a_pie'),
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 1, 'vehiculo_adaptado'),
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 2, 'a_pie');

    -- Vía 2: Avenida Francisco de Miranda (operativa)
    INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
    VALUES ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 'avenida', 'operativa');

    INSERT INTO tramo_via (
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo,
        longitud_m, condicion_terreno, tiene_escalinata,
        origen_latitud, origen_longitud, origen_elevacion,
        destino_latitud, destino_longitud, destino_elevacion,
        nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia
    ) VALUES (
        'Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1,
        1200.00, 'asfalto', FALSE,
        10.495000, -66.850000, 880.00,
        10.490000, -66.850000, 880.00,
        'Chacao', 'Chacao', 'Miranda'
    );

    INSERT INTO tramo_via_modo (
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, modo_permitido
    ) VALUES
        ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1, 'a_pie'),
        ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1, 'vehiculo_adaptado'),
        ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1, 'transporte_publico');

    -- Vía 3: Calle Real de Sabana Grande (cierre_parcial)
    INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo)
    VALUES ('Calle Real de Sabana Grande', 'Baruta', 'Miranda', 'calle', 'cierre_parcial');

    INSERT INTO tramo_via (
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo,
        longitud_m, condicion_terreno, tiene_escalinata,
        origen_latitud, origen_longitud, origen_elevacion,
        destino_latitud, destino_longitud, destino_elevacion,
        nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia
    ) VALUES (
        'Calle Real de Sabana Grande', 'Baruta', 'Miranda', 1,
        900.00, 'concreto', FALSE,
        10.490000, -66.870000, 870.00,
        10.487000, -66.870000, 870.00,
        'Las Mercedes', 'Baruta', 'Miranda'
    );

    INSERT INTO tramo_via_modo (
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, modo_permitido
    ) VALUES
        ('Calle Real de Sabana Grande', 'Baruta', 'Miranda', 1, 'a_pie');


    -- =================================================================
    -- §5. PARADAS DE TRANSPORTE
    -- =================================================================
    INSERT INTO parada_transporte (
        cod_terminal, nombre, modalidad, tarifa_basica,
        nivel_accesibilidad, estado_disponibilidad,
        frecuencia_paso_min, aforo_maximo,
        latitud, longitud, elevacion,
        hora_apertura, hora_cierre,
        tiene_techo, tiene_iluminacion, tiene_taquilla,
        tiene_vigilancia, tiene_estacionamiento, tiene_resguardo_bicicletas
    ) VALUES
        ('P-BELLAS', 'Metro Bellas Artes', 'metro', 0.50,
         'total', 'activa', 5, 500,
         10.506000, -66.913000, 900.00, '05:00', '23:00',
         TRUE, TRUE, TRUE, TRUE, FALSE, FALSE),

        ('P-CHACAO', 'Metro Chacao', 'metro', 0.50,
         'total', 'activa', 4, 600,
         10.495000, -66.850000, 880.00, '05:00', '23:00',
         TRUE, TRUE, TRUE, TRUE, TRUE, TRUE),

        ('P-SABANA', 'Parada Sabana Grande', 'autobus_urbano', 0.30,
         'parcial', 'activa', 10, 40,
         10.490000, -66.870000, 870.00, '06:00', '21:00',
         TRUE, TRUE, FALSE, FALSE, FALSE, FALSE);

    INSERT INTO parada_via (cod_terminal, nombre_via, nombre_municipio, nombre_estado) VALUES
        ('P-BELLAS', 'Avenida Bolívar', 'Libertador', 'Distrito Capital'),
        ('P-CHACAO', 'Avenida Francisco de Miranda', 'Chacao', 'Miranda'),
        ('P-SABANA', 'Calle Real de Sabana Grande', 'Baruta', 'Miranda');

    INSERT INTO parada_hito (
        cod_terminal, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado
    ) VALUES
        ('P-BELLAS', 'Plaza Bolívar',       'Catedral',      'Libertador', 'Distrito Capital'),
        ('P-BELLAS', 'Catedral de Caracas', 'Catedral',      'Libertador', 'Distrito Capital'),
        ('P-CHACAO', 'Parque Los Caobos',   'La Candelaria', 'Libertador', 'Distrito Capital');


    -- =================================================================
    -- §6. ACTORES (registro atómico vía SP)
    -- =================================================================

    -- Instituciones
    v_cuenta_inst1 := sp_institucion_registrar(
        'G-20000001-1', 'Alcaldía de Caracas', 'municipal',
        'Lic. Carmen Rodríguez', 'Decreto 2024-001', 'pass1234');

    v_cuenta_inst2 := sp_institucion_registrar(
        'G-20000002-2', 'Gobernación de Miranda', 'estadal',
        'Ing. Luis Martínez', 'Decreto 2024-002', 'pass1234');

    -- Guías
    v_cuenta_g1 := sp_guia_registrar(
        'RTN-001', 'LIC-001', 'Certificación de guía turístico',
        8, 45.00, 'Caracas', 'pass1234');

    v_cuenta_g2 := sp_guia_registrar(
        'RTN-002', 'LIC-002', 'Certificación de guía turístico',
        5, 40.00, 'Caracas', 'pass1234');

    -- Comercios
    v_cuenta_c1 := sp_comercio_registrar(
        'J-30000001-1', 'Restaurante El Ávila, C.A.', 'gastronomico', 50,
        'PS-2024-001', '0134-0001-0001',
        10.506200, -66.914500, 900.00,
        'Catedral', 'Libertador', 'Distrito Capital', 'pass1234');

    v_cuenta_c2 := sp_comercio_registrar(
        'J-30000002-2', 'Café Sabana Grande, C.A.', 'gastronomico', 30,
        'PS-2024-002', '0134-0002-0002',
        10.490000, -66.870000, 870.00,
        'Las Mercedes', 'Baruta', 'Miranda', 'pass1234');

    -- Visitantes
    v_cuenta_v1 := sp_visitante_registrar(
        'cedula', 'V-12345678', 'Juan', 'Pérez', 'Venezuela', 'español',
        '0414-1234567', 'O+', 'pass1234');

    v_cuenta_v2 := sp_visitante_registrar(
        'cedula', 'V-23456789', 'María', 'González', 'Venezuela', 'español',
        '0414-2345678', 'A+', 'pass1234');

    v_cuenta_v3 := sp_visitante_registrar(
        'pasaporte', 'PA-987654', 'Pedro', 'Rodríguez', 'Colombia', 'español',
        '0414-3456789', 'B+', 'pass1234');


    -- =================================================================
    -- §7. ATRIBUTOS MULTIVALUADOS Y HORARIOS DE ACTORES
    -- =================================================================
    -- Recuperar id_prestador de guías y comercios
    SELECT id_prestador INTO v_prest_g1 FROM guia
        WHERE nro_rtn = 'RTN-001' AND codigo_licencia = 'LIC-001';
    SELECT id_prestador INTO v_prest_g2 FROM guia
        WHERE nro_rtn = 'RTN-002' AND codigo_licencia = 'LIC-002';
    SELECT id_prestador INTO v_prest_c1 FROM comercio WHERE rif = 'J-30000001-1';
    SELECT id_prestador INTO v_prest_c2 FROM comercio WHERE rif = 'J-30000002-2';

    -- Especialidades e idiomas
    INSERT INTO guia_especialidad (nro_rtn, codigo_licencia, especialidad) VALUES
        ('RTN-001', 'LIC-001', 'Historia colonial'),
        ('RTN-001', 'LIC-001', 'Patrimonio'),
        ('RTN-002', 'LIC-002', 'Ecoturismo');

    INSERT INTO guia_idioma (nro_rtn, codigo_licencia, idioma) VALUES
        ('RTN-001', 'LIC-001', 'español'),
        ('RTN-001', 'LIC-001', 'inglés'),
        ('RTN-002', 'LIC-002', 'español');

    -- Horarios de comercios
    INSERT INTO comercio_horario (rif, dia_semana, hora_apertura, hora_cierre) VALUES
        ('J-30000001-1', 'lunes',     '11:00', '22:00'),
        ('J-30000001-1', 'martes',    '11:00', '22:00'),
        ('J-30000001-1', 'miercoles', '11:00', '22:00'),
        ('J-30000001-1', 'jueves',    '11:00', '22:00'),
        ('J-30000001-1', 'viernes',   '11:00', '23:00'),
        ('J-30000001-1', 'sabado',    '11:00', '23:00'),
        ('J-30000002-2', 'lunes',     '07:00', '19:00'),
        ('J-30000002-2', 'martes',    '07:00', '19:00'),
        ('J-30000002-2', 'miercoles', '07:00', '19:00'),
        ('J-30000002-2', 'jueves',    '07:00', '19:00'),
        ('J-30000002-2', 'viernes',   '07:00', '19:00');

    -- Accesibilidad de visitantes
    INSERT INTO visitante_accesibilidad (
        tipo_documento, numero_documento, necesidad_accesibilidad
    ) VALUES
        ('cedula', 'V-23456789', 'Silla de ruedas');


    -- =================================================================
    -- §8. RELACIONES INSTITUCIÓN ↔ HITO/VÍA
    -- =================================================================
    INSERT INTO hito_institucion (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, rif_institucional
    ) VALUES
        ('Plaza Bolívar',       'Catedral',   'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Catedral de Caracas', 'Catedral',   'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Museo Bolivariano',   'Altagracia', 'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Parque Los Caobos',   'La Candelaria', 'Libertador', 'Distrito Capital', 'G-20000002-2');

    INSERT INTO via_institucion (
        nombre_via, nombre_municipio, nombre_estado, rif_institucional
    ) VALUES
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 'G-20000002-2');


    -- =================================================================
    -- §9. RUTAS Y PASOS
    -- =================================================================
    -- Ruta 1: Histórica Centro (fija)
    INSERT INTO ruta (
        nombre_ruta, nombre_municipio, nombre_estado,
        descripcion, mejor_horario_inicio, nivel_dificultad
    ) VALUES
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital',
         'Recorrido por el casco histórico de Caracas', '09:00', 'facil');

    INSERT INTO ruta_fija (
        nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora
    ) VALUES
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 'G-20000001-1');

    INSERT INTO paso_ruta (
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
        nro_orden, modo_traslado, tiempo_estimado_min,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
        cod_terminal
    ) VALUES
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 1,
         'a_pie', 10, 'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital', NULL),
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 2,
         'a_pie', 5, 'Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', NULL),
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 3,
         'a_pie', 15, 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', NULL);

    INSERT INTO paso_ruta_tramo (
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden,
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, orden_tramo
    ) VALUES
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 1,
         'Avenida Bolívar', 'Libertador', 'Distrito Capital', 1, 1),
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 2,
         'Avenida Bolívar', 'Libertador', 'Distrito Capital', 2, 1);

    -- Ruta 2: Bellas Artes (fija)
    INSERT INTO ruta (
        nombre_ruta, nombre_municipio, nombre_estado,
        descripcion, mejor_horario_inicio, nivel_dificultad
    ) VALUES
        ('Ruta Bellas Artes', 'Libertador', 'Distrito Capital',
         'Paseo cultural por museos', '10:00', 'moderado');

    INSERT INTO ruta_fija (
        nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora
    ) VALUES
        ('Ruta Bellas Artes', 'Libertador', 'Distrito Capital', 'G-20000001-1');

    INSERT INTO paso_ruta (
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
        nro_orden, modo_traslado, tiempo_estimado_min,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
        cod_terminal
    ) VALUES
        ('Ruta Bellas Artes', 'Libertador', 'Distrito Capital', 1,
         'a_pie', 20, 'Parque Los Caobos', 'La Candelaria', 'Libertador', 'Distrito Capital', NULL),
        ('Ruta Bellas Artes', 'Libertador', 'Distrito Capital', 2,
         'a_pie', 25, 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', NULL);

    -- Ruta 3: Personal de Juan (dinámica)
    INSERT INTO ruta (
        nombre_ruta, nombre_municipio, nombre_estado,
        descripcion, mejor_horario_inicio, nivel_dificultad
    ) VALUES
        ('Ruta Personal Juan', 'Libertador', 'Distrito Capital',
         'Ruta personalizada por el visitante', '08:00', 'facil');

    INSERT INTO ruta_dinamica (
        nombre_ruta, nombre_municipio, nombre_estado,
        fecha_creacion, tipo_documento, numero_documento
    ) VALUES
        ('Ruta Personal Juan', 'Libertador', 'Distrito Capital',
         CURRENT_TIMESTAMP, 'cedula', 'V-12345678');

    INSERT INTO paso_ruta (
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
        nro_orden, modo_traslado, tiempo_estimado_min,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
        cod_terminal
    ) VALUES
        ('Ruta Personal Juan', 'Libertador', 'Distrito Capital', 1,
         'a_pie', 10, 'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital', NULL);

    -- Adscripción de guías a rutas
    INSERT INTO guia_ruta (
        nro_rtn, codigo_licencia, nombre_ruta, nombre_municipio, nombre_estado
    ) VALUES
        ('RTN-001', 'LIC-001', 'Ruta Histórica Centro', 'Libertador', 'Distrito Capital'),
        ('RTN-002', 'LIC-002', 'Ruta Bellas Artes',     'Libertador', 'Distrito Capital');


    -- =================================================================
    -- §10. EXPERIENCIAS PROMOCIONALES
    -- =================================================================
    INSERT INTO experiencia_promocional (
        titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
        porcentaje_descuento, fecha_vencimiento, codigo_promocional,
        rif_comercio, nro_rtn_guia, codigo_licencia_guia,
        nombre_ruta, nombre_municipio, nombre_estado
    ) VALUES
        ('Tour Histórico Centro', '2026-01-01',
         'Tour guiado por el centro histórico', 50.00, 20, 10.00,
         '2026-12-31', 'TOURHIST2026',
         'J-30000001-1', 'RTN-001', 'LIC-001',
         'Ruta Histórica Centro', 'Libertador', 'Distrito Capital'),

        ('Café & Historia', '2026-06-01',
         'Café + recorrido cultural', 35.00, 15, 15.00,
         '2026-12-31', 'CAFEHIST2026',
         'J-30000002-2', 'RTN-002', 'LIC-002',
         'Ruta Bellas Artes', 'Libertador', 'Distrito Capital');

    INSERT INTO experiencia_hito (
        titulo, fecha_activacion, nombre_hito, nombre_parroquia,
        nombre_municipio, nombre_estado
    ) VALUES
        ('Tour Histórico Centro', '2026-01-01',
         'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital'),
        ('Tour Histórico Centro', '2026-01-01',
         'Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital'),
        ('Café & Historia', '2026-06-01',
         'Parque Los Caobos', 'La Candelaria', 'Libertador', 'Distrito Capital');

    INSERT INTO experiencia_servicio (titulo, fecha_activacion, rif_comercio) VALUES
        ('Tour Histórico Centro', '2026-01-01', 'J-30000001-1'),
        ('Café & Historia',       '2026-06-01', 'J-30000002-2');


    -- =================================================================
    -- §11. RECORRIDOS Y VISITAS (historial)
    -- =================================================================
    v_rec1_ini := v_hoy - INTERVAL '2 days';
    v_rec2_ini := v_hoy - INTERVAL '1 day';

    INSERT INTO recorrido (
        tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
        fecha_hora_inicio, fecha_hora_fin, completado
    ) VALUES
        ('cedula', 'V-12345678', 'Ruta Histórica Centro', 'Libertador', 'Distrito Capital',
         v_rec1_ini, v_rec1_ini + INTERVAL '45 minutes', TRUE),
        ('cedula', 'V-12345678', 'Ruta Bellas Artes', 'Libertador', 'Distrito Capital',
         v_rec2_ini, v_rec2_ini + INTERVAL '60 minutes', TRUE);

    INSERT INTO visita_hito (
        tipo_documento, numero_documento, nombre_hito, nombre_parroquia,
        nombre_municipio, nombre_estado, fecha_hora_visita, completada
    ) VALUES
        ('cedula', 'V-12345678', 'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
         v_rec1_ini, TRUE),
        ('cedula', 'V-12345678', 'Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital',
         v_rec1_ini + INTERVAL '10 minutes', TRUE),
        ('cedula', 'V-12345678', 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital',
         v_rec1_ini + INTERVAL '30 minutes', TRUE),
        ('cedula', 'V-23456789', 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital',
         v_hoy - INTERVAL '5 days', TRUE),
        ('pasaporte', 'PA-987654', 'Parque Los Caobos', 'La Candelaria', 'Libertador', 'Distrito Capital',
         v_hoy - INTERVAL '3 days', TRUE);


    -- =================================================================
    -- §12. CREDENCIALES DIGITALES
    -- =================================================================
    -- Emitida (futura, Plaza Bolívar - libre_acceso)
    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_visita, monto_abonado,
        cantidad_beneficiarios, estado_pase,
        tipo_documento, numero_documento,
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        id_prestador
    ) VALUES (
        'CRED-V1-PLAZA-001', v_hoy + INTERVAL '10 days', 10.00,
        2, 'emitido',
        'cedula', 'V-12345678',
        'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
        v_prest_g1
    );

    -- Canjeada (2026-11-27 = viernes 10:00, dentro de horario Catedral 08:00-17:00)
    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_visita, monto_abonado,
        cantidad_beneficiarios, estado_pase, fecha_hora_canje,
        tipo_documento, numero_documento,
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        id_prestador
    ) VALUES (
        'CRED-V1-CATEDRAL-001',
        '2026-11-27 09:00:00'::timestamp, 25.00,
        1, 'canjeado', '2026-11-27 10:00:00'::timestamp,
        'cedula', 'V-12345678',
        'Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital',
        v_prest_g1
    );


    -- =================================================================
    -- §13. INCIDENCIAS (4 estados distintos)
    -- =================================================================

    -- 13.1. Preliminar (visitante v2)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion,
        descripcion, tipo_incidencia, estado_reporte, nivel_severidad,
        id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        v_hoy - INTERVAL '1 day', CURRENT_DATE + 30,
        'Falta de iluminación en la plaza durante la noche',
        'falla_suministro', 'preliminar', 'bajo',
        v_cuenta_v2,
        'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital'
    );

    -- 13.2. Activa con prórroga (reportada por v3 sobre tramo de vía)
    v_inc2 := sp_incidencia_reportar(
        v_cuenta_v3, CURRENT_DATE - 10,
        'Derrumbe parcial en la calzada',
        'derrumbe', 'critico',
        NULL, NULL, NULL, NULL,
        'Avenida Bolívar', 'Libertador', 'Distrito Capital', 1);

    INSERT INTO incidencia_prorroga (
        numero_reporte, nueva_fecha_resolucion, justificacion, fecha_registro
    ) VALUES (
        v_inc2, CURRENT_DATE + 30,
        'Se requiere maquinaria especializada que llegará en 3 semanas',
        v_hoy
    );

    PERFORM sp_incidencia_confirmar(v_inc2, 'G-20000001-1', 'critico');

    -- 13.3. Resuelta (v1 reporta, Alcaldía confirma y cierra)
    v_inc3 := sp_incidencia_reportar(
        v_cuenta_v1, CURRENT_DATE + 15,
        'Filtración en el techo del museo',
        'restauracion', 'medio',
        'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital',
        NULL, NULL, NULL, NULL);

    PERFORM sp_incidencia_confirmar(v_inc3, 'G-20000001-1', NULL);
    PERFORM sp_incidencia_cerrar(v_inc3, 'G-20000001-1');

    -- 13.4. Rechazada (v1 reporta, Gobernación rechaza)
    v_inc4 := sp_incidencia_reportar(
        v_cuenta_v1, CURRENT_DATE + 7,
        'Reporte sin fundamento aparente',
        'otro', 'bajo',
        NULL, NULL, NULL, NULL,
        'Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1);

    PERFORM sp_incidencia_rechazar(v_inc4, 'G-20000002-2');


    -- =================================================================
    -- §14. EVALUACIONES (R-E: existen recorridos/visitas previos)
    -- =================================================================

    -- Ruta Histórica Centro: el visitante v1 la completó
    PERFORM sp_evaluacion_registrar(
        'cedula', 'V-12345678', 5, 4,
        'Excelente recorrido, muy bien guiado',
        'Ruta Histórica Centro', 'Libertador', 'Distrito Capital',
        NULL, NULL, NULL, NULL);

    -- Ruta Bellas Artes: el visitante v1 la completó
    PERFORM sp_evaluacion_registrar(
        'cedula', 'V-12345678', 4, 5,
        'Muy buena, aunque podría mejorar el tiempo de espera',
        'Ruta Bellas Artes', 'Libertador', 'Distrito Capital',
        NULL, NULL, NULL, NULL);

    -- Hito Plaza Bolívar: el visitante v1 lo visitó
    PERFORM sp_evaluacion_registrar(
        'cedula', 'V-12345678', 5, 5,
        'Impecable, muy segura',
        NULL, NULL, NULL,
        'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital');

    -- Hito Museo Bolivariano: el visitante v2 lo visitó
    PERFORM sp_evaluacion_registrar(
        'cedula', 'V-23456789', 3, 3,
        'Interesante pero necesita mantenimiento',
        NULL, NULL, NULL,
        'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital');


    -- =================================================================
    -- §15. BILLETERA Y MOVIMIENTOS
    -- =================================================================
    PERFORM sp_billetera_movimiento_registrar(
        'cedula', 'V-12345678', 100.00, 'recarga');
    PERFORM sp_billetera_movimiento_registrar(
        'cedula', 'V-12345678', 30.00, 'pago');


    -- =================================================================
    -- §16. GAMIFICACIÓN
    -- =================================================================
    -- Puntos manuales para demostrar el nivel Explorador (100 pts)
    UPDATE visitante
       SET puntos_experiencia = 150
     WHERE tipo_documento = 'cedula'
       AND numero_documento = 'V-12345678';

    PERFORM sp_visitante_acreditar_nivel('cedula', 'V-12345678');

    -- Insignia Pionero
    INSERT INTO visitante_insignia (
        tipo_documento, numero_documento, nombre_insignia, fecha_obtencion
    ) VALUES (
        'cedula', 'V-12345678', 'Pionero', v_rec1_ini
    );

END $$;

COMMIT;
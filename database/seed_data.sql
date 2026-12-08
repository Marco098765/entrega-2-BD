-- =====================================================================
-- RutasVenezuela — seed_data.sql
-- Datos de prueba masivos y realistas para TODAS las entidades.
-- Requiere: ddl.sql + constraints.sql + functions.sql + triggers.sql
--           + procedures.sql + reportes.sql + views.sql + security_roles.sql
-- EJECUTAR COMO SUPERUSUARIO O COMO rutas_owner (no como rutas_app).
-- Ejecutar sobre una base vacía (después de los scripts anteriores).
-- Contraseña de todos los usuarios de prueba: pass1234
-- =====================================================================

BEGIN;

DO $$
DECLARE
    -- Variables para IDs de cuentas y prestadores
    v_cuenta_inst1 INT;
    v_cuenta_inst2 INT;
    v_cuenta_g1    INT;
    v_cuenta_g2    INT;
    v_cuenta_g3    INT;
    v_cuenta_c1    INT;
    v_cuenta_c2    INT;
    v_cuenta_c3    INT;
    v_cuenta_v1    INT;
    v_cuenta_v2    INT;
    v_cuenta_v3    INT;
    v_cuenta_v4    INT;
    v_cuenta_v5    INT;

    v_prest_g1     INT;
    v_prest_g2     INT;
    v_prest_g3     INT;
    v_prest_c1     INT;
    v_prest_c2     INT;
    v_prest_c3     INT;

    v_inc1         INT;
    v_inc2         INT;
    v_inc3         INT;
    v_inc4         INT;
    v_inc5         INT;

    v_hoy          TIMESTAMP := CURRENT_TIMESTAMP;
    v_rec1_ini     TIMESTAMP;
    v_rec2_ini     TIMESTAMP;
    v_rec3_ini     TIMESTAMP;
    v_rec4_ini     TIMESTAMP;
    v_rec5_ini     TIMESTAMP;
BEGIN

    -- =================================================================
    -- §1. GEOGRAFÍA (5 Estados, 10 Municipios, 15 Parroquias)
    -- =================================================================
    INSERT INTO estado (nombre_estado) VALUES
        ('Distrito Capital'), ('Miranda'), ('Aragua'), ('Carabobo'), ('La Guaira');

    INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES
        ('Libertador', 'Distrito Capital'),
        ('Chacao',     'Miranda'),
        ('Baruta',     'Miranda'),
        ('Sucre',      'Miranda'),
        ('Girardot',   'Aragua'),
        ('Mario Briceño Iragorry', 'Aragua'),
        ('Valencia',   'Carabobo'),
        ('Naguanagua', 'Carabobo'),
        ('Vargas',     'La Guaira'),
        ('Carlos Soublette', 'La Guaira');

    INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES
        ('Catedral',       'Libertador', 'Distrito Capital'),
        ('Altagracia',     'Libertador', 'Distrito Capital'),
        ('La Candelaria',  'Libertador', 'Distrito Capital'),
        ('San Juan',       'Libertador', 'Distrito Capital'),
        ('El Recreo',      'Libertador', 'Distrito Capital'),
        ('Chacao',         'Chacao',     'Miranda'),
        ('Baruta',         'Baruta',     'Miranda'),
        ('Las Mercedes',   'Baruta',     'Miranda'),
        ('Petare',         'Sucre',      'Miranda'),
        ('Caucagua',       'Sucre',      'Miranda'),
        ('Maracay',        'Girardot',   'Aragua'),
        ('Las Delicias',   'Girardot',   'Aragua'),
        ('El Limón',       'Mario Briceño Iragorry', 'Aragua'),
        ('Valencia',       'Valencia',   'Carabobo'),
        ('La Guaira',      'Vargas',     'La Guaira');

    -- =================================================================
    -- §2. CATÁLOGOS
    -- =================================================================
    INSERT INTO categoria_hito (nombre_categoria, descripcion) VALUES
        ('Religioso',     'Sitios de culto y patrimonio religioso'),
        ('Historico',     'Sitios con valor histórico'),
        ('Cultural',      'Museos, teatros y centros culturales'),
        ('Natural',       'Parques y espacios naturales'),
        ('Gastronomico',  'Sitios de interés gastronómico'),
        ('Arqueologico',  'Sitios arqueológicos y patrimoniales'),
        ('Recreativo',    'Espacios de recreación y esparcimiento');

    INSERT INTO nivel (nombre_nivel, puntos_requeridos, descripcion) VALUES
        ('Viajero',     0,   'Nivel inicial - Bienvenido a RutasVenezuela'),
        ('Explorador',  100, 'Ha explorado varios destinos'),
        ('Aventurero',  250, 'Espíritu explorador sin límites'),
        ('Experto',     500, 'Conocedor profundo del territorio'),
        ('Leyenda',    1000, 'Nombre recordado en cada rincón del país');

    INSERT INTO insignia (nombre_insignia, descripcion) VALUES
        ('Pionero',        'Primera ruta completada'),
        ('Aventurero',     'Cinco hitos visitados'),
        ('Conocedor',      'Diez evaluaciones registradas'),
        ('Fotografo',      'Cien fotos compartidas'),
        ('Embajador',      'Cincuenta referidos exitosos');

    -- =================================================================
    -- §3. HITOS Y HORARIOS (20 Hitos con categorías y horarios)
    -- =================================================================
    INSERT INTO hito (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        descripcion, estado_operativo, libre_acceso, estado_conservacion,
        latitud, longitud, elevacion
    ) VALUES
        -- Distrito Capital
        ('Plaza Bolívar',           'Catedral',      'Libertador', 'Distrito Capital', 'Plaza histórica del centro de Caracas',                    'disponible', TRUE,  'excelente', 10.506100, -66.914600,  900.00),
        ('Catedral de Caracas',     'Catedral',      'Libertador', 'Distrito Capital', 'Templo católico histórico del siglo XVII',                  'disponible', FALSE, 'bueno',     10.506500, -66.914000,  901.00),
        ('Museo Bolivariano',       'Altagracia',    'Libertador', 'Distrito Capital', 'Museo dedicado a la vida de Simón Bolívar',                 'disponible', FALSE, 'excelente', 10.513000, -66.913000,  905.00),
        ('Panteón Nacional',        'Altagracia',    'Libertador', 'Distrito Capital', 'Recinto sagrado con restos de próceres',                    'en_restauracion', FALSE, 'regular',   10.513500, -66.913800,  906.00),
        ('Parque Los Caobos',       'La Candelaria', 'Libertador', 'Distrito Capital', 'Parque urbano con museos y áreas verdes',                   'disponible', TRUE,  'bueno',     10.500000, -66.890000,  890.00),
        ('Teatro Municipal',        'San Juan',      'Libertador', 'Distrito Capital', 'Teatro histórico de ópera y ballet',                        'disponible', FALSE, 'excelente', 10.505000, -66.910000,  895.00),
        ('Casa Natal del Libertador','La Candelaria', 'Libertador', 'Distrito Capital', 'Lugar de nacimiento de Simón Bolívar',                   'disponible', FALSE, 'excelente', 10.504000, -66.912000,  898.00),
        ('Parque del Este',         'El Recreo',     'Libertador', 'Distrito Capital', 'Gran parque urbano con lago y zoológico',                  'disponible', TRUE,  'bueno',     10.485000, -66.850000,  920.00),

        -- Miranda
        ('Parque Nacional Waraira Repano','Chacao',    'Chacao',     'Miranda',       'Parque nacional El Ávila',                              'disponible', FALSE, 'excelente', 10.530000, -66.850000, 1800.00),
        ('Plaza Altamira',          'Chacao',        'Chacao',     'Miranda',       'Plaza comercial y punto de encuentro',                      'disponible', TRUE,  'excelente', 10.500000, -66.840000,  950.00),
        ('Centro Comercial Sambil', 'Chacao',        'Chacao',     'Miranda',       'Centro comercial de gran afluencia',                        'disponible', TRUE,  'excelente', 10.495000, -66.855000,  940.00),
        ('Hotel Humboldt',          'Baruta',        'Baruta',     'Miranda',       'Hotel histórico en la cima del teleférico',                 'disponible', FALSE, 'bueno',     10.511900, -66.815600, 2100.00),
        ('Pico Naiguatá',           'Petare',        'Sucre',      'Miranda',       'Pico más alto de la cordillera de la Costa',                'disponible', TRUE,  'excelente', 10.566700, -66.766700, 2765.00),

        -- Aragua
        ('Plaza Bolívar de Maracay','Maracay',       'Girardot',   'Aragua',        'Plaza principal de la ciudad jardín',                       'disponible', TRUE,  'bueno',     10.246900, -67.595800,  440.00),
        ('Catedral de Maracay',     'Maracay',       'Girardot',   'Aragua',        'Catedral moderna de estilo neoclásico',                     'disponible', FALSE, 'excelente', 10.247000, -67.596000,  441.00),
        ('Hacienda Cacao Chuao',    'Las Delicias',  'Girardot',   'Aragua',        'Hacienda cacaotera histórica con tours guiados',            'disponible', FALSE, 'bueno',     10.450000, -67.600000,  200.00),
        ('Parque Henri Pittier',    'El Limón',      'Mario Briceño Iragorry','Aragua','Parque nacional más antiguo de Venezuela',              'disponible', FALSE, 'excelente', 10.300000, -67.600000,  50.00),

        -- Carabobo
        ('Plaza Bolívar Valencia',  'Valencia',      'Valencia',   'Carabobo',      'Plaza histórica del centro de Valencia',                   'disponible', FALSE,  'bueno',     10.180000, -68.000000,  460.00),

        -- La Guaira
        ('Plaza Bolívar La Guaira', 'La Guaira',     'Vargas',     'La Guaira',     'Plaza principal de La Guaira',                            'disponible', FALSE,  'bueno',     10.600000, -66.930000,  10.00),
        ('Cayo de Agua',            'La Guaira',     'Vargas',     'La Guaira',     'Cayo paradisíaco en Los Roques',                          'disponible', TRUE,  'excelente', 11.800000, -66.750000,  0.00);

    -- Horarios de visita (solo hitos con libre_acceso = FALSE)
    INSERT INTO horario_visita (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        dia_semana, hora_apertura, hora_cierre
    ) VALUES
        -- Catedral de Caracas: L-V 08:00-17:00
        ('Catedral de Caracas',     'Catedral',      'Libertador', 'Distrito Capital', 'lunes',     '08:00', '17:00'),
        ('Catedral de Caracas',     'Catedral',      'Libertador', 'Distrito Capital', 'martes',    '08:00', '17:00'),
        ('Catedral de Caracas',     'Catedral',      'Libertador', 'Distrito Capital', 'miercoles', '08:00', '17:00'),
        ('Catedral de Caracas',     'Catedral',      'Libertador', 'Distrito Capital', 'jueves',    '08:00', '17:00'),
        ('Catedral de Caracas',     'Catedral',      'Libertador', 'Distrito Capital', 'viernes',   '08:00', '17:00'),

        -- Museo Bolivariano: M-S 09:00-17:00
        ('Museo Bolivariano',       'Altagracia',    'Libertador', 'Distrito Capital', 'martes',    '09:00', '17:00'),
        ('Museo Bolivariano',       'Altagracia',    'Libertador', 'Distrito Capital', 'miercoles', '09:00', '17:00'),
        ('Museo Bolivariano',       'Altagracia',    'Libertador', 'Distrito Capital', 'jueves',    '09:00', '17:00'),
        ('Museo Bolivariano',       'Altagracia',    'Libertador', 'Distrito Capital', 'viernes',   '09:00', '17:00'),
        ('Museo Bolivariano',       'Altagracia',    'Libertador', 'Distrito Capital', 'sabado',    '09:00', '17:00'),

        -- Panteón Nacional: L, M, V 09:00-16:00
        ('Panteón Nacional',        'Altagracia',    'Libertador', 'Distrito Capital', 'lunes',     '09:00', '16:00'),
        ('Panteón Nacional',        'Altagracia',    'Libertador', 'Distrito Capital', 'martes',    '09:00', '16:00'),
        ('Panteón Nacional',        'Altagracia',    'Libertador', 'Distrito Capital', 'viernes',   '09:00', '16:00'),

        -- Teatro Municipal: M-V 10:00-18:00
        ('Teatro Municipal',        'San Juan',      'Libertador', 'Distrito Capital', 'martes',    '10:00', '18:00'),
        ('Teatro Municipal',        'San Juan',      'Libertador', 'Distrito Capital', 'miercoles', '10:00', '18:00'),
        ('Teatro Municipal',        'San Juan',      'Libertador', 'Distrito Capital', 'jueves',    '10:00', '18:00'),
        ('Teatro Municipal',        'San Juan',      'Libertador', 'Distrito Capital', 'viernes',   '10:00', '18:00'),

        -- Casa Natal del Libertador: M-S 09:00-16:00
        ('Casa Natal del Libertador','La Candelaria', 'Libertador','Distrito Capital','martes',    '09:00', '16:00'),
        ('Casa Natal del Libertador','La Candelaria', 'Libertador','Distrito Capital','miercoles', '09:00', '16:00'),
        ('Casa Natal del Libertador','La Candelaria', 'Libertador','Distrito Capital','jueves',    '09:00', '16:00'),
        ('Casa Natal del Libertador','La Candelaria', 'Libertador','Distrito Capital','viernes',   '09:00', '16:00'),
        ('Casa Natal del Libertador','La Candelaria', 'Libertador','Distrito Capital','sabado',    '09:00', '16:00'),

        -- Parque Nacional Waraira Repano: L-D 07:00-17:00
        ('Parque Nacional Waraira Repano','Chacao', 'Chacao', 'Miranda', 'lunes',     '07:00', '17:00'),
        ('Parque Nacional Waraira Repano','Chacao', 'Chacao', 'Miranda', 'martes',    '07:00', '17:00'),
        ('Parque Nacional Waraira Repano','Chacao', 'Chacao', 'Miranda', 'miercoles', '07:00', '17:00'),
        ('Parque Nacional Waraira Repano','Chacao', 'Chacao', 'Miranda', 'jueves',    '07:00', '17:00'),
        ('Parque Nacional Waraira Repano','Chacao', 'Chacao', 'Miranda', 'viernes',   '07:00', '17:00'),
        ('Parque Nacional Waraira Repano','Chacao', 'Chacao', 'Miranda', 'sabado',    '07:00', '17:00'),
        ('Parque Nacional Waraira Repano','Chacao', 'Chacao', 'Miranda', 'domingo',   '07:00', '17:00'),

        -- Hotel Humboldt: L-D 09:00-22:00
        ('Hotel Humboldt',          'Baruta',        'Baruta',     'Miranda', 'lunes',     '09:00', '22:00'),
        ('Hotel Humboldt',          'Baruta',        'Baruta',     'Miranda', 'martes',    '09:00', '22:00'),
        ('Hotel Humboldt',          'Baruta',        'Baruta',     'Miranda', 'miercoles', '09:00', '22:00'),
        ('Hotel Humboldt',          'Baruta',        'Baruta',     'Miranda', 'jueves',    '09:00', '22:00'),
        ('Hotel Humboldt',          'Baruta',        'Baruta',     'Miranda', 'viernes',   '09:00', '22:00'),
        ('Hotel Humboldt',          'Baruta',        'Baruta',     'Miranda', 'sabado',    '09:00', '22:00'),
        ('Hotel Humboldt',          'Baruta',        'Baruta',     'Miranda', 'domingo',   '09:00', '22:00'),

        -- Catedral de Maracay: L-V 08:00-16:00
        ('Catedral de Maracay',     'Maracay',       'Girardot',   'Aragua', 'lunes',     '08:00', '16:00'),
        ('Catedral de Maracay',     'Maracay',       'Girardot',   'Aragua', 'martes',    '08:00', '16:00'),
        ('Catedral de Maracay',     'Maracay',       'Girardot',   'Aragua', 'miercoles', '08:00', '16:00'),
        ('Catedral de Maracay',     'Maracay',       'Girardot',   'Aragua', 'jueves',    '08:00', '16:00'),
        ('Catedral de Maracay',     'Maracay',       'Girardot',   'Aragua', 'viernes',   '08:00', '16:00'),

        -- Hacienda Cacao Chuao: M-S 09:00-16:00
        ('Hacienda Cacao Chuao',    'Las Delicias',  'Girardot',   'Aragua', 'martes',    '09:00', '16:00'),
        ('Hacienda Cacao Chuao',    'Las Delicias',  'Girardot',   'Aragua', 'miercoles', '09:00', '16:00'),
        ('Hacienda Cacao Chuao',    'Las Delicias',  'Girardot',   'Aragua', 'jueves',    '09:00', '16:00'),
        ('Hacienda Cacao Chuao',    'Las Delicias',  'Girardot',   'Aragua', 'viernes',   '09:00', '16:00'),
        ('Hacienda Cacao Chuao',    'Las Delicias',  'Girardot',   'Aragua', 'sabado',    '09:00', '16:00'),

        -- Parque Henri Pittier: L-D 08:00-16:00
        ('Parque Henri Pittier',    'El Limón',      'Mario Briceño Iragorry','Aragua','lunes',     '08:00', '16:00'),
        ('Parque Henri Pittier',    'El Limón',      'Mario Briceño Iragorry','Aragua','martes',    '08:00', '16:00'),
        ('Parque Henri Pittier',    'El Limón',      'Mario Briceño Iragorry','Aragua','miercoles', '08:00', '16:00'),
        ('Parque Henri Pittier',    'El Limón',      'Mario Briceño Iragorry','Aragua','jueves',    '08:00', '16:00'),
        ('Parque Henri Pittier',    'El Limón',      'Mario Briceño Iragorry','Aragua','viernes',   '08:00', '16:00'),
        ('Parque Henri Pittier',    'El Limón',      'Mario Briceño Iragorry','Aragua','sabado',    '08:00', '16:00'),
        ('Parque Henri Pittier',    'El Limón',      'Mario Briceño Iragorry','Aragua','domingo',   '08:00', '16:00'),

        -- Plaza Bolívar Valencia: L-V 08:00-17:00
        ('Plaza Bolívar Valencia',  'Valencia',      'Valencia',   'Carabobo', 'lunes',     '08:00', '17:00'),
        ('Plaza Bolívar Valencia',  'Valencia',      'Valencia',   'Carabobo', 'martes',    '08:00', '17:00'),
        ('Plaza Bolívar Valencia',  'Valencia',      'Valencia',   'Carabobo', 'miercoles', '08:00', '17:00'),
        ('Plaza Bolívar Valencia',  'Valencia',      'Valencia',   'Carabobo', 'jueves',    '08:00', '17:00'),
        ('Plaza Bolívar Valencia',  'Valencia',      'Valencia',   'Carabobo', 'viernes',   '08:00', '17:00'),

        -- Plaza Bolívar La Guaira: L-V 08:00-16:00
        ('Plaza Bolívar La Guaira', 'La Guaira',     'Vargas',     'La Guaira', 'lunes',     '08:00', '16:00'),
        ('Plaza Bolívar La Guaira', 'La Guaira',     'Vargas',     'La Guaira', 'martes',    '08:00', '16:00'),
        ('Plaza Bolívar La Guaira', 'La Guaira',     'Vargas',     'La Guaira', 'miercoles', '08:00', '16:00'),
        ('Plaza Bolívar La Guaira', 'La Guaira',     'Vargas',     'La Guaira', 'jueves',    '08:00', '16:00'),
        ('Plaza Bolívar La Guaira', 'La Guaira',     'Vargas',     'La Guaira', 'viernes',   '08:00', '16:00');

    -- Categorías de hitos
    INSERT INTO hito_categoria (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_categoria
    ) VALUES
        ('Plaza Bolívar',            'Catedral',       'Libertador', 'Distrito Capital', 'Historico'),
        ('Catedral de Caracas',      'Catedral',       'Libertador', 'Distrito Capital', 'Religioso'),
        ('Catedral de Caracas',      'Catedral',       'Libertador', 'Distrito Capital', 'Historico'),
        ('Museo Bolivariano',        'Altagracia',     'Libertador', 'Distrito Capital', 'Cultural'),
        ('Museo Bolivariano',        'Altagracia',     'Libertador', 'Distrito Capital', 'Historico'),
        ('Panteón Nacional',         'Altagracia',     'Libertador', 'Distrito Capital', 'Historico'),
        ('Panteón Nacional',         'Altagracia',     'Libertador', 'Distrito Capital', 'Religioso'),
        ('Parque Los Caobos',        'La Candelaria',  'Libertador', 'Distrito Capital', 'Natural'),
        ('Parque Los Caobos',        'La Candelaria',  'Libertador', 'Distrito Capital', 'Recreativo'),
        ('Teatro Municipal',         'San Juan',       'Libertador', 'Distrito Capital', 'Cultural'),
        ('Teatro Municipal',         'San Juan',       'Libertador', 'Distrito Capital', 'Historico'),
        ('Casa Natal del Libertador','La Candelaria',  'Libertador', 'Distrito Capital', 'Historico'),
        ('Parque del Este',          'El Recreo',      'Libertador', 'Distrito Capital', 'Natural'),
        ('Parque del Este',          'El Recreo',      'Libertador', 'Distrito Capital', 'Recreativo'),
        ('Parque Nacional Waraira Repano','Chacao',    'Chacao',     'Miranda',       'Natural'),
        ('Plaza Altamira',           'Chacao',         'Chacao',     'Miranda',       'Historico'),
        ('Plaza Altamira',           'Chacao',         'Chacao',     'Miranda',       'Recreativo'),
        ('Centro Comercial Sambil',  'Chacao',         'Chacao',     'Miranda',       'Gastronomico'),
        ('Centro Comercial Sambil',  'Chacao',         'Chacao',     'Miranda',       'Recreativo'),
        ('Hotel Humboldt',           'Baruta',         'Baruta',     'Miranda',       'Historico'),
        ('Hotel Humboldt',           'Baruta',         'Baruta',     'Miranda',       'Gastronomico'),
        ('Pico Naiguatá',            'Petare',         'Sucre',      'Miranda',       'Natural'),
        ('Plaza Bolívar de Maracay', 'Maracay',        'Girardot',   'Aragua',        'Historico'),
        ('Catedral de Maracay',      'Maracay',        'Girardot',   'Aragua',        'Religioso'),
        ('Catedral de Maracay',      'Maracay',        'Girardot',   'Aragua',        'Historico'),
        ('Hacienda Cacao Chuao',     'Las Delicias',   'Girardot',   'Aragua',        'Gastronomico'),
        ('Hacienda Cacao Chuao',     'Las Delicias',   'Girardot',   'Aragua',        'Historico'),
        ('Parque Henri Pittier',     'El Limón',       'Mario Briceño Iragorry','Aragua','Natural'),
        ('Parque Henri Pittier',     'El Limón',       'Mario Briceño Iragorry','Aragua','Arqueologico'),
        ('Plaza Bolívar Valencia',   'Valencia',       'Valencia',   'Carabobo',      'Historico'),
        ('Plaza Bolívar La Guaira',  'La Guaira',      'Vargas',     'La Guaira',     'Historico'),
        ('Cayo de Agua',             'La Guaira',      'Vargas',     'La Guaira',     'Natural');

    -- Anclajes de Realidad Aumentada
    INSERT INTO anclaje_ra (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        nro_anclaje, latitud, longitud, altitud,
        azimut, inclinacion, rotacion,
        id_recurso_3d, radio_activacion_m, escala
    ) VALUES
        ('Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
         1, 10.506100, -66.914600, 3.00,
         45.00, 15.00, 0.00,
         'recurso_plaza_bolivar_v1.glb', 15.00, 1.500),
        ('Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
         2, 10.506200, -66.914500, 2.50,
         90.00, 10.00, 0.00,
         'recurso_plaza_bolivar_v2.glb', 10.00, 1.200),
        ('Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital',
         1, 10.506500, -66.914000, 5.00,
         0.00, 20.00, 0.00,
         'recurso_catedral_caracas.glb', 8.00, 1.800),
        ('Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda',
         1, 10.530000, -66.850000, 10.00,
         180.00, 5.00, 0.00,
         'recurso_avila_entrada.glb', 20.00, 2.000);

    -- Eventos
    INSERT INTO evento (nombre_evento, fecha_inicio, descripcion, tipo_actividad, fecha_fin) VALUES
        ('Feria Histórica 2026',     '2026-04-15', 'Feria cultural en el centro histórico',      'Feria',         '2026-04-20'),
        ('Festival del Cacao',       '2026-06-01', 'Festival gastronómico del cacao venezolano', 'Festival',      '2026-06-10'),
        ('Semana Santa Caracas',     '2026-03-29', 'Actividades religiosas y culturales',        'Celebración',   '2026-04-05'),
        ('Maratón Caracas 2026',     '2026-05-15', 'Maratón internacional por la ciudad',        'Deporte',       '2026-05-15'),
        ('Feria Internacional del Libro','2026-11-01','Feria del libro en el Parque Los Caobos','Feria',         '2026-11-15');

    INSERT INTO hito_evento (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        nombre_evento, fecha_inicio_evento
    ) VALUES
        ('Plaza Bolívar',            'Catedral',      'Libertador', 'Distrito Capital', 'Feria Histórica 2026',     '2026-04-15'),
        ('Catedral de Caracas',      'Catedral',      'Libertador', 'Distrito Capital', 'Feria Histórica 2026',     '2026-04-15'),
        ('Hacienda Cacao Chuao',     'Las Delicias',  'Girardot',   'Aragua',           'Festival del Cacao',         '2026-06-01'),
        ('Plaza Bolívar',            'Catedral',      'Libertador', 'Distrito Capital', 'Semana Santa Caracas',       '2026-03-29'),
        ('Parque Los Caobos',        'La Candelaria', 'Libertador', 'Distrito Capital', 'Feria Internacional del Libro','2026-11-01');

    -- =================================================================
    -- §4. VÍAS Y TRAMOS
    -- =================================================================
    INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo) VALUES
        ('Avenida Bolívar',              'Libertador', 'Distrito Capital', 'avenida',      'operativa'),
        ('Avenida Francisco de Miranda', 'Chacao',     'Miranda',          'avenida',      'operativa'),
        ('Calle Real de Sabana Grande',  'Baruta',     'Miranda',          'calle',        'cierre_parcial'),
        ('Autopista Regional del Centro','Libertador', 'Distrito Capital', 'avenida',      'operativa'),
        ('Carretera Panamericana',       'Sucre',      'Miranda',          'avenida',      'operativa'),
        ('Avenida Bolívar de Maracay',   'Girardot',   'Aragua',           'avenida',      'operativa'),
        ('Autopista Valencia',           'Valencia',   'Carabobo',         'avenida',      'operativa'),
        ('Vía La Guaira',                'Vargas',     'La Guaira',        'camineria',    'cierre_total');

    INSERT INTO tramo_via (
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo,
        longitud_m, condicion_terreno, tiene_escalinata,
        origen_latitud, origen_longitud, origen_elevacion,
        destino_latitud, destino_longitud, destino_elevacion,
        nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia
    ) VALUES
        -- Avenida Bolívar
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 1,
         800.00, 'asfalto', FALSE,
         10.510000, -66.910000, 900.00,
         10.506000, -66.910000, 900.00,
         'Catedral', 'Libertador', 'Distrito Capital'),
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 2,
         600.00, 'asfalto', FALSE,
         10.506000, -66.910000, 900.00,
         10.503000, -66.910000, 900.00,
         'Altagracia', 'Libertador', 'Distrito Capital'),
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 3,
         700.00, 'asfalto', FALSE,
         10.503000, -66.910000, 900.00,
         10.500000, -66.900000, 895.00,
         'La Candelaria', 'Libertador', 'Distrito Capital'),

        -- Avenida Francisco de Miranda
        ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1,
         1200.00, 'asfalto', FALSE,
         10.495000, -66.850000, 880.00,
         10.490000, -66.850000, 880.00,
         'Chacao', 'Chacao', 'Miranda'),

        -- Calle Real de Sabana Grande
        ('Calle Real de Sabana Grande', 'Baruta', 'Miranda', 1,
         900.00, 'concreto', FALSE,
         10.490000, -66.870000, 870.00,
         10.487000, -66.870000, 870.00,
         'Las Mercedes', 'Baruta', 'Miranda'),

        -- Autopista Regional del Centro
        ('Autopista Regional del Centro', 'Libertador', 'Distrito Capital', 1,
         1500.00, 'asfalto', FALSE,
         10.500000, -66.900000, 895.00,
         10.480000, -66.880000, 880.00,
         'El Recreo', 'Libertador', 'Distrito Capital'),

        -- Carretera Panamericana
        ('Carretera Panamericana', 'Sucre', 'Miranda', 1,
         2000.00, 'asfalto', FALSE,
         10.480000, -66.850000, 860.00,
         10.460000, -66.800000, 1000.00,
         'Petare', 'Sucre', 'Miranda'),

        -- Avenida Bolívar de Maracay
        ('Avenida Bolívar de Maracay', 'Girardot', 'Aragua', 1,
         1000.00, 'asfalto', FALSE,
         10.246900, -67.595800, 440.00,
         10.240000, -67.600000, 450.00,
         'Maracay', 'Girardot', 'Aragua'),

        -- Autopista Valencia
        ('Autopista Valencia', 'Valencia', 'Carabobo', 1,
         3000.00, 'asfalto', FALSE,
         10.180000, -68.000000, 460.00,
         10.150000, -67.980000, 470.00,
         'Valencia', 'Valencia', 'Carabobo'),

        -- Vía La Guaira (cierre_total)
        ('Vía La Guaira', 'Vargas', 'La Guaira', 1,
         500.00, 'asfalto', FALSE,
         10.600000, -66.930000, 10.00,
         10.590000, -66.940000, 20.00,
         'La Guaira', 'Vargas', 'La Guaira');

    INSERT INTO tramo_via_modo (
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, modo_permitido
    ) VALUES
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 1, 'a_pie'),
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 1, 'vehiculo_adaptado'),
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 2, 'a_pie'),
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 2, 'bicicleta'),
        ('Avenida Bolívar', 'Libertador', 'Distrito Capital', 3, 'a_pie'),
        ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1, 'a_pie'),
        ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1, 'vehiculo_adaptado'),
        ('Avenida Francisco de Miranda', 'Chacao', 'Miranda', 1, 'transporte_publico'),
        ('Calle Real de Sabana Grande', 'Baruta', 'Miranda', 1, 'a_pie'),
        ('Autopista Regional del Centro', 'Libertador', 'Distrito Capital', 1, 'a_pie'),
        ('Autopista Regional del Centro', 'Libertador', 'Distrito Capital', 1, 'vehiculo_adaptado'),
        ('Carretera Panamericana', 'Sucre', 'Miranda', 1, 'a_pie'),
        ('Carretera Panamericana', 'Sucre', 'Miranda', 1, 'vehiculo_adaptado'),
        ('Avenida Bolívar de Maracay', 'Girardot', 'Aragua', 1, 'a_pie'),
        ('Avenida Bolívar de Maracay', 'Girardot', 'Aragua', 1, 'bicicleta'),
        ('Autopista Valencia', 'Valencia', 'Carabobo', 1, 'a_pie'),
        ('Autopista Valencia', 'Valencia', 'Carabobo', 1, 'vehiculo_adaptado'),
        ('Vía La Guaira', 'Vargas', 'La Guaira', 1, 'a_pie');

    -- =================================================================
    -- §5. PARADAS DE TRANSPORTE (10 paradas)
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
        ('P-BELLAS',   'Metro Bellas Artes',      'metro',           0.50, 'total',   'activa', 5,  500, 10.506000, -66.913000, 900.00, '05:00', '23:00', TRUE, TRUE, TRUE, TRUE, FALSE, FALSE),
        ('P-CHACAO',   'Metro Chacao',            'metro',           0.50, 'total',   'activa', 4,  600, 10.495000, -66.850000, 880.00, '05:00', '23:00', TRUE, TRUE, TRUE, TRUE, TRUE,  TRUE),
        ('P-SABANA',   'Parada Sabana Grande',    'autobus_urbano',  0.30, 'parcial', 'activa', 10,  40, 10.490000, -66.870000, 870.00, '06:00', '21:00', TRUE, TRUE, FALSE, FALSE, FALSE, FALSE),
        ('P-PLAZA',    'Parada Plaza Venezuela',  'autobus_urbano',  0.30, 'total',   'activa', 8,  50, 10.500000, -66.880000, 895.00, '05:30', '22:00', TRUE, TRUE, TRUE, TRUE, FALSE, TRUE),
        ('P-PETARE',   'Terminal Petare',         'autobus_urbano',  0.40, 'parcial', 'activa', 15,  80, 10.480000, -66.850000, 860.00, '05:00', '22:00', TRUE, TRUE, TRUE, TRUE, TRUE,  FALSE),
        ('P-MARACAY',  'Terminal Maracay',        'autobus_urbano',  0.50, 'total',   'activa', 20, 100, 10.246900, -67.595800, 440.00, '05:00', '22:00', TRUE, TRUE, TRUE, TRUE, TRUE,  TRUE),
        ('P-VALENCIA', 'Terminal Valencia',       'autobus_urbano',  0.50, 'total',   'activa', 12, 120, 10.180000, -68.000000, 460.00, '05:00', '22:00', TRUE, TRUE, TRUE, TRUE, TRUE,  TRUE),
        ('P-LAGAIRA',  'Terminal La Guaira',      'autobus_urbano',  0.60, 'total',   'activa', 10,  60, 10.600000, -66.930000, 10.00,  '05:00', '21:00', TRUE, TRUE, TRUE, TRUE, FALSE, FALSE),
        ('P-TELEF',    'Teleférico Warairarepano','teleferico',       1.20, 'total',   'activa', 5,  30, 10.530000, -66.850000, 1800.00, '08:00', '17:00', TRUE, TRUE, TRUE, TRUE, FALSE, FALSE),
        ('P-CHUAO',    'Parada Hacienda Chuao',   'autobus_urbano',  0.40, 'parcial', 'activa', 30,  25, 10.450000, -67.600000, 200.00,  '07:00', '18:00', TRUE, TRUE, FALSE, FALSE, FALSE, FALSE);

    INSERT INTO parada_via (cod_terminal, nombre_via, nombre_municipio, nombre_estado) VALUES
        ('P-BELLAS',   'Avenida Bolívar',              'Libertador', 'Distrito Capital'),
        ('P-CHACAO',   'Avenida Francisco de Miranda', 'Chacao',     'Miranda'),
        ('P-SABANA',   'Calle Real de Sabana Grande',  'Baruta',     'Miranda'),
        ('P-PLAZA',    'Autopista Regional del Centro', 'Libertador','Distrito Capital'),
        ('P-PETARE',   'Carretera Panamericana',        'Sucre',     'Miranda'),
        ('P-MARACAY',  'Avenida Bolívar de Maracay',    'Girardot',  'Aragua'),
        ('P-VALENCIA', 'Autopista Valencia',            'Valencia',  'Carabobo'),
        ('P-LAGAIRA',  'Vía La Guaira',                 'Vargas',    'La Guaira'),
        ('P-TELEF',    'Avenida Francisco de Miranda',  'Chacao',    'Miranda'),
        ('P-CHUAO',    'Avenida Bolívar de Maracay',    'Girardot',  'Aragua');

    INSERT INTO parada_hito (
        cod_terminal, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado
    ) VALUES
        ('P-BELLAS',  'Plaza Bolívar',           'Catedral',       'Libertador', 'Distrito Capital'),
        ('P-BELLAS',  'Catedral de Caracas',     'Catedral',       'Libertador', 'Distrito Capital'),
        ('P-BELLAS',  'Museo Bolivariano',       'Altagracia',     'Libertador', 'Distrito Capital'),
        ('P-CHACAO',  'Parque Los Caobos',       'La Candelaria',  'Libertador', 'Distrito Capital'),
        ('P-CHACAO',  'Parque Nacional Waraira Repano','Chacao',    'Chacao',     'Miranda'),
        ('P-SABANA',  'Centro Comercial Sambil', 'Chacao',         'Chacao',     'Miranda'),
        ('P-PLAZA',   'Parque del Este',         'El Recreo',      'Libertador', 'Distrito Capital'),
        ('P-PETARE',  'Pico Naiguatá',           'Petare',         'Sucre',      'Miranda'),
        ('P-MARACAY', 'Plaza Bolívar de Maracay','Maracay',        'Girardot',   'Aragua'),
        ('P-MARACAY', 'Hacienda Cacao Chuao',    'Las Delicias',   'Girardot',   'Aragua'),
        ('P-VALENCIA','Plaza Bolívar Valencia',  'Valencia',       'Valencia',   'Carabobo'),
        ('P-LAGAIRA', 'Plaza Bolívar La Guaira', 'La Guaira',      'Vargas',     'La Guaira'),
        ('P-TELEF',   'Hotel Humboldt',          'Baruta',         'Baruta',     'Miranda'),
        ('P-CHUAO',   'Hacienda Cacao Chuao',    'Las Delicias',   'Girardot',   'Aragua');

    -- =================================================================
    -- §6. ACTORES (registro atómico vía SP) - 3 Guías, 3 Comercios, 2 Instituciones, 5 Visitantes
    -- =================================================================

    -- Instituciones
    v_cuenta_inst1 := sp_institucion_registrar(
        'G-20000001-1', 'Alcaldía de Caracas', 'municipal',
        'Lic. Carmen Rodríguez', 'Decreto 2024-001', 'pass1234');

    v_cuenta_inst2 := sp_institucion_registrar(
        'G-20000002-2', 'Gobernación de Miranda', 'estadal',
        'Ing. Luis Martínez', 'Decreto 2024-002', 'pass1234');

    -- Guías (3)
    v_cuenta_g1 := sp_guia_registrar(
        'RTN-001', 'LIC-001', 'Certificación de guía turístico INTUR',
        8, 45.00, 'Caracas, Miranda, La Guaira', 'pass1234');

    v_cuenta_g2 := sp_guia_registrar(
        'RTN-002', 'LIC-002', 'Certificación de guía turístico Colegio de Guías',
        5, 40.00, 'Carabobo, Aragua', 'pass1234');

    v_cuenta_g3 := sp_guia_registrar(
        'RTN-003', 'LIC-003', 'Certificación de guía ornitólogo',
        12, 50.00, 'Parque Henri Pittier, Aragua', 'pass1234');

    -- Comercios (3)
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

    v_cuenta_c3 := sp_comercio_registrar(
        'J-30000003-3', 'Posada La Montaña, C.A.', 'otro', 25,
        'PS-2024-003', '0134-0003-0003',
        10.300000, -67.100000, 850.00,
        'Maracay', 'Girardot', 'Aragua', 'pass1234');

    -- Visitantes (5)
    v_cuenta_v1 := sp_visitante_registrar(
        'cedula', 'V-12345678', 'Juan', 'Pérez', 'Venezuela', 'español',
        '0414-1234567', 'O+', 'pass1234');

    v_cuenta_v2 := sp_visitante_registrar(
        'cedula', 'V-23456789', 'María', 'González', 'Venezuela', 'español',
        '0414-2345678', 'A+', 'pass1234');

    v_cuenta_v3 := sp_visitante_registrar(
        'pasaporte', 'PA-987654', 'Pedro', 'Rodríguez', 'Colombia', 'español',
        '0414-3456789', 'B+', 'pass1234');

    v_cuenta_v4 := sp_visitante_registrar(
        'cedula', 'V-34567890', 'Ana', 'Martínez', 'Venezuela', 'español',
        '0414-4567890', 'AB+', 'pass1234');

    v_cuenta_v5 := sp_visitante_registrar(
        'pasaporte', 'PB-112233', 'John', 'Smith', 'Estados Unidos', 'inglés',
        '0414-5678901', 'O-', 'pass1234');

    -- =================================================================
    -- §7. ATRIBUTOS MULTIVALUADOS Y HORARIOS DE ACTORES
    -- =================================================================
    -- Recuperar id_prestador
    SELECT id_prestador INTO v_prest_g1 FROM guia
        WHERE nro_rtn = 'RTN-001' AND codigo_licencia = 'LIC-001';
    SELECT id_prestador INTO v_prest_g2 FROM guia
        WHERE nro_rtn = 'RTN-002' AND codigo_licencia = 'LIC-002';
    SELECT id_prestador INTO v_prest_g3 FROM guia
        WHERE nro_rtn = 'RTN-003' AND codigo_licencia = 'LIC-003';
    SELECT id_prestador INTO v_prest_c1 FROM comercio WHERE rif = 'J-30000001-1';
    SELECT id_prestador INTO v_prest_c2 FROM comercio WHERE rif = 'J-30000002-2';
    SELECT id_prestador INTO v_prest_c3 FROM comercio WHERE rif = 'J-30000003-3';

    -- Especialidades e idiomas de guías
    INSERT INTO guia_especialidad (nro_rtn, codigo_licencia, especialidad) VALUES
        ('RTN-001', 'LIC-001', 'Historia colonial'),
        ('RTN-001', 'LIC-001', 'Patrimonio'),
        ('RTN-001', 'LIC-001', 'Gastronomía'),
        ('RTN-002', 'LIC-002', 'Ecoturismo'),
        ('RTN-002', 'LIC-002', 'Aventura'),
        ('RTN-003', 'LIC-003', 'Ornitología'),
        ('RTN-003', 'LIC-003', 'Fotografía de naturaleza');

    INSERT INTO guia_idioma (nro_rtn, codigo_licencia, idioma) VALUES
        ('RTN-001', 'LIC-001', 'español'),
        ('RTN-001', 'LIC-001', 'inglés'),
        ('RTN-001', 'LIC-001', 'francés'),
        ('RTN-002', 'LIC-002', 'español'),
        ('RTN-002', 'LIC-002', 'inglés'),
        ('RTN-003', 'LIC-003', 'español'),
        ('RTN-003', 'LIC-003', 'inglés');

    -- Horarios de comercios
    INSERT INTO comercio_horario (rif, dia_semana, hora_apertura, hora_cierre) VALUES
        ('J-30000001-1', 'lunes',     '11:00', '22:00'),
        ('J-30000001-1', 'martes',    '11:00', '22:00'),
        ('J-30000001-1', 'miercoles', '11:00', '22:00'),
        ('J-30000001-1', 'jueves',    '11:00', '23:00'),
        ('J-30000001-1', 'viernes',   '11:00', '23:00'),
        ('J-30000001-1', 'sabado',    '11:00', '23:00'),
        ('J-30000001-1', 'domingo',   '12:00', '20:00'),

        ('J-30000002-2', 'lunes',     '07:00', '19:00'),
        ('J-30000002-2', 'martes',    '07:00', '19:00'),
        ('J-30000002-2', 'miercoles', '07:00', '19:00'),
        ('J-30000002-2', 'jueves',    '07:00', '19:00'),
        ('J-30000002-2', 'viernes',   '07:00', '19:00'),
        ('J-30000002-2', 'sabado',    '08:00', '18:00'),
        ('J-30000002-2', 'domingo',   '08:00', '16:00'),

        ('J-30000003-3', 'lunes',     '07:00', '22:00'),
        ('J-30000003-3', 'martes',    '07:00', '22:00'),
        ('J-30000003-3', 'miercoles', '07:00', '22:00'),
        ('J-30000003-3', 'jueves',    '07:00', '22:00'),
        ('J-30000003-3', 'viernes',   '07:00', '23:00'),
        ('J-30000003-3', 'sabado',    '07:00', '23:00'),
        ('J-30000003-3', 'domingo',   '08:00', '21:00');

    -- Accesibilidad de visitantes
    INSERT INTO visitante_accesibilidad (
        tipo_documento, numero_documento, necesidad_accesibilidad
    ) VALUES
        ('cedula', 'V-23456789', 'Silla de ruedas'),
        ('pasaporte', 'PA-987654', 'Bastón'),
        ('cedula', 'V-34567890', 'Ninguna');

    -- =================================================================
    -- §8. RELACIONES INSTITUCIÓN ↔ HITO/VÍA
    -- =================================================================
    INSERT INTO hito_institucion (
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, rif_institucional
    ) VALUES
        ('Plaza Bolívar',            'Catedral',       'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Catedral de Caracas',      'Catedral',       'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Museo Bolivariano',        'Altagracia',     'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Panteón Nacional',         'Altagracia',     'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Parque Los Caobos',        'La Candelaria',  'Libertador', 'Distrito Capital', 'G-20000002-2'),
        ('Teatro Municipal',         'San Juan',       'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Casa Natal del Libertador','La Candelaria',  'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Parque del Este',          'El Recreo',      'Libertador', 'Distrito Capital', 'G-20000002-2'),
        ('Parque Nacional Waraira Repano','Chacao',    'Chacao',     'Miranda',          'G-20000002-2'),
        ('Hotel Humboldt',           'Baruta',         'Baruta',     'Miranda',          'G-20000002-2'),
        ('Plaza Bolívar de Maracay', 'Maracay',        'Girardot',   'Aragua',           'G-20000002-2'),
        ('Parque Henri Pittier',     'El Limón',       'Mario Briceño Iragorry','Aragua','G-20000002-2');

    INSERT INTO via_institucion (
        nombre_via, nombre_municipio, nombre_estado, rif_institucional
    ) VALUES
        ('Avenida Bolívar',              'Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Avenida Francisco de Miranda', 'Chacao',     'Miranda',          'G-20000002-2'),
        ('Autopista Regional del Centro','Libertador', 'Distrito Capital', 'G-20000001-1'),
        ('Carretera Panamericana',       'Sucre',      'Miranda',          'G-20000002-2'),
        ('Avenida Bolívar de Maracay',   'Girardot',   'Aragua',           'G-20000002-2'),
        ('Autopista Valencia',           'Valencia',   'Carabobo',         'G-20000002-2');

    -- =================================================================
    -- §9. RUTAS Y PASOS (5 Rutas con sus pasos)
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
         'a_pie', 15, 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', NULL),
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 4,
         'a_pie', 10, 'Teatro Municipal', 'San Juan', 'Libertador', 'Distrito Capital', NULL);

    INSERT INTO paso_ruta_tramo (
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden,
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, orden_tramo
    ) VALUES
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 1,
         'Avenida Bolívar', 'Libertador', 'Distrito Capital', 1, 1),
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 2,
         'Avenida Bolívar', 'Libertador', 'Distrito Capital', 2, 1),
        ('Ruta Histórica Centro', 'Libertador', 'Distrito Capital', 3,
         'Avenida Bolívar', 'Libertador', 'Distrito Capital', 3, 1);

    -- Ruta 2: Bellas Artes (fija)
    INSERT INTO ruta (
        nombre_ruta, nombre_municipio, nombre_estado,
        descripcion, mejor_horario_inicio, nivel_dificultad
    ) VALUES
        ('Ruta Bellas Artes', 'Libertador', 'Distrito Capital',
         'Paseo cultural por museos y parques', '10:00', 'moderado');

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
         'a_pie', 25, 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital', NULL),
        ('Ruta Bellas Artes', 'Libertador', 'Distrito Capital', 3,
         'a_pie', 15, 'Casa Natal del Libertador', 'La Candelaria', 'Libertador', 'Distrito Capital', NULL);

    -- Ruta 3: Ávila Natural (fija)
    INSERT INTO ruta (
        nombre_ruta, nombre_municipio, nombre_estado,
        descripcion, mejor_horario_inicio, nivel_dificultad
    ) VALUES
        ('Ruta Ávila Natural', 'Chacao', 'Miranda',
         'Senderismo y naturaleza en el Parque Waraira Repano', '07:00', 'dificil');

    INSERT INTO ruta_fija (
        nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora
    ) VALUES
        ('Ruta Ávila Natural', 'Chacao', 'Miranda', 'G-20000002-2');

    INSERT INTO paso_ruta (
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
        nro_orden, modo_traslado, tiempo_estimado_min,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
        cod_terminal
    ) VALUES
        ('Ruta Ávila Natural', 'Chacao', 'Miranda', 1,
         'a_pie', 30, 'Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda', NULL),
        ('Ruta Ávila Natural', 'Chacao', 'Miranda', 2,
         'a_pie', 60, 'Hotel Humboldt', 'Baruta', 'Baruta', 'Miranda', NULL),
        ('Ruta Ávila Natural', 'Chacao', 'Miranda', 3,
         'a_pie', 45, 'Pico Naiguatá', 'Petare', 'Sucre', 'Miranda', NULL);

    -- Ruta 4: Ruta del Cacao (fija)
    INSERT INTO ruta (
        nombre_ruta, nombre_municipio, nombre_estado,
        descripcion, mejor_horario_inicio, nivel_dificultad
    ) VALUES
        ('Ruta del Cacao Aragua', 'Girardot', 'Aragua',
         'Recorrido por haciendas cacaoteras de Chuao', '08:00', 'moderado');

    INSERT INTO ruta_fija (
        nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora
    ) VALUES
        ('Ruta del Cacao Aragua', 'Girardot', 'Aragua', 'G-20000002-2');

    INSERT INTO paso_ruta (
        nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
        nro_orden, modo_traslado, tiempo_estimado_min,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
        cod_terminal
    ) VALUES
        ('Ruta del Cacao Aragua', 'Girardot', 'Aragua', 1,
         'a_pie', 15, 'Plaza Bolívar de Maracay', 'Maracay', 'Girardot', 'Aragua', NULL),
        ('Ruta del Cacao Aragua', 'Girardot', 'Aragua', 2,
         'a_pie', 10, 'Catedral de Maracay', 'Maracay', 'Girardot', 'Aragua', NULL),
        ('Ruta del Cacao Aragua', 'Girardot', 'Aragua', 3,
         'transporte_publico', 45, 'Hacienda Cacao Chuao', 'Las Delicias', 'Girardot', 'Aragua', NULL),
        ('Ruta del Cacao Aragua', 'Girardot', 'Aragua', 4,
         'a_pie', 120, 'Parque Henri Pittier', 'El Limón', 'Mario Briceño Iragorry', 'Aragua', NULL);

    -- Ruta 5: Personal de Juan (dinámica)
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
         'a_pie', 10, 'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital', NULL),
        ('Ruta Personal Juan', 'Libertador', 'Distrito Capital', 2,
         'a_pie', 15, 'Parque Los Caobos', 'La Candelaria', 'Libertador', 'Distrito Capital', NULL);

    -- Adscripción de guías a rutas
    INSERT INTO guia_ruta (
        nro_rtn, codigo_licencia, nombre_ruta, nombre_municipio, nombre_estado
    ) VALUES
        ('RTN-001', 'LIC-001', 'Ruta Histórica Centro',     'Libertador', 'Distrito Capital'),
        ('RTN-001', 'LIC-001', 'Ruta Bellas Artes',         'Libertador', 'Distrito Capital'),
        ('RTN-002', 'LIC-002', 'Ruta Ávila Natural',        'Chacao',     'Miranda'),
        ('RTN-003', 'LIC-003', 'Ruta del Cacao Aragua',     'Girardot',   'Aragua'),
        ('RTN-003', 'LIC-003', 'Ruta Histórica Centro',     'Libertador', 'Distrito Capital');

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
         NULL, 'RTN-001', 'LIC-001',
         'Ruta Histórica Centro', 'Libertador', 'Distrito Capital'),

        ('Café & Historia', '2026-06-01',
         'Café + recorrido cultural', 35.00, 15, 15.00,
         '2026-12-31', 'CAFEHIST2026',
         NULL, 'RTN-002', 'LIC-002',
         'Ruta Bellas Artes', 'Libertador', 'Distrito Capital'),

        ('Aventura en el Ávila', '2026-02-01',
         'Senderismo guiado por el Parque Nacional Waraira Repano', 85.00, 15, 15.00,
         '2026-11-30', 'AVILA15',
         NULL, 'RTN-002', 'LIC-002',
         'Ruta Ávila Natural', 'Chacao', 'Miranda'),

        ('Degustación de Cacao Venezolano', '2026-03-01',
         'Experiencia gastronómica en hacienda cacaotera: visita a plantación, proceso de fermentación y secado, cata de chocolates de origen.', 65.00, 20, 10.00,
         '2026-10-15', NULL,
         'J-30000002-2', NULL, NULL,
         'Ruta del Cacao Aragua', 'Girardot', 'Aragua'),

        ('Observación de Aves en Henri Pittier', '2026-04-10',
         'Tour de avistamiento de aves con guía ornitólogo certificado.', 120.00, 10, 25.00,
         '2026-09-30', 'AVES25',
         NULL, 'RTN-003', 'LIC-003',
         'Ruta del Cacao Aragua', 'Girardot', 'Aragua'),

        ('Visita Guiada Museo Arte Contemporáneo', '2026-05-01',
         'Recorrido gratuito por las salas del MACCSI con curador.', 0.00, 30, 100.00,
         '2026-08-31', 'MACCGRAIS',
         'J-30000001-1', NULL, NULL,
         'Ruta Bellas Artes', 'Libertador', 'Distrito Capital'),

        ('Fotografía Nocturna en Los Roques (Privado)', '2026-06-15',
         'Sesión privada de fotografía astronómica en Los Roques con guía fotógrafo profesional.', 500.00, 1, 0.00,
         '2026-07-31', 'ROQUESVIP',
         NULL, 'RTN-002', 'LIC-002',
         'Ruta Ávila Natural', 'Chacao', 'Miranda'),

        ('Festival Gastronómico Andino - Promo Temprana', '2026-07-01',
         'Acceso anticipado al Festival Gastronómico Andino: degustación de 10 platos típicos, show musical y taller de cocina.', 150.00, 50, 30.00,
         '2026-07-30', 'ANDINO30',
         'J-30000003-3', NULL, NULL,
         'Ruta del Cacao Aragua', 'Girardot', 'Aragua'),

        ('Rafting en el Río Chama - Aventura Extrema', '2026-08-01',
         'Descenso en rafting por el Río Chama clase III-IV con guías certificados IRF.', 200.00, 12, 0.00,
         '2026-12-31', NULL,
         NULL, 'RTN-002', 'LIC-002',
         'Ruta Ávila Natural', 'Chacao', 'Miranda');

    INSERT INTO experiencia_hito (
        titulo, fecha_activacion, nombre_hito, nombre_parroquia,
        nombre_municipio, nombre_estado
    ) VALUES
        ('Tour Histórico Centro', '2026-01-01',
         'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital'),
        ('Tour Histórico Centro', '2026-01-01',
         'Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital'),
        ('Tour Histórico Centro', '2026-01-01',
         'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital'),
        ('Café & Historia', '2026-06-01',
         'Parque Los Caobos', 'La Candelaria', 'Libertador', 'Distrito Capital'),
        ('Café & Historia', '2026-06-01',
         'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital'),
        ('Aventura en el Ávila', '2026-02-01',
         'Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda'),
        ('Aventura en el Ávila', '2026-02-01',
         'Hotel Humboldt', 'Baruta', 'Baruta', 'Miranda'),
        ('Degustación de Cacao Venezolano', '2026-03-01',
         'Hacienda Cacao Chuao', 'Las Delicias', 'Girardot', 'Aragua'),
        ('Observación de Aves en Henri Pittier', '2026-04-10',
         'Parque Henri Pittier', 'El Limón', 'Mario Briceño Iragorry', 'Aragua'),
        ('Visita Guiada Museo Arte Contemporáneo', '2026-05-01',
         'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital'),
        ('Festival Gastronómico Andino - Promo Temprana', '2026-07-01',
         'Parque Henri Pittier', 'El Limón', 'Mario Briceño Iragorry', 'Aragua');

    INSERT INTO experiencia_servicio (titulo, fecha_activacion, rif_comercio) VALUES
        ('Tour Histórico Centro', '2026-01-01', 'J-30000001-1'),
        ('Café & Historia',       '2026-06-01', 'J-30000002-2'),
        ('Aventura en el Ávila',  '2026-02-01', 'J-30000001-1'),
        ('Degustación de Cacao Venezolano', '2026-03-01', 'J-30000002-2'),
        ('Observación de Aves en Henri Pittier', '2026-04-10', 'J-30000003-3'),
        ('Visita Guiada Museo Arte Contemporáneo', '2026-05-01', 'J-30000001-1'),
        ('Fotografía Nocturna en Los Roques (Privado)', '2026-06-15', 'J-30000002-2'),
        ('Festival Gastronómico Andino - Promo Temprana', '2026-07-01', 'J-30000003-3'),
        ('Rafting en el Río Chama - Aventura Extrema', '2026-08-01', 'J-30000002-2');

    -- =================================================================
    -- §11. RECORRIDOS Y VISITAS (historial para evaluaciones y gamificación)
    -- =================================================================
    v_rec1_ini := v_hoy - INTERVAL '10 days';
    v_rec2_ini := v_hoy - INTERVAL '8 days';
    v_rec3_ini := v_hoy - INTERVAL '6 days';
    v_rec4_ini := v_hoy - INTERVAL '4 days';
    v_rec5_ini := v_hoy - INTERVAL '2 days';

    INSERT INTO recorrido (
        tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
        fecha_hora_inicio, fecha_hora_fin, completado
    ) VALUES
        ('cedula', 'V-12345678', 'Ruta Histórica Centro', 'Libertador', 'Distrito Capital',
         v_rec1_ini, v_rec1_ini + INTERVAL '45 minutes', TRUE),
        ('cedula', 'V-12345678', 'Ruta Bellas Artes', 'Libertador', 'Distrito Capital',
         v_rec2_ini, v_rec2_ini + INTERVAL '60 minutes', TRUE),
        ('cedula', 'V-12345678', 'Ruta Ávila Natural', 'Chacao', 'Miranda',
         v_rec3_ini, v_rec3_ini + INTERVAL '120 minutes', TRUE),
        ('cedula', 'V-23456789', 'Ruta Histórica Centro', 'Libertador', 'Distrito Capital',
         v_rec4_ini, v_rec4_ini + INTERVAL '50 minutes', TRUE),
        ('pasaporte', 'PA-987654', 'Ruta del Cacao Aragua', 'Girardot', 'Aragua',
         v_rec5_ini, v_rec5_ini + INTERVAL '180 minutes', TRUE),
        ('cedula', 'V-34567890', 'Ruta Ávila Natural', 'Chacao', 'Miranda',
         v_hoy - INTERVAL '1 day', NULL, FALSE);

    INSERT INTO visita_hito (
        tipo_documento, numero_documento, nombre_hito, nombre_parroquia,
        nombre_municipio, nombre_estado, fecha_hora_visita, completada
    ) VALUES
        -- Juan (V-12345678) - completó Ruta Histórica Centro
        ('cedula', 'V-12345678', 'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
         v_rec1_ini, TRUE),
        ('cedula', 'V-12345678', 'Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital',
         v_rec1_ini + INTERVAL '10 minutes', TRUE),
        ('cedula', 'V-12345678', 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital',
         v_rec1_ini + INTERVAL '30 minutes', TRUE),
        ('cedula', 'V-12345678', 'Teatro Municipal', 'San Juan', 'Libertador', 'Distrito Capital',
         v_rec1_ini + INTERVAL '40 minutes', TRUE),

        -- Juan - completó Ruta Bellas Artes
        ('cedula', 'V-12345678', 'Parque Los Caobos', 'La Candelaria', 'Libertador', 'Distrito Capital',
         v_rec2_ini, TRUE),
        ('cedula', 'V-12345678', 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital',
         v_rec2_ini + INTERVAL '25 minutes', TRUE),
        ('cedula', 'V-12345678', 'Casa Natal del Libertador', 'La Candelaria', 'Libertador', 'Distrito Capital',
         v_rec2_ini + INTERVAL '50 minutes', TRUE),

        -- Juan - completó Ruta Ávila Natural
        ('cedula', 'V-12345678', 'Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda',
         v_rec3_ini, TRUE),
        ('cedula', 'V-12345678', 'Hotel Humboldt', 'Baruta', 'Baruta', 'Miranda',
         v_rec3_ini + INTERVAL '60 minutes', TRUE),
        ('cedula', 'V-12345678', 'Pico Naiguatá', 'Petare', 'Sucre', 'Miranda',
         v_rec3_ini + INTERVAL '110 minutes', TRUE),

        -- María (V-23456789) - completó Ruta Histórica Centro
        ('cedula', 'V-23456789', 'Plaza Bolívar', 'Catedral', 'Libertador', 'Distrito Capital',
         v_rec4_ini, TRUE),
        ('cedula', 'V-23456789', 'Catedral de Caracas', 'Catedral', 'Libertador', 'Distrito Capital',
         v_rec4_ini + INTERVAL '10 minutes', TRUE),
        ('cedula', 'V-23456789', 'Museo Bolivariano', 'Altagracia', 'Libertador', 'Distrito Capital',
         v_rec4_ini + INTERVAL '30 minutes', TRUE),
        ('cedula', 'V-23456789', 'Teatro Municipal', 'San Juan', 'Libertador', 'Distrito Capital',
         v_rec4_ini + INTERVAL '40 minutes', TRUE),

        -- Pedro (PA-987654) - completó Ruta del Cacao
        ('pasaporte', 'PA-987654', 'Plaza Bolívar de Maracay', 'Maracay', 'Girardot', 'Aragua',
         v_rec5_ini, TRUE),
        ('pasaporte', 'PA-987654', 'Catedral de Maracay', 'Maracay', 'Girardot', 'Aragua',
         v_rec5_ini + INTERVAL '15 minutes', TRUE),
        ('pasaporte', 'PA-987654', 'Hacienda Cacao Chuao', 'Las Delicias', 'Girardot', 'Aragua',
         v_rec5_ini + INTERVAL '60 minutes', TRUE),
        ('pasaporte', 'PA-987654', 'Parque Henri Pittier', 'El Limón', 'Mario Briceño Iragorry', 'Aragua',
         v_rec5_ini + INTERVAL '150 minutes', TRUE),

        -- Ana (V-34567890) - visitó Parque del Este y Parque Nacional
        ('cedula', 'V-34567890', 'Parque del Este', 'El Recreo', 'Libertador', 'Distrito Capital',
         v_hoy - INTERVAL '5 days', TRUE),
        ('cedula', 'V-34567890', 'Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda',
         v_hoy - INTERVAL '3 days', TRUE),
        ('cedula', 'V-34567890', 'Pico Naiguatá', 'Petare', 'Sucre', 'Miranda',
         v_hoy - INTERVAL '2 days', TRUE);

    -- =================================================================
    -- §12. CREDENCIALES DIGITALES
    -- =================================================================
    -- Emitida (futura, Plaza Bolívar - libre_acceso)
    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_programada, monto,
        beneficiarios, estado,
        visitante_id, hito_id,
        nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        'CRED-V1-PLAZA-001', v_hoy + INTERVAL '10 days', 10.00,
        2, 'emitido',
        v_cuenta_v1, 'Plaza Bolívar',
        'Catedral', 'Libertador', 'Distrito Capital'
    );

    -- Canjeada (viernes 10:00, dentro de horario Catedral 08:00-17:00)
    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_programada, monto,
        beneficiarios, estado, fecha_hora_canje,
        visitante_id, hito_id,
        nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        'CRED-V1-CATEDRAL-001',
        '2026-11-27 09:00:00'::timestamp, 25.00,
        1, 'canjeado', '2026-11-27 10:00:00'::timestamp,
        v_cuenta_v1, 'Catedral de Caracas',
        'Catedral', 'Libertador', 'Distrito Capital'
    );

    -- Emitida para comercio
    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_programada, monto,
        beneficiarios, estado,
        visitante_id, rif_comercio
    ) VALUES (
        'CRED-V1-COMERCIO-001', v_hoy + INTERVAL '5 days', 50.00,
        2, 'emitido',
        v_cuenta_v1, 'J-30000001-1'
    );

    -- Emitida para guía
    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_programada, monto,
        beneficiarios, estado,
        visitante_id, nro_rtn_guia, codigo_licencia_guia
    ) VALUES (
        'CRED-V1-GUIA-001', v_hoy + INTERVAL '7 days', 100.00,
        1, 'emitido',
        v_cuenta_v1, 'RTN-001', 'LIC-001'
    );

    -- Canjeada en comercio (dentro de horario)
    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_programada, monto,
        beneficiarios, estado, fecha_hora_canje,
        visitante_id, rif_comercio
    ) VALUES (
        'CRED-V2-COMERCIO-001', v_hoy - INTERVAL '2 days', 35.00,
        1, 'canjeado', v_hoy - INTERVAL '1 day',
        v_cuenta_v2, 'J-30000002-2'
    );

    -- =================================================================
    -- §13. INCIDENCIAS (5 incidencias en distintos estados)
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

    -- 13.5. Activa en hito (visitante v4)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion,
        descripcion, tipo_incidencia, estado_reporte, nivel_severidad,
        id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        v_hoy - INTERVAL '2 days', CURRENT_DATE + 15,
        'Árbol caído bloquea sendero principal',
        'derrumbe', 'preliminar', 'medio',
        v_cuenta_v4,
        'Parque Nacional Waraira Repano', 'Chacao', 'Chacao', 'Miranda'
    );

    -- =================================================================
    -- §14. EVALUACIONES (R-E: existen recorridos/visitas previos)
    -- =================================================================

    -- Juan evalúa Ruta Histórica Centro (la completó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-12345678'::VARCHAR, 5::SMALLINT, 4::SMALLINT,
        'Excelente recorrido, muy bien guiado, hitos impresionantes'::TEXT,
        'Ruta Histórica Centro'::VARCHAR, 'Libertador'::VARCHAR, 'Distrito Capital'::VARCHAR,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR);

    -- Juan evalúa Ruta Bellas Artes (la completó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-12345678'::VARCHAR, 4::SMALLINT, 5::SMALLINT,
        'Muy buena, aunque podría mejorar el tiempo de espera entre hitos'::TEXT,
        'Ruta Bellas Artes'::VARCHAR, 'Libertador'::VARCHAR, 'Distrito Capital'::VARCHAR,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR);

    -- Juan evalúa Ruta Ávila Natural (la completó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-12345678'::VARCHAR, 5::SMALLINT, 5::SMALLINT,
        'Experiencia única, naturaleza impresionante, guía experto'::TEXT,
        'Ruta Ávila Natural'::VARCHAR, 'Chacao'::VARCHAR, 'Miranda'::VARCHAR,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR);

    -- Juan evalúa Plaza Bolívar (la visitó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-12345678'::VARCHAR, 5::SMALLINT, 5::SMALLINT,
        'Impecable, muy segura, corazón histórico de Caracas'::TEXT,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR,
        'Plaza Bolívar'::VARCHAR, 'Catedral'::VARCHAR, 'Libertador'::VARCHAR, 'Distrito Capital'::VARCHAR);

    -- Juan evalúa Parque Nacional Waraira Repano (lo visitó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-12345678'::VARCHAR, 5::SMALLINT, 4::SMALLINT,
        'Naturaleza pura, senderos bien marcados, vistas espectaculares'::TEXT,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR,
        'Parque Nacional Waraira Repano'::VARCHAR, 'Chacao'::VARCHAR, 'Chacao'::VARCHAR, 'Miranda'::VARCHAR);

    -- María evalúa Ruta Histórica Centro (la completó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-23456789'::VARCHAR, 4::SMALLINT, 4::SMALLINT,
        'Muy interesante, aprendí mucho de la historia de Caracas'::TEXT,
        'Ruta Histórica Centro'::VARCHAR, 'Libertador'::VARCHAR, 'Distrito Capital'::VARCHAR,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR);

    -- María evalúa Museo Bolivariano (lo visitó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-23456789'::VARCHAR, 3::SMALLINT, 3::SMALLINT,
        'Interesante pero necesita mantenimiento en algunas salas'::TEXT,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR,
        'Museo Bolivariano'::VARCHAR, 'Altagracia'::VARCHAR, 'Libertador'::VARCHAR, 'Distrito Capital'::VARCHAR);

    -- Pedro evalúa Ruta del Cacao (la completó)
    PERFORM sp_evaluacion_registrar(
        'pasaporte'::VARCHAR, 'PA-987654'::VARCHAR, 5::SMALLINT, 5::SMALLINT,
        'Experiencia gastronómica increíble, el cacao venezolano es único'::TEXT,
        'Ruta del Cacao Aragua'::VARCHAR, 'Girardot'::VARCHAR, 'Aragua'::VARCHAR,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR);

    -- Pedro evalúa Hacienda Cacao Chuao (la visitó)
    PERFORM sp_evaluacion_registrar(
        'pasaporte'::VARCHAR, 'PA-987654'::VARCHAR, 5::SMALLINT, 4::SMALLINT,
        'Tour educativo y delicioso, recomiendo ampliamente'::TEXT,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR,
        'Hacienda Cacao Chuao'::VARCHAR, 'Las Delicias'::VARCHAR, 'Girardot'::VARCHAR, 'Aragua'::VARCHAR);

    -- Ana evalúa Parque del Este (la visitó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-34567890'::VARCHAR, 4::SMALLINT, 5::SMALLINT,
        'Hermoso parque, ideal para familias, muy seguro'::TEXT,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR,
        'Parque del Este'::VARCHAR, 'El Recreo'::VARCHAR, 'Libertador'::VARCHAR, 'Distrito Capital'::VARCHAR);

    -- Ana evalúa Pico Naiguatá (lo visitó)
    PERFORM sp_evaluacion_registrar(
        'cedula'::VARCHAR, 'V-34567890'::VARCHAR, 5::SMALLINT, 3::SMALLINT,
        'Caminata exigente pero vale la pena por la vista'::TEXT,
        NULL::VARCHAR, NULL::VARCHAR, NULL::VARCHAR,
        'Pico Naiguatá', 'Petare', 'Sucre', 'Miranda');

    -- =================================================================
    -- §15. BILLETERA Y MOVIMIENTOS
    -- =================================================================
    PERFORM sp_billetera_movimiento_registrar(
        'cedula', 'V-12345678', 100.00, 'recarga');
    PERFORM sp_billetera_movimiento_registrar(
        'cedula', 'V-12345678', 30.00, 'pago');
    PERFORM sp_billetera_movimiento_registrar(
        'cedula', 'V-23456789', 50.00, 'recarga');
    PERFORM sp_billetera_movimiento_registrar(
        'pasaporte', 'PA-987654', 200.00, 'recarga');
    PERFORM sp_billetera_movimiento_registrar(
        'pasaporte', 'PA-987654', 85.00, 'pago');

    -- =================================================================
    -- §16. GAMIFICACIÓN (puntos y insignias via triggers)
    -- =================================================================
    -- Los triggers ya habrán otorgado XP por recorridos y visitas completadas
    -- Juan: 3 recorridos * 50 = 150 + 11 visitas * 10 = 110 = 260 pts -> Aventurero
    -- María: 1 recorrido * 50 = 50 + 4 visitas * 10 = 40 = 90 pts -> Viajero
    -- Pedro: 1 recorrido * 50 = 50 + 4 visitas * 10 = 40 = 90 pts -> Viajero
    -- Ana: 0 recorridos * 50 = 0 + 3 visitas * 10 = 30 = 30 pts -> Viajero

    -- Forzar actualización de niveles para Juan (ya debería estar en Aventurero por trigger)
    PERFORM sp_visitante_acreditar_nivel('cedula', 'V-12345678');
    PERFORM sp_visitante_acreditar_nivel('cedula', 'V-23456789');
    PERFORM sp_visitante_acreditar_nivel('pasaporte', 'PA-987654');
    PERFORM sp_visitante_acreditar_nivel('cedula', 'V-34567890');

    -- Insignia Pionero para Juan (primera ruta)
    INSERT INTO visitante_insignia (
        tipo_documento, numero_documento, nombre_insignia, fecha_obtencion
    ) VALUES (
        'cedula', 'V-12345678', 'Pionero', v_rec1_ini
    );

    -- Insignia Aventurero para Juan se otorga automáticamente por trigger al alcanzar 250 pts
    -- (no insertar manualmente para evitar conflicto PK)

    -- Insignia Pionero para María
    INSERT INTO visitante_insignia (
        tipo_documento, numero_documento, nombre_insignia, fecha_obtencion
    ) VALUES (
        'cedula', 'V-23456789', 'Pionero', v_rec4_ini
    );

    -- Insignia Pionero para Pedro
    INSERT INTO visitante_insignia (
        tipo_documento, numero_documento, nombre_insignia, fecha_obtencion
    ) VALUES (
        'pasaporte', 'PA-987654', 'Pionero', v_rec5_ini
    );

END $$;

COMMIT;

-- =====================================================================
-- VERIFICACIÓN FINAL
-- =====================================================================
SELECT 'Estados:' AS tabla, count(*) FROM estado
UNION ALL SELECT 'Municipios', count(*) FROM municipio
UNION ALL SELECT 'Parroquias', count(*) FROM parroquia
UNION ALL SELECT 'Hitos', count(*) FROM hito
UNION ALL SELECT 'Categorías', count(*) FROM categoria_hito
UNION ALL SELECT 'Hito-Categoría', count(*) FROM hito_categoria
UNION ALL SELECT 'Horarios', count(*) FROM horario_visita
UNION ALL SELECT 'Eventos', count(*) FROM evento
UNION ALL SELECT 'Hito-Evento', count(*) FROM hito_evento
UNION ALL SELECT 'Anclajes RA', count(*) FROM anclaje_ra
UNION ALL SELECT 'Vías', count(*) FROM via
UNION ALL SELECT 'Tramos', count(*) FROM tramo_via
UNION ALL SELECT 'Tramo-Modo', count(*) FROM tramo_via_modo
UNION ALL SELECT 'Paradas', count(*) FROM parada_transporte
UNION ALL SELECT 'Parada-Vía', count(*) FROM parada_via
UNION ALL SELECT 'Parada-Hito', count(*) FROM parada_hito
UNION ALL SELECT 'Cuentas', count(*) FROM cuenta
UNION ALL SELECT 'Prestadores', count(*) FROM prestador
UNION ALL SELECT 'Visitantes', count(*) FROM visitante
UNION ALL SELECT 'Visitante-Accesibilidad', count(*) FROM visitante_accesibilidad
UNION ALL SELECT 'Guías', count(*) FROM guia
UNION ALL SELECT 'Guía-Especialidad', count(*) FROM guia_especialidad
UNION ALL SELECT 'Guía-Idioma', count(*) FROM guia_idioma
UNION ALL SELECT 'Comercios', count(*) FROM comercio
UNION ALL SELECT 'Comercio-Horario', count(*) FROM comercio_horario
UNION ALL SELECT 'Instituciones', count(*) FROM institucion
UNION ALL SELECT 'Hito-Institución', count(*) FROM hito_institucion
UNION ALL SELECT 'Vía-Institución', count(*) FROM via_institucion
UNION ALL SELECT 'Rutas', count(*) FROM ruta
UNION ALL SELECT 'Rutas Fijas', count(*) FROM ruta_fija
UNION ALL SELECT 'Rutas Dinámicas', count(*) FROM ruta_dinamica
UNION ALL SELECT 'Pasos de Ruta', count(*) FROM paso_ruta
UNION ALL SELECT 'Paso-Tramo', count(*) FROM paso_ruta_tramo
UNION ALL SELECT 'Guía-Ruta', count(*) FROM guia_ruta
UNION ALL SELECT 'Experiencias', count(*) FROM experiencia_promocional
UNION ALL SELECT 'Experiencia-Hito', count(*) FROM experiencia_hito
UNION ALL SELECT 'Experiencia-Servicio', count(*) FROM experiencia_servicio
UNION ALL SELECT 'Recorridos', count(*) FROM recorrido
UNION ALL SELECT 'Visitas Hito', count(*) FROM visita_hito
UNION ALL SELECT 'Credenciales', count(*) FROM credencial_digital
UNION ALL SELECT 'Incidencias', count(*) FROM incidencia
UNION ALL SELECT 'Prórrogas', count(*) FROM incidencia_prorroga
UNION ALL SELECT 'Evaluaciones', count(*) FROM evaluacion
UNION ALL SELECT 'Billeteras', count(*) FROM billetera
UNION ALL SELECT 'Movimientos', count(*) FROM movimiento
UNION ALL SELECT 'Niveles', count(*) FROM nivel
UNION ALL SELECT 'Insignias', count(*) FROM insignia
UNION ALL SELECT 'Visitante-Nivel', count(*) FROM visitante_nivel
UNION ALL SELECT 'Visitante-Insignia', count(*) FROM visitante_insignia
ORDER BY 1;

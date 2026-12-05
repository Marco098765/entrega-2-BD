-- ============================================================================
-- seed_data.sql
-- RutasVenezuela — Carga de Datos de Prueba Realistas (49 tablas cubiertas)
-- Autor: Azael Charco (Grupo 7)
-- Requiere: ddl.sql, functions.sql, triggers.sql y procedures.sql ejecutados.
-- Script re-ejecutable (limpia tablas con TRUNCATE ... RESTART IDENTITY).
--
-- Credenciales de prueba (contraseña común: ClaveSegura123, hasheada con bcrypt):
--   * Visitantes:  V-26123456 | V-27456789 | V-28901234 | V-25333444 | P-90011223 | P-88776655
--   * Instituciones: G-20000001-1 (IPC) | G-20000002-2 (INPARQUES)
--                    G-20000003-3 (Fundapatrimonio) | G-20000004-4 (CORMETUR)
--   * Guías:       RTN-00101 | RTN-00102 | RTN-00103
--   * Comercios:   J-30100200-1 | J-30200300-2
-- ============================================================================

-- ============================================================================
-- §0. LIMPIEZA RE-EJECUTABLE
-- ============================================================================
TRUNCATE TABLE
    via_institucion,
    paso_ruta_tramo,
    paso_ruta,
    ruta_dinamica,
    ruta_fija,
    hito_institucion,
    visitante_insignia,
    visitante_nivel,
    insignia,
    nivel,
    movimiento,
    billetera,
    evaluacion,
    visita_hito,
    recorrido,
    incidencia_prorroga,
    incidencia,
    credencial_digital,
    experiencia_servicio,
    experiencia_hito,
    experiencia_promocional,
    guia_ruta,
    institucion,
    comercio_horario,
    comercio,
    guia_idioma,
    guia_especialidad,
    guia,
    visitante_accesibilidad,
    visitante,
    prestador,
    cuenta,
    parada_hito,
    parada_via,
    parada_transporte,
    tramo_via_modo,
    tramo_via,
    via,
    ruta,
    anclaje_ra,
    hito_evento,
    evento,
    hito_categoria,
    categoria_hito,
    horario_visita,
    hito,
    parroquia,
    municipio,
    estado
RESTART IDENTITY CASCADE;


-- ============================================================================
-- §1. TERRITORIO DE VENEZUELA (estado, municipio, parroquia)
--     Incluye homónimos explícitos del enunciado: 2 Municipios Libertador,
--     2 Municipios Sucre y 2 Parroquias San José.
-- ============================================================================
INSERT INTO estado (nombre_estado) VALUES
    ('Distrito Capital'),
    ('Miranda'),
    ('Mérida'),
    ('Falcón'),
    ('Nueva Esparta'),
    ('Bolívar');

INSERT INTO municipio (nombre_municipio, nombre_estado) VALUES
    ('Libertador', 'Distrito Capital'),
    ('Chacao',     'Miranda'),
    ('Sucre',      'Miranda'),
    ('Brión',      'Miranda'),
    ('Libertador', 'Mérida'),
    ('Miranda',    'Falcón'),
    ('Sucre',      'Falcón'),
    ('Maneiro',    'Nueva Esparta'),
    ('Angostura del Orinoco', 'Bolívar');

INSERT INTO parroquia (nombre_parroquia, nombre_municipio, nombre_estado) VALUES
    ('Catedral',      'Libertador', 'Distrito Capital'),
    ('Altagracia',    'Libertador', 'Distrito Capital'),
    ('San José',      'Libertador', 'Distrito Capital'),
    ('San Agustín',   'Libertador', 'Distrito Capital'),
    ('Chacao',        'Chacao',     'Miranda'),
    ('Petare',        'Sucre',      'Miranda'),
    ('Higuerote',     'Brión',      'Miranda'),
    ('Arias',         'Libertador', 'Mérida'),
    ('El Sagrario',   'Libertador', 'Mérida'),
    ('Santa Ana',     'Miranda',    'Falcón'),
    ('San José',      'Sucre',      'Falcón'),
    ('Aguirre',       'Maneiro',    'Nueva Esparta'),
    ('Catedral',      'Angostura del Orinoco', 'Bolívar');


-- ============================================================================
-- §2. ACTORES, CUENTAS Y ACCESIBILIDAD
--     Usa los procedimientos atómicos de registro (bcrypt vía pgcrypto).
-- ============================================================================
DO $$
DECLARE
    v_id INT;
BEGIN
    -- 6 Visitantes (cuentas 1..6)
    v_id := sp_visitante_registrar('cedula',    'V-26123456', 'María Fernanda', 'Gómez Rivas',     'Venezuela', 'Español', '0414-5550101', 'O+',  'ClaveSegura123');
    v_id := sp_visitante_registrar('cedula',    'V-27456789', 'Carlos Eduardo', 'Mendoza Silva',   'Venezuela', 'Español', '0412-5550102', 'A+',  'ClaveSegura123');
    v_id := sp_visitante_registrar('cedula',    'V-28901234', 'Valentina',      'Salazar Rojas',   'Venezuela', 'Español', '0424-5550103', 'B+',  'ClaveSegura123');
    v_id := sp_visitante_registrar('cedula',    'V-25333444', 'Andrés José',    'Paredes León',    'Venezuela', 'Español', '0416-5550104', 'O-',  'ClaveSegura123');
    v_id := sp_visitante_registrar('pasaporte', 'P-90011223', 'Elena',          'Martínez Soto',   'España',    'Español', '+34-600112233','AB+', 'ClaveSegura123');
    v_id := sp_visitante_registrar('pasaporte', 'P-88776655', 'Lucas',          'Bianchi Rossi',   'Italia',    'Italiano','+39-333445566','A-',  'ClaveSegura123');

    -- 4 Instituciones públicas patrimoniales (cuentas 7..10)
    v_id := sp_institucion_registrar('G-20000001-1', 'Instituto del Patrimonio Cultural (IPC)',             'nacional',  'Lcda. Carmen Delgado',  'Decreto N° 1.425 — Ley de Protección Patrimonial', 'ClaveSegura123');
    v_id := sp_institucion_registrar('G-20000002-2', 'Instituto Nacional de Parques (INPARQUES)',           'nacional',  'Ing. Rafael Cárdenas',  'Decreto N° 2.110 — Administración de Parques',     'ClaveSegura123');
    v_id := sp_institucion_registrar('G-20000003-3', 'Fundación para la Protección del Patrimonio Caracas', 'municipal', 'Arq. Sofía Contreras',  'Ordenanza Municipal N° 045-2024',                  'ClaveSegura123');
    v_id := sp_institucion_registrar('G-20000004-4', 'Corporación Merideña de Turismo (CORMETUR)',          'estadal',   'Prof. Luis Zambrano',   'Decreto Estadal N° 088-2023 Mérida',               'ClaveSegura123');

    -- 3 Guías turísticos certificados (cuentas 11..13, prestadores 1..3)
    v_id := sp_guia_registrar('RTN-00101', 'LIC-CCS-001', 'Certificación MINTUR Patrimonio Urbano', 8, 25.00, 'Casco Histórico de Caracas y Chacao', 'ClaveSegura123');
    v_id := sp_guia_registrar('RTN-00102', 'LIC-MER-002', 'Guía de Alta Montaña y Patrimonio Andino', 12, 30.00, 'Sierra Nevada y Centro de Mérida',  'ClaveSegura123');
    v_id := sp_guia_registrar('RTN-00103', 'LIC-FAL-003', 'Baquiano Certificado Patrimonio UNESCO', 10, 22.00, 'Casco Colonial de Coro y Médanos',  'ClaveSegura123');

    -- 2 Comercios aliados (cuentas 14..15, prestadores 4..5)
    v_id := sp_comercio_registrar(
        'J-30100200-1', 'Café Colonial Plaza Bolívar C.A.', 'gastronomico', 45,
        'PERM-SAN-CCS-881', '0102-0552-21-0000123456',
        10.506150, -66.914450, 900.50,
        'Catedral', 'Libertador', 'Distrito Capital', 'ClaveSegura123'
    );
    v_id := sp_comercio_registrar(
        'J-30200300-2', 'Artesanías y Cacao Barlovento S.R.L.', 'artesania', 30,
        'PERM-SAN-MIR-442', '0134-0311-50-0000654321',
        10.484200, -66.101800, 18.00,
        'Higuerote', 'Brión', 'Miranda', 'ClaveSegura123'
    );
END
$$;

-- Puntos iniciales para reflejar progreso de visitantes
UPDATE visitante SET puntos_experiencia = 450 WHERE numero_documento = 'V-26123456';
UPDATE visitante SET puntos_experiencia = 220 WHERE numero_documento = 'V-27456789';
UPDATE visitante SET puntos_experiencia = 120 WHERE numero_documento = 'V-28901234';
UPDATE visitante SET puntos_experiencia = 50  WHERE numero_documento = 'P-90011223';

-- Accesibilidad de visitantes (visitante_accesibilidad)
INSERT INTO visitante_accesibilidad (tipo_documento, numero_documento, necesidad_accesibilidad) VALUES
    ('cedula',    'V-26123456', 'Movilidad reducida — requiere rampas de acceso'),
    ('cedula',    'V-26123456', 'Señalización de alto contraste'),
    ('cedula',    'V-27456789', 'Audioguía para baja visión'),
    ('cedula',    'V-25333444', 'Descansos frecuentes en trayectos con pendiente'),
    ('pasaporte', 'P-90011223', 'Interpretación en lenguaje de señas'),
    ('pasaporte', 'P-88776655', 'Señalética multilingüe');

-- Especialidades e idiomas de guías
INSERT INTO guia_especialidad (nro_rtn, codigo_licencia, especialidad) VALUES
    ('RTN-00101', 'LIC-CCS-001', 'Historia Republicana'),
    ('RTN-00101', 'LIC-CCS-001', 'Arquitectura Colonial'),
    ('RTN-00102', 'LIC-MER-002', 'Ecoturismo Andino'),
    ('RTN-00102', 'LIC-MER-002', 'Patrimonio Religioso'),
    ('RTN-00103', 'LIC-FAL-003', 'Arquitectura de Tierra UNESCO');

INSERT INTO guia_idioma (nro_rtn, codigo_licencia, idioma) VALUES
    ('RTN-00101', 'LIC-CCS-001', 'Español'),
    ('RTN-00101', 'LIC-CCS-001', 'Inglés'),
    ('RTN-00102', 'LIC-MER-002', 'Español'),
    ('RTN-00102', 'LIC-MER-002', 'Francés'),
    ('RTN-00103', 'LIC-FAL-003', 'Español'),
    ('RTN-00103', 'LIC-FAL-003', 'Inglés');

-- Horarios de comercios (lunes a domingo para garantizar canjes válidos cualquier día)
INSERT INTO comercio_horario (rif, dia_semana, hora_apertura, hora_cierre) VALUES
    ('J-30100200-1', 'lunes',     '08:00', '20:00'),
    ('J-30100200-1', 'martes',    '08:00', '20:00'),
    ('J-30100200-1', 'miercoles', '08:00', '20:00'),
    ('J-30100200-1', 'jueves',    '08:00', '20:00'),
    ('J-30100200-1', 'viernes',   '08:00', '20:00'),
    ('J-30100200-1', 'sabado',    '08:00', '20:00'),
    ('J-30100200-1', 'domingo',   '08:00', '20:00'),
    ('J-30200300-2', 'miercoles', '09:00', '18:00'),
    ('J-30200300-2', 'jueves',    '09:00', '18:00'),
    ('J-30200300-2', 'viernes',   '09:00', '18:00'),
    ('J-30200300-2', 'sabado',    '09:00', '19:00'),
    ('J-30200300-2', 'domingo',   '09:00', '17:00');


-- ============================================================================
-- §3. OBSERVATORIO DE INFRAESTRUCTURA: CATEGORÍAS, HITOS, HORARIOS Y EVENTOS
--     Transacción atómica para cumplir los triggers diferidos:
--       * trg_hito_requiere_categoria_deferred (>= 1 categoría por hito)
--       * trg_hito_requiere_horario_deferred   (>= 1 horario si libre_acceso = FALSE)
-- ============================================================================
INSERT INTO categoria_hito (nombre_categoria, descripcion) VALUES
    ('Monumento Histórico',   'Edificaciones y monumentos vinculados a la historia nacional.'),
    ('Museo',                 'Espacios expositivos de arte, ciencia, historia o patrimonio.'),
    ('Plaza Patrimonial',     'Plazas fundacionales y espacios públicos emblemáticos.'),
    ('Obra Urbana',           'Murales, esculturas, teatros y piezas de arte urbano.'),
    ('Parque Natural',        'Áreas verdes, parques nacionales y entornos ecológicos.'),
    ('Mirador',               'Puntos elevados con vista panorámica de la ciudad o paisaje.'),
    ('Arquitectura Colonial', 'Casonas, iglesias y fortificaciones de época colonial.'),
    ('Mercado Tradicional',   'Mercados populares y centros de gastronomía típica.');

BEGIN;

-- 16 Hitos venezolanos (incluye 2 hitos con la MISMA coordenada lat/lon a distinta elevación:
-- Museo de Arte Contemporáneo y Mirador Torre Parque Central en San Agustín)
INSERT INTO hito (
    nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
    descripcion, estado_operativo, libre_acceso, estado_conservacion,
    latitud, longitud, elevacion
) VALUES
    ('Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', 'Plaza mayor fundacional con estatua ecuestre del Libertador.',                 'disponible',               TRUE,  'excelente',  10.506000, -66.914600,  900.00),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'Casona colonial donde nació Simón Bolívar en 1783.',                           'disponible',               FALSE, 'excelente',  10.505120, -66.913580,  901.50),
    ('Catedral de Caracas',             'Catedral',    'Libertador', 'Distrito Capital', 'Templo metropolitano de arquitectura colonial frente a la Plaza Bolívar.',     'disponible',               FALSE, 'bueno',      10.506320, -66.913950,  902.00),
    ('Panteón Nacional',                'Altagracia',  'Libertador', 'Distrito Capital', 'Santuario histórico donde reposan los restos de los próceres venezolanos.',    'disponible',               FALSE, 'excelente',  10.511950, -66.911920,  928.00),
    ('Iglesia de San José de Caracas',  'San José',    'Libertador', 'Distrito Capital', 'Templo histórico parroquial con vitrales clásicos del siglo XIX.',             'en_restauracion',          FALSE, 'regular',    10.511200, -66.906800,  918.00),
    ('Museo de Arte Contemporáneo',     'San Agustín', 'Libertador', 'Distrito Capital', 'Museo en nivel base del complejo urbano Parque Central.',                      'disponible',               FALSE, 'bueno',      10.499200, -66.900100,  892.00),
    ('Mirador Torre Parque Central',    'San Agustín', 'Libertador', 'Distrito Capital', 'Mirador panorámico elevado sobre la misma coordenada del complejo urbano.',    'clausurado_temporalmente', FALSE, 'regular',    10.499200, -66.900100, 1085.00),
    ('Teatro Teresa Carreño',           'San Agustín', 'Libertador', 'Distrito Capital', 'Complejo cultural brutalista ícono de las artes escénicas en Caracas.',        'disponible',               FALSE, 'bueno',      10.498750, -66.898650,  895.00),
    ('Plaza Francia de Altamira',       'Chacao',      'Chacao',     'Miranda',          'Plaza emblemática con obelisco y espejo de agua al pie del Ávila.',            'disponible',               TRUE,  'excelente',  10.496050, -66.848900,  880.00),
    ('Centro Histórico de Petare',      'Petare',      'Sucre',      'Miranda',          'Casco colonial con calles empedradas, iglesia Dulce Nombre de Jesús y museos.','disponible',               TRUE,  'bueno',      10.476800, -66.805400,  845.00),
    ('Hacienda Cacaotera de Barlovento','Higuerote',   'Brión',      'Miranda',          'Finca tradicional de cultivo y procesamiento artesanal del cacao mirandino.',  'disponible',               FALSE, 'bueno',      10.483500, -66.102200,   15.00),
    ('Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida',           'Templo neoclásico andino frente a la Plaza Bolívar de Mérida.',                'disponible',               FALSE, 'excelente',   8.597750, -71.144500, 1630.00),
    ('Estación Barinitas Teleférico',   'Arias',       'Libertador', 'Mérida',           'Estación base del Sistema Teleférico Mukumbarí hacia la Sierra Nevada.',       'disponible',               FALSE, 'excelente',   8.594800, -71.139100, 1577.00),
    ('Casco Histórico de Coro',         'Santa Ana',   'Miranda',    'Falcón',           'Conjunto colonial de arquitectura de tierra declarado Patrimonio UNESCO.',     'disponible',               TRUE,  'bueno',      11.409500, -69.676200,   21.00),
    ('Castillo San Carlos de Borromeo', 'Aguirre',     'Maneiro',    'Nueva Esparta',    'Fortaleza costera del siglo XVII en la bahía de Pampatar.',                    'disponible',               FALSE, 'bueno',      10.996400, -63.796800,   12.00),
    ('Casa del Congreso de Angostura',  'Catedral',    'Angostura del Orinoco', 'Bolívar', 'Edificio colonial sede del histórico Congreso de 1819.',                     'cerrado_permanentemente',  FALSE, 'deficiente',  8.145900, -63.551700,   54.00);

-- Categorías asignadas (mínimo 1 por cada hito)
INSERT INTO hito_categoria (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_categoria) VALUES
    ('Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', 'Plaza Patrimonial'),
    ('Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', 'Monumento Histórico'),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'Museo'),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'Arquitectura Colonial'),
    ('Catedral de Caracas',             'Catedral',    'Libertador', 'Distrito Capital', 'Arquitectura Colonial'),
    ('Panteón Nacional',                'Altagracia',  'Libertador', 'Distrito Capital', 'Monumento Histórico'),
    ('Iglesia de San José de Caracas',  'San José',    'Libertador', 'Distrito Capital', 'Arquitectura Colonial'),
    ('Museo de Arte Contemporáneo',     'San Agustín', 'Libertador', 'Distrito Capital', 'Museo'),
    ('Museo de Arte Contemporáneo',     'San Agustín', 'Libertador', 'Distrito Capital', 'Obra Urbana'),
    ('Mirador Torre Parque Central',    'San Agustín', 'Libertador', 'Distrito Capital', 'Mirador'),
    ('Teatro Teresa Carreño',           'San Agustín', 'Libertador', 'Distrito Capital', 'Obra Urbana'),
    ('Plaza Francia de Altamira',       'Chacao',      'Chacao',     'Miranda',          'Plaza Patrimonial'),
    ('Plaza Francia de Altamira',       'Chacao',      'Chacao',     'Miranda',          'Obra Urbana'),
    ('Centro Histórico de Petare',      'Petare',      'Sucre',      'Miranda',          'Arquitectura Colonial'),
    ('Hacienda Cacaotera de Barlovento','Higuerote',   'Brión',      'Miranda',          'Parque Natural'),
    ('Hacienda Cacaotera de Barlovento','Higuerote',   'Brión',      'Miranda',          'Mercado Tradicional'),
    ('Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida',           'Arquitectura Colonial'),
    ('Estación Barinitas Teleférico',   'Arias',       'Libertador', 'Mérida',           'Mirador'),
    ('Estación Barinitas Teleférico',   'Arias',       'Libertador', 'Mérida',           'Parque Natural'),
    ('Casco Histórico de Coro',         'Santa Ana',   'Miranda',    'Falcón',           'Arquitectura Colonial'),
    ('Casco Histórico de Coro',         'Santa Ana',   'Miranda',    'Falcón',           'Monumento Histórico'),
    ('Castillo San Carlos de Borromeo', 'Aguirre',     'Maneiro',    'Nueva Esparta',    'Monumento Histórico'),
    ('Casa del Congreso de Angostura',  'Catedral',    'Angostura del Orinoco', 'Bolívar', 'Monumento Histórico');

-- Horarios de visita (para TODOS los hitos con libre_acceso = FALSE)
INSERT INTO horario_visita (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, dia_semana, hora_apertura, hora_cierre) VALUES
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'martes',    '09:00', '16:30'),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'miercoles', '09:00', '16:30'),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'jueves',    '09:00', '16:30'),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'viernes',   '09:00', '16:30'),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'sabado',    '09:00', '16:30'),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'domingo',   '09:00', '15:00'),
    ('Catedral de Caracas',             'Catedral',    'Libertador', 'Distrito Capital', 'lunes',     '08:00', '17:00'),
    ('Catedral de Caracas',             'Catedral',    'Libertador', 'Distrito Capital', 'domingo',   '07:30', '13:00'),
    ('Panteón Nacional',                'Altagracia',  'Libertador', 'Distrito Capital', 'martes',    '09:00', '16:00'),
    ('Panteón Nacional',                'Altagracia',  'Libertador', 'Distrito Capital', 'sabado',    '09:00', '16:00'),
    ('Iglesia de San José de Caracas',  'San José',    'Libertador', 'Distrito Capital', 'domingo',   '08:00', '12:00'),
    ('Museo de Arte Contemporáneo',     'San Agustín', 'Libertador', 'Distrito Capital', 'miercoles', '10:00', '17:00'),
    ('Museo de Arte Contemporáneo',     'San Agustín', 'Libertador', 'Distrito Capital', 'sabado',    '10:00', '17:00'),
    ('Mirador Torre Parque Central',    'San Agustín', 'Libertador', 'Distrito Capital', 'sabado',    '10:00', '18:00'),
    ('Teatro Teresa Carreño',           'San Agustín', 'Libertador', 'Distrito Capital', 'jueves',    '10:00', '19:00'),
    ('Teatro Teresa Carreño',           'San Agustín', 'Libertador', 'Distrito Capital', 'viernes',   '10:00', '20:00'),
    ('Hacienda Cacaotera de Barlovento','Higuerote',   'Brión',      'Miranda',          'sabado',    '08:30', '16:30'),
    ('Hacienda Cacaotera de Barlovento','Higuerote',   'Brión',      'Miranda',          'domingo',   '08:30', '16:00'),
    ('Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida',           'lunes',     '08:00', '18:00'),
    ('Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida',           'domingo',   '07:00', '19:00'),
    ('Estación Barinitas Teleférico',   'Arias',       'Libertador', 'Mérida',           'miercoles', '08:00', '16:00'),
    ('Estación Barinitas Teleférico',   'Arias',       'Libertador', 'Mérida',           'sabado',    '08:00', '16:00'),
    ('Castillo San Carlos de Borromeo', 'Aguirre',     'Maneiro',    'Nueva Esparta',    'martes',    '09:00', '17:30'),
    ('Castillo San Carlos de Borromeo', 'Aguirre',     'Maneiro',    'Nueva Esparta',    'domingo',   '09:00', '17:00'),
    ('Casa del Congreso de Angostura',  'Catedral',    'Angostura del Orinoco', 'Bolívar', 'martes',  '09:00', '15:00');

COMMIT;

-- Adscripción institucional de hitos
INSERT INTO hito_institucion (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, rif_institucional) VALUES
    ('Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', 'G-20000003-3'),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'G-20000001-1'),
    ('Panteón Nacional',                'Altagracia',  'Libertador', 'Distrito Capital', 'G-20000001-1'),
    ('Teatro Teresa Carreño',           'San Agustín', 'Libertador', 'Distrito Capital', 'G-20000003-3'),
    ('Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida',           'G-20000004-4'),
    ('Estación Barinitas Teleférico',   'Arias',       'Libertador', 'Mérida',           'G-20000002-2'),
    ('Casco Histórico de Coro',         'Santa Ana',   'Miranda',    'Falcón',           'G-20000001-1'),
    ('Castillo San Carlos de Borromeo', 'Aguirre',     'Maneiro',    'Nueva Esparta',    'G-20000001-1');

-- Eventos culturales y su vínculo con hitos
INSERT INTO evento (nombre_evento, fecha_inicio, descripcion, tipo_actividad, fecha_fin) VALUES
    ('Festival de Patrimonio Caraqueño',  CURRENT_DATE + 5,  'Recorridos guiados nocturnos y conciertos de cámara en el casco histórico.', 'Festival Cultural',   CURRENT_DATE + 12),
    ('Feria del Cacao Venezolano',        CURRENT_DATE + 10, 'Cata de chocolate artesanal y muestra de productores mirandinos.',          'Feria Gastronómica',  CURRENT_DATE + 14),
    ('Encuentro Coral Andino',            CURRENT_DATE + 15, 'Presentaciones corales en templos históricos de Mérida.',                   'Concierto',           CURRENT_DATE + 18),
    ('Jornada de Arquitectura de Tierra', CURRENT_DATE + 20, 'Talleres de conservación patrimonial en el casco colonial de Coro.',        'Taller Patrimonial',  CURRENT_DATE + 22);

INSERT INTO hito_evento (nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado, nombre_evento, fecha_inicio_evento) VALUES
    ('Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', 'Festival de Patrimonio Caraqueño',  CURRENT_DATE + 5),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 'Festival de Patrimonio Caraqueño',  CURRENT_DATE + 5),
    ('Hacienda Cacaotera de Barlovento','Higuerote',   'Brión',      'Miranda',          'Feria del Cacao Venezolano',        CURRENT_DATE + 10),
    ('Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida',           'Encuentro Coral Andino',            CURRENT_DATE + 15),
    ('Casco Histórico de Coro',         'Santa Ana',   'Miranda',    'Falcón',           'Jornada de Arquitectura de Tierra', CURRENT_DATE + 20);


-- ============================================================================
-- §4. PUNTOS DE ANCLAJE RA (anclaje_ra — Módulo 3)
--     Alrededor de Plaza Bolívar (10.506000, -66.914600, elev 900.00):
--       * Anclajes 1..3 (~11.3 m, ~27.8 m y ~43.0 m) => DENTRO de 50 m
--       * Anclaje de Catedral (~75.6 m) => FUERA de 50 m, DENTRO de 100 m
-- ============================================================================
INSERT INTO anclaje_ra (
    nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
    nro_anclaje, latitud, longitud, altitud,
    azimut, inclinacion, rotacion, id_recurso_3d, radio_activacion_m, escala
) VALUES
    ('Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', 1, 10.506100, -66.914600,  902.00,  45.00,  5.00,  0.00, 'MODEL3D-ESTATUA-BOLIVAR-V1',   25.00, 1.000),
    ('Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', 2, 10.506000, -66.914850,  905.00, 120.00,  0.00, 15.00, 'MODEL3D-FUENTE-COLONIAL-1874', 35.00, 1.250),
    ('Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', 3, 10.505650, -66.914750,  908.00, 210.50, -5.00, 30.00, 'MODEL3D-PLACA-HISTORICA-RA',   45.00, 0.850),
    ('Catedral de Caracas',             'Catedral',    'Libertador', 'Distrito Capital', 1, 10.506680, -66.914600,  901.00,  90.00, 10.00,  0.00, 'MODEL3D-CAMPANARIO-1674',      30.00, 1.500),
    ('Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', 1, 10.505120, -66.913580,  902.50, 180.00,  0.00,  0.00, 'MODEL3D-PATIO-GRANADOS-1783',  20.00, 1.000),
    ('Panteón Nacional',                'Altagracia',  'Libertador', 'Distrito Capital', 1, 10.511950, -66.911920,  932.00,   0.00, 12.00,  0.00, 'MODEL3D-MAUSOLEO-INTERIOR',    40.00, 1.800),
    ('Teatro Teresa Carreño',           'San Agustín', 'Libertador', 'Distrito Capital', 1, 10.498750, -66.898650,  900.00, 270.00,  0.00, 45.00, 'MODEL3D-SALA-RIOS-REYNA',      35.00, 1.200),
    ('Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida',           1,  8.597750, -71.144500, 1635.00,  60.00, 15.00,  0.00, 'MODEL3D-FACHADA-ANDINA-MER',   30.00, 1.400),
    ('Casco Histórico de Coro',         'Santa Ana',   'Miranda',    'Falcón',           1, 11.409500, -69.676200,   23.00, 315.00,  0.00, 10.00, 'MODEL3D-CASA-VENTANAS-HIERRO', 40.00, 1.100),
    ('Castillo San Carlos de Borromeo', 'Aguirre',     'Maneiro',    'Nueva Esparta',    1, 10.996400, -63.796800,   16.00, 135.00, -3.00,  0.00, 'MODEL3D-CANON-FORTALEZA-1662', 35.00, 1.300);


-- ============================================================================
-- §5. RED VIAL Y PARADAS DE TRANSPORTE (via, tramo_via, parada_transporte)
--     Incluye 1 vía en 'cierre_parcial' y 1 en 'cierre_total' (para pruebas).
-- ============================================================================
BEGIN;

INSERT INTO via (nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo) VALUES
    ('Bulevar Panteón',                'Libertador', 'Distrito Capital', 'bulevar',   'operativa'),
    ('Avenida Universidad',            'Libertador', 'Distrito Capital', 'avenida',   'operativa'),
    ('Avenida Bolívar',                'Libertador', 'Distrito Capital', 'avenida',   'cierre_parcial'),
    ('Calle Real de San José',         'Libertador', 'Distrito Capital', 'calle',     'cierre_total'),
    ('Avenida Francisco de Miranda',   'Chacao',     'Miranda',          'avenida',   'operativa'),
    ('Avenida 3 Independencia',        'Libertador', 'Mérida',           'avenida',   'operativa'),
    ('Paseo Talavera',                 'Miranda',    'Falcón',           'camineria', 'operativa'),
    ('Malecón de Pampatar',            'Maneiro',    'Nueva Esparta',    'bulevar',   'operativa');

-- Tramos (toda vía tiene nro_tramo = 1 en el mismo municipio/estado)
INSERT INTO tramo_via (
    nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo,
    longitud_m, condicion_terreno, tiene_escalinata,
    origen_latitud, origen_longitud, origen_elevacion,
    destino_latitud, destino_longitud, destino_elevacion,
    nombre_parroquia, nombre_municipio_parroquia, nombre_estado_parroquia
) VALUES
    ('Bulevar Panteón',              'Libertador', 'Distrito Capital', 1,  450.00, 'adoquin',  FALSE, 10.506000, -66.914600,  900.00, 10.509000, -66.913200,  914.00, 'Catedral',    'Libertador', 'Distrito Capital'),
    ('Bulevar Panteón',              'Libertador', 'Distrito Capital', 2,  380.00, 'adoquin',  TRUE,  10.509000, -66.913200,  914.00, 10.511950, -66.911920,  928.00, 'Altagracia',  'Libertador', 'Distrito Capital'),
    ('Avenida Universidad',          'Libertador', 'Distrito Capital', 1,  620.00, 'asfalto',  FALSE, 10.504800, -66.915200,  898.00, 10.504500, -66.909600,  896.00, 'Catedral',    'Libertador', 'Distrito Capital'),
    ('Avenida Bolívar',              'Libertador', 'Distrito Capital', 1,  750.00, 'asfalto',  FALSE, 10.502100, -66.907000,  896.00, 10.498900, -66.899000,  892.00, 'San Agustín', 'Libertador', 'Distrito Capital'),
    ('Calle Real de San José',       'Libertador', 'Distrito Capital', 1,  310.00, 'concreto', TRUE,  10.510500, -66.908500,  912.00, 10.511200, -66.906800,  918.00, 'San José',    'Libertador', 'Distrito Capital'),
    ('Avenida Francisco de Miranda', 'Chacao',     'Miranda',          1,  850.00, 'asfalto',  FALSE, 10.495800, -66.854000,  878.00, 10.496050, -66.848900,  880.00, 'Chacao',      'Chacao',     'Miranda'),
    ('Avenida 3 Independencia',      'Libertador', 'Mérida',           1,  520.00, 'asfalto',  FALSE,  8.595500, -71.147000, 1618.00,  8.597750, -71.144500, 1630.00, 'El Sagrario', 'Libertador', 'Mérida'),
    ('Avenida 3 Independencia',      'Libertador', 'Mérida',           2,  480.00, 'concreto', TRUE,   8.597750, -71.144500, 1630.00,  8.594800, -71.139100, 1577.00, 'Arias',       'Libertador', 'Mérida'),
    ('Paseo Talavera',               'Miranda',    'Falcón',           1,  290.00, 'adoquin',  FALSE, 11.408800, -69.677500,   20.00, 11.409500, -69.676200,   21.00, 'Santa Ana',   'Miranda',    'Falcón'),
    ('Malecón de Pampatar',          'Maneiro',    'Nueva Esparta',    1,  410.00, 'concreto', FALSE, 10.994500, -63.798500,    8.00, 10.996400, -63.796800,   12.00, 'Aguirre',     'Maneiro',    'Nueva Esparta');

COMMIT;

INSERT INTO tramo_via_modo (nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, modo_permitido) VALUES
    ('Bulevar Panteón',              'Libertador', 'Distrito Capital', 1, 'a_pie'),
    ('Bulevar Panteón',              'Libertador', 'Distrito Capital', 1, 'vehiculo_adaptado'),
    ('Bulevar Panteón',              'Libertador', 'Distrito Capital', 2, 'a_pie'),
    ('Avenida Universidad',          'Libertador', 'Distrito Capital', 1, 'a_pie'),
    ('Avenida Universidad',          'Libertador', 'Distrito Capital', 1, 'transporte_publico'),
    ('Avenida Bolívar',              'Libertador', 'Distrito Capital', 1, 'transporte_publico'),
    ('Avenida Bolívar',              'Libertador', 'Distrito Capital', 1, 'vehiculo_adaptado'),
    ('Calle Real de San José',       'Libertador', 'Distrito Capital', 1, 'a_pie'),
    ('Avenida Francisco de Miranda', 'Chacao',     'Miranda',          1, 'a_pie'),
    ('Avenida Francisco de Miranda', 'Chacao',     'Miranda',          1, 'bicicleta'),
    ('Avenida Francisco de Miranda', 'Chacao',     'Miranda',          1, 'transporte_publico'),
    ('Avenida 3 Independencia',      'Libertador', 'Mérida',           1, 'a_pie'),
    ('Avenida 3 Independencia',      'Libertador', 'Mérida',           1, 'transporte_publico'),
    ('Avenida 3 Independencia',      'Libertador', 'Mérida',           2, 'a_pie'),
    ('Paseo Talavera',               'Miranda',    'Falcón',           1, 'a_pie'),
    ('Paseo Talavera',               'Miranda',    'Falcón',           1, 'vehiculo_adaptado'),
    ('Malecón de Pampatar',          'Maneiro',    'Nueva Esparta',    1, 'a_pie'),
    ('Malecón de Pampatar',          'Maneiro',    'Nueva Esparta',    1, 'bicicleta');

INSERT INTO via_institucion (nombre_via, nombre_municipio, nombre_estado, rif_institucional) VALUES
    ('Bulevar Panteón',              'Libertador', 'Distrito Capital', 'G-20000003-3'),
    ('Avenida Universidad',          'Libertador', 'Distrito Capital', 'G-20000003-3'),
    ('Avenida Bolívar',              'Libertador', 'Distrito Capital', 'G-20000003-3'),
    ('Avenida 3 Independencia',      'Libertador', 'Mérida',           'G-20000004-4'),
    ('Paseo Talavera',               'Miranda',    'Falcón',           'G-20000001-1'),
    ('Malecón de Pampatar',          'Maneiro',    'Nueva Esparta',    'G-20000001-1');

-- 8 Paradas de transporte (transacción atómica para cumplir trg_parada_activa_requiere_via_habilitada_def)
BEGIN;

INSERT INTO parada_transporte (
    cod_terminal, nombre, modalidad, tarifa_basica, nivel_accesibilidad,
    estado_disponibilidad, frecuencia_paso_min, aforo_maximo,
    latitud, longitud, elevacion, hora_apertura, hora_cierre,
    tiene_techo, tiene_iluminacion, tiene_taquilla,
    tiene_vigilancia, tiene_estacionamiento, tiene_resguardo_bicicletas
) VALUES
    ('CCS-MET-01', 'Estación Metro Capitolio',         'metro',          15.00, 'total',   'activa',            4, 600, 10.505200, -66.915400,  897.00, '05:30', '23:00', TRUE,  TRUE,  TRUE,  TRUE,  FALSE, FALSE),
    ('CCS-MET-02', 'Estación Metro Bellas Artes',      'metro',          15.00, 'total',   'activa',            5, 550, 10.499500, -66.898900,  893.00, '05:30', '23:00', TRUE,  TRUE,  TRUE,  TRUE,  FALSE, TRUE),
    ('CCS-BUS-03', 'Parada Bulevar Panteón Sur',       'autobus_urbano', 20.00, 'parcial', 'activa',           10,  80, 10.507100, -66.914100,  904.00, '06:00', '21:00', TRUE,  TRUE,  FALSE, TRUE,  FALSE, FALSE),
    ('MIR-MET-04', 'Estación Metro Altamira',          'metro',          15.00, 'total',   'activa',            4, 700, 10.496200, -66.849200,  880.00, '05:30', '23:00', TRUE,  TRUE,  TRUE,  TRUE,  TRUE,  TRUE),
    ('MER-TEL-05', 'Terminal Teleférico Mukumbarí',    'teleferico',    180.00, 'total',   'activa',           20, 240,  8.594800, -71.139100, 1577.00, '08:00', '16:30', TRUE,  TRUE,  TRUE,  TRUE,  TRUE,  TRUE),
    ('NES-EMB-06', 'Embarcadero Bahía de Pampatar',    'embarcadero',    60.00, 'parcial', 'activa',           30, 120, 10.995800, -63.797200,    3.00, '07:00', '18:00', TRUE,  TRUE,  TRUE,  TRUE,  TRUE,  FALSE),
    ('FAL-BUS-07', 'Parada Casco Colonial Coro',       'autobus_urbano', 18.00, 'parcial', 'en_mantenimiento', 15,  60, 11.409000, -69.677000,   20.00, '06:30', '20:00', TRUE,  FALSE, FALSE, FALSE, FALSE, FALSE),
    ('CCS-BUS-08', 'Parada Avenida Bolívar Este',      'autobus_urbano', 20.00, 'ninguna', 'fuera_de_servicio',12,  75, 10.501500, -66.904500,  895.00, '06:00', '20:00', FALSE, TRUE,  FALSE, FALSE, FALSE, FALSE);

INSERT INTO parada_via (cod_terminal, nombre_via, nombre_municipio, nombre_estado) VALUES
    ('CCS-MET-01', 'Avenida Universidad',          'Libertador', 'Distrito Capital'),
    ('CCS-MET-01', 'Bulevar Panteón',              'Libertador', 'Distrito Capital'),
    ('CCS-MET-02', 'Avenida Bolívar',              'Libertador', 'Distrito Capital'),
    ('CCS-BUS-03', 'Bulevar Panteón',              'Libertador', 'Distrito Capital'),
    ('MIR-MET-04', 'Avenida Francisco de Miranda', 'Chacao',     'Miranda'),
    ('MER-TEL-05', 'Avenida 3 Independencia',      'Libertador', 'Mérida'),
    ('NES-EMB-06', 'Malecón de Pampatar',          'Maneiro',    'Nueva Esparta'),
    ('FAL-BUS-07', 'Paseo Talavera',               'Miranda',    'Falcón'),
    ('CCS-BUS-08', 'Avenida Bolívar',              'Libertador', 'Distrito Capital');

COMMIT;

INSERT INTO parada_hito (cod_terminal, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) VALUES
    ('CCS-MET-01', 'Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital'),
    ('CCS-MET-01', 'Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital'),
    ('CCS-MET-01', 'Catedral de Caracas',             'Catedral',    'Libertador', 'Distrito Capital'),
    ('CCS-BUS-03', 'Panteón Nacional',                'Altagracia',  'Libertador', 'Distrito Capital'),
    ('CCS-MET-02', 'Museo de Arte Contemporáneo',     'San Agustín', 'Libertador', 'Distrito Capital'),
    ('CCS-MET-02', 'Teatro Teresa Carreño',           'San Agustín', 'Libertador', 'Distrito Capital'),
    ('MIR-MET-04', 'Plaza Francia de Altamira',       'Chacao',      'Chacao',     'Miranda'),
    ('MER-TEL-05', 'Estación Barinitas Teleférico',   'Arias',       'Libertador', 'Mérida'),
    ('MER-TEL-05', 'Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida'),
    ('NES-EMB-06', 'Castillo San Carlos de Borromeo', 'Aguirre',     'Maneiro',    'Nueva Esparta'),
    ('FAL-BUS-07', 'Casco Histórico de Coro',         'Santa Ana',   'Miranda',    'Falcón');


-- ============================================================================
-- §6. MONITOREO DE ALERTAS E INCIDENCIAS + PRÓRROGAS (Módulo 2 — Reporte 2)
--     12 incidencias cubriendo preliminar (3), activo (4), resuelto (4) y
--     rechazado (1), afectando hitos y tramos, con tiempos de resolución
--     realistas y 4 prórrogas válidas.
-- ============================================================================
DO $$
DECLARE
    v_cta_vis1 INT;
    v_cta_vis2 INT;
    v_cta_vis3 INT;
    v_cta_guia INT;
    v_cta_ipc  INT;
    v_cta_fun  INT;
    v_inc      INT;
BEGIN
    SELECT id_cuenta INTO v_cta_vis1 FROM visitante   WHERE numero_documento = 'V-26123456';
    SELECT id_cuenta INTO v_cta_vis2 FROM visitante   WHERE numero_documento = 'V-27456789';
    SELECT id_cuenta INTO v_cta_vis3 FROM visitante   WHERE numero_documento = 'V-28901234';
    SELECT id_cuenta INTO v_cta_guia FROM guia        WHERE nro_rtn = 'RTN-00101';
    SELECT id_cuenta INTO v_cta_ipc  FROM institucion WHERE rif_institucional = 'G-20000001-1';
    SELECT id_cuenta INTO v_cta_fun  FROM institucion WHERE rif_institucional = 'G-20000003-3';

    -- --- 3 INCIDENCIAS PRELIMINARES (generadas por visitantes/guías, pendientes de verificación) ---
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '6 hours', CURRENT_DATE + 5,
        'Luminarias apagadas en el flanco norte de la Plaza Bolívar.',
        'falla_suministro', 'preliminar', 'medio', v_cta_vis1,
        'Plaza Bolívar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital'
    );

    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '3 hours', CURRENT_DATE + 2,
        'Concentración ciudadana con cierre intermitente del paso peatonal.',
        'manifestacion', 'preliminar', 'bajo', v_cta_vis2,
        'Avenida Universidad', 'Libertador', 'Distrito Capital', 1
    );

    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '2 hours', CURRENT_DATE + 7,
        'Filtración leve reportada en la galería lateral del Museo de Arte Contemporáneo.',
        'restauracion', 'preliminar', 'critico', v_cta_guia,
        'Museo de Arte Contemporáneo', 'San Agustín', 'Libertador', 'Distrito Capital'
    );

    -- --- 4 INCIDENCIAS ACTIVAS (confirmadas por institución, con 4 prórrogas válidas) ---
    -- Incidencia 4 (hito, critico, confirmada + 2 prórrogas)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '5 days', CURRENT_DATE + 4,
        'Trabajos de consolidación estructural en el campanario de la Iglesia de San José.',
        'restauracion', 'preliminar', 'critico', v_cta_vis1,
        'Iglesia de San José de Caracas', 'San José', 'Libertador', 'Distrito Capital'
    ) RETURNING numero_reporte INTO v_inc;
    UPDATE incidencia
       SET estado_reporte = 'activo',
           rif_institucion_confirma = 'G-20000001-1',
           fecha_hora_confirmacion  = CURRENT_TIMESTAMP - INTERVAL '4 days 18 hours'
     WHERE numero_reporte = v_inc;
    INSERT INTO incidencia_prorroga (numero_reporte, nueva_fecha_resolucion, justificacion, fecha_registro) VALUES
        (v_inc, CURRENT_DATE + 10, 'Espera de mortero de cal artesanal especializado para restauración.', CURRENT_TIMESTAMP - INTERVAL '2 days'),
        (v_inc, CURRENT_DATE + 18, 'Lluvias retrasaron el curado de la bóveda principal.',                CURRENT_TIMESTAMP - INTERVAL '1 day');

    -- Incidencia 5 (tramo, critico, reportada por institución y activa + 1 prórroga)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        rif_institucion_confirma, fecha_hora_confirmacion,
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '3 days', CURRENT_DATE + 3,
        'Desprendimiento de talud menor bloqueando el acceso de la Calle Real de San José.',
        'derrumbe', 'activo', 'critico', v_cta_fun,
        'G-20000003-3', CURRENT_TIMESTAMP - INTERVAL '2 days 22 hours',
        'Calle Real de San José', 'Libertador', 'Distrito Capital', 1
    ) RETURNING numero_reporte INTO v_inc;
    INSERT INTO incidencia_prorroga (numero_reporte, nueva_fecha_resolucion, justificacion, fecha_registro) VALUES
        (v_inc, CURRENT_DATE + 9, 'Se requiere maquinaria pesada adicional para estabilizar el muro.', CURRENT_TIMESTAMP - INTERVAL '12 hours');

    -- Incidencia 6 (tramo, medio, confirmada + 1 prórroga)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '2 days', CURRENT_DATE + 5,
        'Bacheo y reemplazo de drenaje en canal derecho de la Avenida Bolívar.',
        'restauracion', 'preliminar', 'medio', v_cta_guia,
        'Avenida Bolívar', 'Libertador', 'Distrito Capital', 1
    ) RETURNING numero_reporte INTO v_inc;
    UPDATE incidencia
       SET estado_reporte = 'activo',
           rif_institucion_confirma = 'G-20000003-3',
           fecha_hora_confirmacion  = CURRENT_TIMESTAMP - INTERVAL '1 day 20 hours'
     WHERE numero_reporte = v_inc;
    INSERT INTO incidencia_prorroga (numero_reporte, nueva_fecha_resolucion, justificacion, fecha_registro) VALUES
        (v_inc, CURRENT_DATE + 12, 'Ampliación de trabajos de asfaltado hacia el cruce peatonal.', CURRENT_TIMESTAMP - INTERVAL '6 hours');

    -- Incidencia 7 (hito, bajo, activa sin prórroga)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        rif_institucion_confirma, fecha_hora_confirmacion,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '1 day', CURRENT_DATE + 6,
        'Mantenimiento preventivo de barandas en la rampa de acceso del Mirador.',
        'restauracion', 'activo', 'bajo', v_cta_ipc,
        'G-20000001-1', CURRENT_TIMESTAMP - INTERVAL '23 hours',
        'Mirador Torre Parque Central', 'San Agustín', 'Libertador', 'Distrito Capital'
    );

    -- --- 4 INCIDENCIAS RESUELTAS (con tiempos reales de resolución para Reporte 2) ---
    -- Incidencia 8 (critico, resuelta en 18 horas)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '10 days', CURRENT_DATE + 1,
        'Falla eléctrica en sistema de climatización de la Casa Natal del Libertador.',
        'falla_suministro', 'preliminar', 'critico', v_cta_vis1,
        'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital'
    ) RETURNING numero_reporte INTO v_inc;
    UPDATE incidencia
       SET estado_reporte = 'activo',
           rif_institucion_confirma = 'G-20000001-1',
           fecha_hora_confirmacion  = CURRENT_TIMESTAMP - INTERVAL '9 days 22 hours'
     WHERE numero_reporte = v_inc;
    UPDATE incidencia
       SET estado_reporte = 'resuelto',
           rif_institucion_cierra = 'G-20000001-1',
           fecha_hora_cierre      = CURRENT_TIMESTAMP - INTERVAL '9 days 6 hours'
     WHERE numero_reporte = v_inc;

    -- Incidencia 9 (medio, resuelta en 36 horas)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '8 days', CURRENT_DATE + 1,
        'Reposición de adoquines sueltos en el Bulevar Panteón tramo 1.',
        'restauracion', 'preliminar', 'medio', v_cta_vis2,
        'Bulevar Panteón', 'Libertador', 'Distrito Capital', 1
    ) RETURNING numero_reporte INTO v_inc;
    UPDATE incidencia
       SET estado_reporte = 'activo',
           rif_institucion_confirma = 'G-20000003-3',
           fecha_hora_confirmacion  = CURRENT_TIMESTAMP - INTERVAL '7 days 20 hours'
     WHERE numero_reporte = v_inc;
    UPDATE incidencia
       SET estado_reporte = 'resuelto',
           rif_institucion_cierra = 'G-20000003-3',
           fecha_hora_cierre      = CURRENT_TIMESTAMP - INTERVAL '6 days 12 hours'
     WHERE numero_reporte = v_inc;

    -- Incidencia 10 (medio, resuelta en 24 horas)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '7 days', CURRENT_DATE + 1,
        'Limpieza de drenajes pluviales tras lluvia intensa en el Casco Histórico de Coro.',
        'otro', 'preliminar', 'medio', v_cta_vis3,
        'Casco Histórico de Coro', 'Santa Ana', 'Miranda', 'Falcón'
    ) RETURNING numero_reporte INTO v_inc;
    UPDATE incidencia
       SET estado_reporte = 'activo',
           rif_institucion_confirma = 'G-20000001-1',
           fecha_hora_confirmacion  = CURRENT_TIMESTAMP - INTERVAL '6 days 22 hours'
     WHERE numero_reporte = v_inc;
    UPDATE incidencia
       SET estado_reporte = 'resuelto',
           rif_institucion_cierra = 'G-20000001-1',
           fecha_hora_cierre      = CURRENT_TIMESTAMP - INTERVAL '6 days'
     WHERE numero_reporte = v_inc;

    -- Incidencia 11 (bajo, resuelta en 12 horas)
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '4 days', CURRENT_DATE + 1,
        'Señalización turística desplazada en el acceso de la Catedral de Mérida.',
        'otro', 'preliminar', 'bajo', v_cta_guia,
        'Catedral Basílica de Mérida', 'El Sagrario', 'Libertador', 'Mérida'
    ) RETURNING numero_reporte INTO v_inc;
    UPDATE incidencia
       SET estado_reporte = 'activo',
           rif_institucion_confirma = 'G-20000004-4',
           fecha_hora_confirmacion  = CURRENT_TIMESTAMP - INTERVAL '3 days 22 hours'
     WHERE numero_reporte = v_inc;
    UPDATE incidencia
       SET estado_reporte = 'resuelto',
           rif_institucion_cierra = 'G-20000004-4',
           fecha_hora_cierre      = CURRENT_TIMESTAMP - INTERVAL '3 days 12 hours'
     WHERE numero_reporte = v_inc;

    -- --- 1 INCIDENCIA RECHAZADA (falso reporte descartado por institución) ---
    INSERT INTO incidencia (
        fecha_hora_deteccion, fecha_estimada_resolucion, descripcion,
        tipo_incidencia, estado_reporte, nivel_severidad, id_cuenta_genera,
        nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
    ) VALUES (
        CURRENT_TIMESTAMP - INTERVAL '5 days', CURRENT_DATE + 1,
        'Reporte duplicado de cierre en el Teatro Teresa Carreño (verificado abierto).',
        'otro', 'preliminar', 'bajo', v_cta_vis3,
        'Teatro Teresa Carreño', 'San Agustín', 'Libertador', 'Distrito Capital'
    ) RETURNING numero_reporte INTO v_inc;
    UPDATE incidencia
       SET estado_reporte = 'rechazado',
           rif_institucion_cierra = 'G-20000003-3',
           fecha_hora_cierre      = CURRENT_TIMESTAMP - INTERVAL '4 days 20 hours'
     WHERE numero_reporte = v_inc;
END
$$;


-- ============================================================================
-- §7. RUTAS, PASOS Y GUÍAS (base coherente para cobertura completa de 49 tablas)
--     Incluye 2 "Ruta del Cacao" en distintos estados/municipios (caso del enunciado).
-- ============================================================================
INSERT INTO ruta (nombre_ruta, nombre_municipio, nombre_estado, descripcion, mejor_horario_inicio, nivel_dificultad) VALUES
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 'Recorrido patrimonial por plazas, museos y el Bulevar Panteón.',   '09:00', 'facil'),
    ('Ruta del Cacao',                      'Brión',      'Miranda',          'Experiencia agroturística por haciendas cacaoteras de Barlovento.', '08:30', 'moderado'),
    ('Ruta del Cacao',                      'Libertador', 'Mérida',           'Itinerario andino del cacao criollo y centro histórico merideño.',  '09:00', 'moderado'),
    ('Paseo Colonial de Coro',              'Miranda',    'Falcón',           'Circuito personalizado por casonas de adobe y plazas de Coro.',     '16:00', 'facil');

INSERT INTO ruta_fija (nombre_ruta, nombre_municipio, nombre_estado, rif_institucion_curadora) VALUES
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 'G-20000003-3'),
    ('Ruta del Cacao',                      'Brión',      'Miranda',          'G-20000001-1');

INSERT INTO ruta_dinamica (nombre_ruta, nombre_municipio, nombre_estado, fecha_creacion, tipo_documento, numero_documento) VALUES
    ('Ruta del Cacao',         'Libertador', 'Mérida', CURRENT_TIMESTAMP - INTERVAL '12 days', 'cedula', 'V-26123456'),
    ('Paseo Colonial de Coro', 'Miranda',    'Falcón', CURRENT_TIMESTAMP - INTERVAL '6 days',  'cedula', 'V-27456789');

INSERT INTO paso_ruta (
    nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden,
    modo_traslado, tiempo_estimado_min,
    nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito,
    cod_terminal
) VALUES
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 1, 'transporte_publico', 0,  NULL, NULL, NULL, NULL, 'CCS-MET-01'),
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 2, 'a_pie',              8,  'Plaza Bolívar de Caracas',         'Catedral',   'Libertador', 'Distrito Capital', NULL),
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 3, 'a_pie',              6,  'Casa Natal del Libertador',        'Catedral',   'Libertador', 'Distrito Capital', NULL),
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 4, 'a_pie',             12,  'Panteón Nacional',                 'Altagracia', 'Libertador', 'Distrito Capital', NULL),
    ('Ruta del Cacao',                      'Brión',      'Miranda',          1, 'vehiculo_adaptado',  0,  'Hacienda Cacaotera de Barlovento', 'Higuerote',  'Brión',      'Miranda',          NULL),
    ('Ruta del Cacao',                      'Libertador', 'Mérida',           1, 'a_pie',              0,  'Catedral Basílica de Mérida',      'El Sagrario','Libertador', 'Mérida',           NULL),
    ('Ruta del Cacao',                      'Libertador', 'Mérida',           2, 'a_pie',             15,  NULL, NULL, NULL, NULL, 'MER-TEL-05'),
    ('Paseo Colonial de Coro',              'Miranda',    'Falcón',           1, 'a_pie',              0,  'Casco Histórico de Coro',          'Santa Ana',  'Miranda',    'Falcón',           NULL);

INSERT INTO paso_ruta_tramo (
    nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta, nro_orden,
    nombre_via, nombre_municipio_via, nombre_estado_via, nro_tramo, orden_tramo
) VALUES
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 2, 'Avenida Universidad',     'Libertador', 'Distrito Capital', 1, 1),
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 4, 'Bulevar Panteón',         'Libertador', 'Distrito Capital', 1, 1),
    ('Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', 4, 'Bulevar Panteón',         'Libertador', 'Distrito Capital', 2, 2),
    ('Ruta del Cacao',                      'Libertador', 'Mérida',           2, 'Avenida 3 Independencia', 'Libertador', 'Mérida',           2, 1),
    ('Paseo Colonial de Coro',              'Miranda',    'Falcón',           1, 'Paseo Talavera',          'Miranda',    'Falcón',           1, 1);

INSERT INTO guia_ruta (nro_rtn, codigo_licencia, nombre_ruta, nombre_municipio, nombre_estado) VALUES
    ('RTN-00101', 'LIC-CCS-001', 'Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital'),
    ('RTN-00101', 'LIC-CCS-001', 'Ruta del Cacao',                      'Brión',      'Miranda'),
    ('RTN-00102', 'LIC-MER-002', 'Ruta del Cacao',                      'Libertador', 'Mérida'),
    ('RTN-00103', 'LIC-FAL-003', 'Paseo Colonial de Coro',              'Miranda',    'Falcón');


-- ============================================================================
-- §8. EXPERIENCIAS PROMOCIONALES Y CREDENCIALES DIGITALES
-- ============================================================================
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES
    ('Mañana Colonial con Café Caraqueño', CURRENT_DATE - 5, 'Visita guiada por el casco histórico con degustación de café.',   35.00, 15, 15.00, CURRENT_DATE + 30, 'CARACAS15', 'J-30100200-1', 'RTN-00101', 'LIC-CCS-001', 'Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital'),
    ('Experiencia Cacao y Artesanía',      CURRENT_DATE - 2, 'Recorrido por hacienda cacaotera con taller de bombonería.',      48.00, 12, 20.00, CURRENT_DATE + 45, 'CACAO20',   'J-30200300-2', 'RTN-00101', 'LIC-CCS-001', 'Ruta del Cacao',                      'Brión',      'Miranda'),
    ('Atardecer Patrimonial en Coro',      CURRENT_DATE - 1, 'Caminata arquitectónica con relato histórico por el casco UNESCO.', 28.00, 20, 10.00, CURRENT_DATE + 25, 'CORO10',    'J-30100200-1', 'RTN-00103', 'LIC-FAL-003', 'Paseo Colonial de Coro',              'Miranda',    'Falcón');

INSERT INTO experiencia_hito (titulo, fecha_activacion, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado) VALUES
    ('Mañana Colonial con Café Caraqueño', CURRENT_DATE - 5, 'Plaza Bolívar de Caracas',        'Catedral',  'Libertador', 'Distrito Capital'),
    ('Mañana Colonial con Café Caraqueño', CURRENT_DATE - 5, 'Casa Natal del Libertador',       'Catedral',  'Libertador', 'Distrito Capital'),
    ('Experiencia Cacao y Artesanía',      CURRENT_DATE - 2, 'Hacienda Cacaotera de Barlovento','Higuerote', 'Brión',      'Miranda'),
    ('Atardecer Patrimonial en Coro',      CURRENT_DATE - 1, 'Casco Histórico de Coro',         'Santa Ana', 'Miranda',    'Falcón');

INSERT INTO experiencia_servicio (titulo, fecha_activacion, rif_comercio) VALUES
    ('Mañana Colonial con Café Caraqueño', CURRENT_DATE - 5, 'J-30100200-1'),
    ('Experiencia Cacao y Artesanía',      CURRENT_DATE - 2, 'J-30200300-2'),
    ('Atardecer Patrimonial en Coro',      CURRENT_DATE - 1, 'J-30100200-1');

DO $$
DECLARE
    v_prest_guia1 INT;
    v_prest_com1  INT;
BEGIN
    SELECT id_prestador INTO v_prest_guia1 FROM guia     WHERE nro_rtn = 'RTN-00101';
    SELECT id_prestador INTO v_prest_com1  FROM comercio WHERE rif     = 'J-30100200-1';

    -- 4 Credenciales cubriendo los 4 estados: emitido, canjeado (dentro de horario), cancelado y vencido
    INSERT INTO credencial_digital (
        codigo_verificacion, fecha_hora_visita, monto_abonado, cantidad_beneficiarios,
        estado_pase, fecha_hora_canje, tipo_documento, numero_documento,
        nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
        rif_comercio, id_prestador
    ) VALUES
        ('RV-CRED-0001', CURRENT_TIMESTAMP + INTERVAL '3 days',  25.00, 2, 'emitido',   NULL, 'cedula', 'V-26123456', 'Casa Natal del Libertador', 'Catedral', 'Libertador', 'Distrito Capital', NULL, v_prest_guia1),
        ('RV-CRED-0002', (CURRENT_DATE - 2) + TIME '11:00:00',   18.00, 1, 'canjeado',  (CURRENT_DATE - 2) + TIME '11:15:00', 'cedula', 'V-27456789', NULL, NULL, NULL, NULL, 'J-30100200-1', v_prest_com1),
        ('RV-CRED-0003', CURRENT_TIMESTAMP + INTERVAL '5 days',  40.00, 3, 'cancelado', NULL, 'cedula', 'V-28901234', 'Panteón Nacional', 'Altagracia', 'Libertador', 'Distrito Capital', NULL, v_prest_guia1),
        ('RV-CRED-0004', CURRENT_TIMESTAMP - INTERVAL '10 days', 15.00, 1, 'vencido',   NULL, 'pasaporte', 'P-90011223', 'Plaza Bolívar de Caracas', 'Catedral', 'Libertador', 'Distrito Capital', NULL, v_prest_guia1);
END
$$;


-- ============================================================================
-- §9. RECORRIDOS, VISITAS A HITOS Y EVALUACIONES (alimentan Reportes 1 y 3)
-- ============================================================================
INSERT INTO recorrido (
    tipo_documento, numero_documento, nombre_ruta, nombre_municipio, nombre_estado,
    fecha_hora_inicio, fecha_hora_fin, completado
) VALUES
    ('cedula',    'V-26123456', 'Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', CURRENT_TIMESTAMP - INTERVAL '6 days', CURRENT_TIMESTAMP - INTERVAL '5 days 21 hours', TRUE),
    ('cedula',    'V-27456789', 'Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', CURRENT_TIMESTAMP - INTERVAL '4 days', CURRENT_TIMESTAMP - INTERVAL '3 days 22 hours', TRUE),
    ('cedula',    'V-26123456', 'Ruta del Cacao',                      'Brión',      'Miranda',          CURRENT_TIMESTAMP - INTERVAL '3 days', CURRENT_TIMESTAMP - INTERVAL '2 days 20 hours', TRUE),
    ('pasaporte', 'P-90011223', 'Paseo Colonial de Coro',              'Miranda',    'Falcón',           CURRENT_TIMESTAMP - INTERVAL '1 day',  NULL, FALSE);

INSERT INTO visita_hito (
    tipo_documento, numero_documento, nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado,
    fecha_hora_visita, completada
) VALUES
    ('cedula',    'V-26123456', 'Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', CURRENT_TIMESTAMP - INTERVAL '6 days', TRUE),
    ('cedula',    'V-26123456', 'Casa Natal del Libertador',       'Catedral',    'Libertador', 'Distrito Capital', CURRENT_TIMESTAMP - INTERVAL '5 days 23 hours', TRUE),
    ('cedula',    'V-26123456', 'Panteón Nacional',                'Altagracia',  'Libertador', 'Distrito Capital', CURRENT_TIMESTAMP - INTERVAL '5 days 22 hours', TRUE),
    ('cedula',    'V-27456789', 'Plaza Bolívar de Caracas',        'Catedral',    'Libertador', 'Distrito Capital', CURRENT_TIMESTAMP - INTERVAL '4 days', TRUE),
    ('cedula',    'V-27456789', 'Teatro Teresa Carreño',           'San Agustín', 'Libertador', 'Distrito Capital', CURRENT_TIMESTAMP - INTERVAL '3 days 20 hours', TRUE),
    ('cedula',    'V-28901234', 'Catedral Basílica de Mérida',     'El Sagrario', 'Libertador', 'Mérida',           CURRENT_TIMESTAMP - INTERVAL '2 days', TRUE),
    ('pasaporte', 'P-90011223', 'Casco Histórico de Coro',         'Santa Ana',   'Miranda',    'Falcón',           CURRENT_TIMESTAMP - INTERVAL '1 day',  TRUE),
    ('pasaporte', 'P-88776655', 'Castillo San Carlos de Borromeo', 'Aguirre',     'Maneiro',    'Nueva Esparta',    CURRENT_TIMESTAMP - INTERVAL '2 days', TRUE);

INSERT INTO evaluacion (
    codigo_resena, calificacion, indice_seguridad, fecha_emision, opinion, verificada,
    tipo_documento, numero_documento,
    nombre_ruta, nombre_municipio_ruta, nombre_estado_ruta,
    nombre_hito, nombre_parroquia_hito, nombre_municipio_hito, nombre_estado_hito
) VALUES
    ('RES-0001', 5, 4, CURRENT_DATE - 5, 'Excelente recorrido histórico, muy bien señalizado y accesible.',  TRUE, 'cedula',    'V-26123456', 'Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', NULL, NULL, NULL, NULL),
    ('RES-0002', 4, 4, CURRENT_DATE - 3, 'Muy interesante el relato histórico en el centro de Caracas.',     TRUE, 'cedula',    'V-27456789', 'Circuito Casco Histórico de Caracas', 'Libertador', 'Distrito Capital', NULL, NULL, NULL, NULL),
    ('RES-0003', 5, 5, CURRENT_DATE - 2, 'La Ruta del Cacao en Barlovento superó todas las expectativas.',   TRUE, 'cedula',    'V-26123456', 'Ruta del Cacao',                      'Brión',      'Miranda',          NULL, NULL, NULL, NULL),
    ('RES-0004', 5, 5, CURRENT_DATE - 5, 'La Casa Natal del Libertador está en impecable conservación.',     TRUE, 'cedula',    'V-26123456', NULL, NULL, NULL, 'Casa Natal del Libertador',   'Catedral',    'Libertador', 'Distrito Capital'),
    ('RES-0005', 4, 4, CURRENT_DATE - 2, 'La Catedral de Mérida impresiona por su arquitectura y limpieza.', TRUE, 'cedula',    'V-28901234', NULL, NULL, NULL, 'Catedral Basílica de Mérida', 'El Sagrario', 'Libertador', 'Mérida'),
    ('RES-0006', 5, 4, CURRENT_DATE - 1, 'Casco colonial único en el Caribe, muy recomendable al atardecer.',TRUE, 'pasaporte', 'P-90011223', NULL, NULL, NULL, 'Casco Histórico de Coro',     'Santa Ana',   'Miranda',    'Falcón');


-- ============================================================================
-- §10. BILLETERA Y GAMIFICACIÓN
-- ============================================================================
INSERT INTO billetera (tipo_documento, numero_documento, saldo) VALUES
    ('cedula',    'V-26123456', 120.00),
    ('cedula',    'V-27456789',  75.50),
    ('cedula',    'V-28901234',  40.00),
    ('pasaporte', 'P-90011223',  95.00);

INSERT INTO movimiento (tipo_documento, numero_documento, monto, tipo_movimiento, fecha_hora) VALUES
    ('cedula',    'V-26123456', 150.00, 'recarga', CURRENT_TIMESTAMP - INTERVAL '8 days'),
    ('cedula',    'V-26123456',  30.00, 'pago',    CURRENT_TIMESTAMP - INTERVAL '6 days'),
    ('cedula',    'V-27456789', 100.00, 'recarga', CURRENT_TIMESTAMP - INTERVAL '5 days'),
    ('cedula',    'V-27456789',  24.50, 'pago',    CURRENT_TIMESTAMP - INTERVAL '4 days'),
    ('cedula',    'V-28901234',  40.00, 'premio',  CURRENT_TIMESTAMP - INTERVAL '2 days'),
    ('pasaporte', 'P-90011223',  95.00, 'recarga', CURRENT_TIMESTAMP - INTERVAL '2 days');

INSERT INTO nivel (nombre_nivel, puntos_requeridos, descripcion) VALUES
    ('Explorador Inicial', 0,   'Nivel de bienvenida para nuevos visitantes registrados.'),
    ('Caminante Urbano',   100, 'Visitantes que completan sus primeros hitos y rutas.'),
    ('Baquiano Cultural',  250, 'Conocedores activos del patrimonio histórico venezolano.'),
    ('Embajador Nacional', 500, 'Máximo reconocimiento por recorridos en múltiples estados.');

INSERT INTO insignia (nombre_insignia, descripcion) VALUES
    ('Primer Hito',          'Registró su primera visita verificada a un hito patrimonial.'),
    ('Vigía Ciudadano',      'Reportó una incidencia verificada para cuidar la infraestructura.'),
    ('Pionero RA',           'Exploró puntos de anclaje de realidad aumentada.'),
    ('Viajero Multiestado',  'Visitó hitos en más de un estado de Venezuela.');

INSERT INTO visitante_nivel (tipo_documento, numero_documento, nombre_nivel, fecha_obtencion) VALUES
    ('cedula',    'V-26123456', 'Explorador Inicial', CURRENT_TIMESTAMP - INTERVAL '20 days'),
    ('cedula',    'V-26123456', 'Baquiano Cultural',  CURRENT_TIMESTAMP - INTERVAL '3 days'),
    ('cedula',    'V-27456789', 'Caminante Urbano',   CURRENT_TIMESTAMP - INTERVAL '4 days'),
    ('pasaporte', 'P-90011223', 'Explorador Inicial', CURRENT_TIMESTAMP - INTERVAL '2 days');

INSERT INTO visitante_insignia (tipo_documento, numero_documento, nombre_insignia, fecha_obtencion) VALUES
    ('cedula',    'V-26123456', 'Primer Hito',         CURRENT_TIMESTAMP - INTERVAL '6 days'),
    ('cedula',    'V-26123456', 'Vigía Ciudadano',     CURRENT_TIMESTAMP - INTERVAL '5 days'),
    ('cedula',    'V-27456789', 'Pionero RA',          CURRENT_TIMESTAMP - INTERVAL '4 days'),
    ('pasaporte', 'P-90011223', 'Viajero Multiestado', CURRENT_TIMESTAMP - INTERVAL '1 day');

-- ============================================================================
-- FIN DE seed_data.sql — 49 de 49 tablas pobladas
-- ============================================================================

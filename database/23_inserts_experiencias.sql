-- =====================================================================
-- RutasVenezuela — 23_inserts_experiencias.sql
-- Datos de prueba para experiencia_promocional (Módulo 006)
-- Ejecutar DESPUÉS de ddl.sql, constraints.sql y 21_schema_experiencias.sql
-- =====================================================================

-- Insertar experiencias promocionales de prueba
-- Nota: Se asume que existen los registros mínimos en comercio, guia y ruta
-- requeridos por las FKs (insertados en tests o en 22_inserts_minimos.sql)

-- Experiencia 1: Comercio - Descuento 20%
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES (
    'Tour Histórico Centro de Caracas',
    '2026-01-15',
    'Recorrido guiado por el centro histórico de Caracas visitando la Plaza Bolívar, Catedral, Palacio Municipal y Casa Natal del Libertador. Incluye guía certificado y material informativo.',
    45.00,
    25,
    20.00,
    '2026-12-31',
    'HISTORICO20',
    'J-30000001-1',
    NULL, NULL,
    'Ruta Histórica Caracas',
    'Libertador',
    'Distrito Capital'
);

-- Experiencia 2: Guía - Descuento 15%
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES (
    'Aventura en el Ávila: Senderismo Guiado',
    '2026-02-01',
    'Senderismo guiado por el Parque Nacional Waraira Repano (El Ávila) con guía especializado en flora y fauna. Incluye hidratación, snacks energéticos y seguro de aventura.',
    85.00,
    15,
    15.00,
    '2026-11-30',
    'AVILA15',
    NULL,
    'RTN-001', 'LIC-001',
    'Ruta Natural El Ávila',
    'Libertador',
    'Distrito Capital'
);

-- Experiencia 3: Comercio - Sin código promocional
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES (
    'Degustación de Cacao Venezolano',
    '2026-03-01',
    'Experiencia gastronómica en hacienda cacaotera: visita a plantación, proceso de fermentación y secado, cata de chocolates de origen. Incluye degustación de 5 variedades.',
    65.00,
    20,
    10.00,
    '2026-10-15',
    NULL,  -- Sin código promocional
    'J-30000002-2',
    NULL, NULL,
    'Ruta del Cacao Aragua',
    'Mario Briceño Iragorry',
    'Aragua'
);

-- Experiencia 4: Guía - Código promocional único
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES (
    'Observación de Aves en Henri Pittier',
    '2026-04-10',
    'Tour de avistamiento de aves en el Parque Nacional Henri Pittier con guía ornitólogo certificado. Especies objetivo: tucán, guácharo, colibríes y tangaras. Equipo óptico incluido.',
    120.00,
    10,
    25.00,
    '2026-09-30',
    'AVES25',
    NULL,
    'RTN-002', 'LIC-002',
    'Ruta Ornitológica Henri Pittier',
    'Mario Briceño Iragorry',
    'Aragua'
);

-- Experiencia 5: Comercio - Precio 0 (gratis con descuento 100%)
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES (
    'Visita Guiada Museo de Arte Contemporáneo',
    '2026-05-01',
    'Recorrido gratuito por las salas del MACCSI con curador. Exposición temporal de arte cinético venezolano. Cupo limitado.',
    0.00,
    30,
    100.00,
    '2026-08-31',
    'MACCGRAIS',
    'J-30000003-3',
    NULL, NULL,
    'Ruta Cultural Caracas',
    'Chacao',
    'Miranda'
);

-- Experiencia 6: Guía - Cupo máximo 1 (exclusivo)
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES (
    'Fotografía Nocturna en Los Roques (Privado)',
    '2026-06-15',
    'Sesión privada de fotografía astronómica en Los Roques con guía fotógrafo profesional. Incluye transporte en lancha, equipo de iluminación y asesoría post-procesamiento.',
    500.00,
    1,
    0.00,
    '2026-07-31',
    'ROQUESVIP',
    NULL,
    'RTN-003', 'LIC-003',
    'Ruta Archipiélago Los Roques',
    'Los Roques',
    'Dependencias Federales'
);

-- Experiencia 7: Comercio - Vencimiento próximo
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES (
    'Festival Gastronómico Andino - Promo Temprana',
    '2026-07-01',
    'Acceso anticipado al Festival Gastronómico Andino: degustación de 10 platos típicos, show musical y taller de cocina. Promoción válida hasta 30 días antes del evento.',
    150.00,
    50,
    30.00,
    '2026-07-30',  -- Vencimiento en 30 días
    'ANDINO30',
    'J-30000004-4',
    NULL, NULL,
    'Ruta Andina Mérida',
    'Libertador',
    'Mérida'
);

-- Experiencia 8: Guía - Sin descuento (0%)
INSERT INTO experiencia_promocional (
    titulo, fecha_activacion, descripcion, precio_total, cupo_maximo,
    porcentaje_descuento, fecha_vencimiento, codigo_promocional,
    rif_comercio, nro_rtn_guia, codigo_licencia_guia,
    nombre_ruta, nombre_municipio, nombre_estado
) VALUES (
    'Rafting en el Río Chama - Aventura Extrema',
    '2026-08-01',
    'Descenso en rafting por el Río Chama clase III-IV con guías certificados IRF. Incluye equipo de seguridad completo, transporte y almuerzo campestre.',
    200.00,
    12,
    0.00,
    '2026-12-31',
    NULL,
    NULL,
    'RTN-004', 'LIC-004',
    'Ruta Aventura Río Chama',
    'Sucre',
    'Mérida'
);

-- =====================================================================
-- VERIFICACIÓN
-- =====================================================================
SELECT 
    titulo,
    fecha_activacion,
    fecha_vencimiento,
    precio_total,
    cupo_maximo,
    porcentaje_descuento,
    codigo_promocional,
    CASE 
        WHEN rif_comercio IS NOT NULL THEN 'Comercio: ' || rif_comercio
        WHEN nro_rtn_guia IS NOT NULL THEN 'Guía: ' || nro_rtn_guia
    END AS proveedor,
    nombre_ruta,
    nombre_municipio,
    nombre_estado
FROM experiencia_promocional
ORDER BY fecha_activacion;
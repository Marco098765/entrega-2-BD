-- =====================================================================
-- RutasVenezuela — constraints.sql
-- Todas las restricciones CHECK (dominios, rangos, XOR, coherencia).
-- Ejecutar DESPUÉS de ddl.sql.
-- Reglas que requieren subconsultas → triggers.sql
-- =====================================================================

-- =====================================================================
-- §0. DROP re-ejecutable (idempotente)
-- =====================================================================
ALTER TABLE hito               DROP CONSTRAINT IF EXISTS ck_hito_estado_operativo;
ALTER TABLE hito               DROP CONSTRAINT IF EXISTS ck_hito_estado_conservacion;
ALTER TABLE hito               DROP CONSTRAINT IF EXISTS ck_hito_coords;

ALTER TABLE horario_visita     DROP CONSTRAINT IF EXISTS ck_horario_visita_dia_semana;
ALTER TABLE horario_visita     DROP CONSTRAINT IF EXISTS ck_horario_visita_horas;

ALTER TABLE evento             DROP CONSTRAINT IF EXISTS ck_evento_fechas;

ALTER TABLE anclaje_ra         DROP CONSTRAINT IF EXISTS ck_anclaje_ra_coords;
ALTER TABLE anclaje_ra         DROP CONSTRAINT IF EXISTS ck_anclaje_ra_orientacion;
ALTER TABLE anclaje_ra         DROP CONSTRAINT IF EXISTS ck_anclaje_ra_radio_escala;

ALTER TABLE ruta               DROP CONSTRAINT IF EXISTS ck_ruta_nivel_dificultad;

ALTER TABLE via                DROP CONSTRAINT IF EXISTS ck_via_tipo_via;
ALTER TABLE via                DROP CONSTRAINT IF EXISTS ck_via_estado_operativo;

ALTER TABLE tramo_via          DROP CONSTRAINT IF EXISTS ck_tramo_via_condicion_terreno;
ALTER TABLE tramo_via          DROP CONSTRAINT IF EXISTS ck_tramo_via_primer_tramo;
ALTER TABLE tramo_via          DROP CONSTRAINT IF EXISTS ck_tramo_via_nro;
ALTER TABLE tramo_via          DROP CONSTRAINT IF EXISTS ck_tramo_via_longitud;
ALTER TABLE tramo_via          DROP CONSTRAINT IF EXISTS ck_tramo_via_coords;

ALTER TABLE tramo_via_modo     DROP CONSTRAINT IF EXISTS ck_tramo_via_modo_modo_permitido;

ALTER TABLE parada_transporte  DROP CONSTRAINT IF EXISTS ck_parada_transporte_modalidad;
ALTER TABLE parada_transporte  DROP CONSTRAINT IF EXISTS ck_parada_transporte_nivel_accesibilidad;
ALTER TABLE parada_transporte  DROP CONSTRAINT IF EXISTS ck_parada_transporte_estado_disponibilidad;
ALTER TABLE parada_transporte  DROP CONSTRAINT IF EXISTS ck_parada_transporte_horas;
ALTER TABLE parada_transporte  DROP CONSTRAINT IF EXISTS ck_parada_transporte_tarifa;
ALTER TABLE parada_transporte  DROP CONSTRAINT IF EXISTS ck_parada_transporte_frecuencia;
ALTER TABLE parada_transporte  DROP CONSTRAINT IF EXISTS ck_parada_transporte_aforo;
ALTER TABLE parada_transporte  DROP CONSTRAINT IF EXISTS ck_parada_transporte_coords;

ALTER TABLE cuenta             DROP CONSTRAINT IF EXISTS ck_cuenta_tipo_miembro;
ALTER TABLE prestador          DROP CONSTRAINT IF EXISTS ck_prestador_tipo_miembro;

ALTER TABLE visitante          DROP CONSTRAINT IF EXISTS ck_visitante_tipo_documento;
ALTER TABLE visitante          DROP CONSTRAINT IF EXISTS ck_visitante_grupo_sanguineo;
ALTER TABLE visitante          DROP CONSTRAINT IF EXISTS ck_visitante_puntos;
ALTER TABLE visitante          DROP CONSTRAINT IF EXISTS ck_visitante_password_hash;
ALTER TABLE visitante          DROP CONSTRAINT IF EXISTS ck_visitante_activo;

ALTER TABLE guia               DROP CONSTRAINT IF EXISTS ck_guia_valores;
ALTER TABLE guia               DROP CONSTRAINT IF EXISTS ck_guia_password_hash;
ALTER TABLE guia               DROP CONSTRAINT IF EXISTS ck_guia_activo;

ALTER TABLE comercio           DROP CONSTRAINT IF EXISTS ck_comercio_categoria_comercial;
ALTER TABLE comercio           DROP CONSTRAINT IF EXISTS ck_comercio_aforo;
ALTER TABLE comercio           DROP CONSTRAINT IF EXISTS ck_comercio_coords;
ALTER TABLE comercio           DROP CONSTRAINT IF EXISTS ck_comercio_password_hash;
ALTER TABLE comercio           DROP CONSTRAINT IF EXISTS ck_comercio_activo;

ALTER TABLE comercio_horario   DROP CONSTRAINT IF EXISTS ck_comercio_horario_dia_semana;
ALTER TABLE comercio_horario   DROP CONSTRAINT IF EXISTS ck_comercio_horario_horas;

ALTER TABLE institucion        DROP CONSTRAINT IF EXISTS ck_institucion_nivel_territorial;
ALTER TABLE institucion        DROP CONSTRAINT IF EXISTS ck_institucion_password_hash;
ALTER TABLE institucion        DROP CONSTRAINT IF EXISTS ck_institucion_activo;

ALTER TABLE experiencia_promocional DROP CONSTRAINT IF EXISTS ck_experiencia_promocional_fechas;
ALTER TABLE experiencia_promocional DROP CONSTRAINT IF EXISTS ck_experiencia_promocional_cupo;
ALTER TABLE experiencia_promocional DROP CONSTRAINT IF EXISTS ck_experiencia_promocional_descuento;
ALTER TABLE experiencia_promocional DROP CONSTRAINT IF EXISTS ck_experiencia_promocional_precio;

ALTER TABLE credencial_digital DROP CONSTRAINT IF EXISTS ck_credencial_digital_estado_pase;
ALTER TABLE credencial_digital DROP CONSTRAINT IF EXISTS ck_credencial_digital_hito_o_comercio;
ALTER TABLE credencial_digital DROP CONSTRAINT IF EXISTS ck_credencial_digital_canje;
ALTER TABLE credencial_digital DROP CONSTRAINT IF EXISTS ck_credencial_digital_beneficiarios;
ALTER TABLE credencial_digital DROP CONSTRAINT IF EXISTS ck_credencial_digital_monto;

ALTER TABLE incidencia         DROP CONSTRAINT IF EXISTS ck_incidencia_tipo_incidencia;
ALTER TABLE incidencia         DROP CONSTRAINT IF EXISTS ck_incidencia_estado_reporte;
ALTER TABLE incidencia         DROP CONSTRAINT IF EXISTS ck_incidencia_nivel_severidad;
ALTER TABLE incidencia         DROP CONSTRAINT IF EXISTS ck_incidencia_hito_o_tramo;
ALTER TABLE incidencia         DROP CONSTRAINT IF EXISTS ck_incidencia_estado_fechas;
ALTER TABLE incidencia         DROP CONSTRAINT IF EXISTS ck_incidencia_orden_fechas;

ALTER TABLE recorrido          DROP CONSTRAINT IF EXISTS ck_recorrido_fechas;
ALTER TABLE recorrido          DROP CONSTRAINT IF EXISTS ck_recorrido_completado;

ALTER TABLE evaluacion         DROP CONSTRAINT IF EXISTS ck_evaluacion_rangos;
ALTER TABLE evaluacion         DROP CONSTRAINT IF EXISTS ck_evaluacion_ruta_o_hito;

ALTER TABLE billetera          DROP CONSTRAINT IF EXISTS ck_billetera_saldo;
ALTER TABLE movimiento         DROP CONSTRAINT IF EXISTS ck_movimiento_tipo_movimiento;
ALTER TABLE movimiento         DROP CONSTRAINT IF EXISTS ck_movimiento_monto;

ALTER TABLE nivel              DROP CONSTRAINT IF EXISTS ck_nivel_puntos;

ALTER TABLE paso_ruta          DROP CONSTRAINT IF EXISTS ck_paso_ruta_modo_traslado;
ALTER TABLE paso_ruta          DROP CONSTRAINT IF EXISTS ck_paso_ruta_hito_o_parada;
ALTER TABLE paso_ruta          DROP CONSTRAINT IF EXISTS ck_paso_ruta_orden;
ALTER TABLE paso_ruta          DROP CONSTRAINT IF EXISTS ck_paso_ruta_tiempo;


-- =====================================================================
-- §1. DOMINIO TERRITORIAL Y HITOS
-- =====================================================================
ALTER TABLE hito ADD CONSTRAINT ck_hito_estado_operativo CHECK (
    estado_operativo IN ('disponible','en_restauracion',
                         'clausurado_temporalmente','cerrado_permanentemente')
);

ALTER TABLE hito ADD CONSTRAINT ck_hito_estado_conservacion CHECK (
    estado_conservacion IN ('excelente','bueno','regular','deficiente','critico')
);

ALTER TABLE hito ADD CONSTRAINT ck_hito_coords CHECK (
    latitud  BETWEEN -90  AND 90
    AND longitud BETWEEN -180 AND 180
);

ALTER TABLE horario_visita ADD CONSTRAINT ck_horario_visita_dia_semana CHECK (
    dia_semana IN ('lunes','martes','miercoles','jueves','viernes','sabado','domingo')
);

ALTER TABLE horario_visita ADD CONSTRAINT ck_horario_visita_horas CHECK (
    hora_cierre > hora_apertura
);

ALTER TABLE evento ADD CONSTRAINT ck_evento_fechas CHECK (
    fecha_fin IS NULL OR fecha_fin >= fecha_inicio
);

ALTER TABLE anclaje_ra ADD CONSTRAINT ck_anclaje_ra_coords CHECK (
    latitud  BETWEEN -90  AND 90
    AND longitud BETWEEN -180 AND 180
);

ALTER TABLE anclaje_ra ADD CONSTRAINT ck_anclaje_ra_orientacion CHECK (
    azimut >= 0 AND azimut < 360
    AND inclinacion BETWEEN -90 AND 90
    AND rotacion >= 0 AND rotacion < 360
);

ALTER TABLE anclaje_ra ADD CONSTRAINT ck_anclaje_ra_radio_escala CHECK (
    radio_activacion_m > 0 AND escala > 0
);


-- =====================================================================
-- §2. DOMINIO DE RUTAS Y VÍAS
-- =====================================================================
ALTER TABLE ruta ADD CONSTRAINT ck_ruta_nivel_dificultad CHECK (
    nivel_dificultad IN ('facil','moderado','dificil','extremo')
);

ALTER TABLE via ADD CONSTRAINT ck_via_tipo_via CHECK (
    tipo_via IN ('calle','avenida','bulevar','camineria','sendero','puente')
);

ALTER TABLE via ADD CONSTRAINT ck_via_estado_operativo CHECK (
    estado_operativo IN ('operativa','cierre_parcial','cierre_total')
);

ALTER TABLE tramo_via ADD CONSTRAINT ck_tramo_via_condicion_terreno CHECK (
    condicion_terreno IN ('asfalto','concreto','adoquin','tierra','grava','rocoso')
);

-- R-J: primer tramo en el municipio de inicio de la vía
ALTER TABLE tramo_via ADD CONSTRAINT ck_tramo_via_primer_tramo CHECK (
    nro_tramo <> 1
    OR (nombre_municipio_parroquia = nombre_municipio_via
        AND nombre_estado_parroquia = nombre_estado_via)
);

ALTER TABLE tramo_via ADD CONSTRAINT ck_tramo_via_nro CHECK (nro_tramo >= 1);

ALTER TABLE tramo_via ADD CONSTRAINT ck_tramo_via_longitud CHECK (longitud_m > 0);

ALTER TABLE tramo_via ADD CONSTRAINT ck_tramo_via_coords CHECK (
    origen_latitud   BETWEEN -90  AND 90
    AND destino_latitud  BETWEEN -90  AND 90
    AND origen_longitud  BETWEEN -180 AND 180
    AND destino_longitud BETWEEN -180 AND 180
);

ALTER TABLE tramo_via_modo ADD CONSTRAINT ck_tramo_via_modo_modo_permitido CHECK (
    modo_permitido IN ('a_pie','bicicleta','transporte_publico','vehiculo_adaptado')
);

ALTER TABLE parada_transporte ADD CONSTRAINT ck_parada_transporte_modalidad CHECK (
    modalidad IN ('metro','autobus_urbano','embarcadero','teleferico')
);

ALTER TABLE parada_transporte ADD CONSTRAINT ck_parada_transporte_nivel_accesibilidad CHECK (
    nivel_accesibilidad IN ('total','parcial','ninguna')
);

ALTER TABLE parada_transporte ADD CONSTRAINT ck_parada_transporte_estado_disponibilidad CHECK (
    estado_disponibilidad IN ('activa','en_mantenimiento','fuera_de_servicio')
);

ALTER TABLE parada_transporte ADD CONSTRAINT ck_parada_transporte_horas CHECK (
    hora_cierre > hora_apertura
);

ALTER TABLE parada_transporte ADD CONSTRAINT ck_parada_transporte_tarifa CHECK (
    tarifa_basica >= 0
);

ALTER TABLE parada_transporte ADD CONSTRAINT ck_parada_transporte_frecuencia CHECK (
    frecuencia_paso_min >= 1
);

ALTER TABLE parada_transporte ADD CONSTRAINT ck_parada_transporte_aforo CHECK (
    aforo_maximo >= 1
);

ALTER TABLE parada_transporte ADD CONSTRAINT ck_parada_transporte_coords CHECK (
    latitud BETWEEN -90 AND 90 AND longitud BETWEEN -180 AND 180
);


-- =====================================================================
-- §3. DOMINIO DE ACTORES Y COMERCIAL
-- =====================================================================
ALTER TABLE cuenta ADD CONSTRAINT ck_cuenta_tipo_miembro CHECK (
    tipo_miembro IN ('VISITANTE','GUIA','COMERCIO','INSTITUCION')
);

ALTER TABLE prestador ADD CONSTRAINT ck_prestador_tipo_miembro CHECK (
    tipo_miembro IN ('GUIA','COMERCIO')
);

ALTER TABLE visitante ADD CONSTRAINT ck_visitante_tipo_documento CHECK (
    tipo_documento IN ('cedula','pasaporte')
);

ALTER TABLE visitante ADD CONSTRAINT ck_visitante_grupo_sanguineo CHECK (
    grupo_sanguineo IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')
);

ALTER TABLE visitante ADD CONSTRAINT ck_visitante_puntos CHECK (
    puntos_experiencia >= 0
);

ALTER TABLE visitante ADD CONSTRAINT ck_visitante_password_hash CHECK (
    password_hash IS NOT NULL AND length(password_hash) > 0
);

ALTER TABLE visitante ADD CONSTRAINT ck_visitante_activo CHECK (
    activo IN (TRUE, FALSE)
);

ALTER TABLE guia ADD CONSTRAINT ck_guia_valores CHECK (
    anios_trayectoria >= 0 AND tarifa_horaria >= 0
);

ALTER TABLE guia ADD CONSTRAINT ck_guia_password_hash CHECK (
    password_hash IS NOT NULL AND length(password_hash) > 0
);

ALTER TABLE guia ADD CONSTRAINT ck_guia_activo CHECK (
    activo IN (TRUE, FALSE)
);

ALTER TABLE comercio ADD CONSTRAINT ck_comercio_categoria_comercial CHECK (
    categoria_comercial IN ('gastronomico','sanitario','alquiler_equipos','artesania','otro')
);

ALTER TABLE comercio ADD CONSTRAINT ck_comercio_aforo CHECK (aforo >= 1);

ALTER TABLE comercio ADD CONSTRAINT ck_comercio_coords CHECK (
    latitud BETWEEN -90 AND 90 AND longitud BETWEEN -180 AND 180
);

ALTER TABLE comercio ADD CONSTRAINT ck_comercio_password_hash CHECK (
    password_hash IS NOT NULL AND length(password_hash) > 0
);

ALTER TABLE comercio ADD CONSTRAINT ck_comercio_activo CHECK (
    activo IN (TRUE, FALSE)
);

ALTER TABLE comercio_horario ADD CONSTRAINT ck_comercio_horario_dia_semana CHECK (
    dia_semana IN ('lunes','martes','miercoles','jueves','viernes','sabado','domingo')
);

ALTER TABLE comercio_horario ADD CONSTRAINT ck_comercio_horario_horas CHECK (
    hora_cierre > hora_apertura
);

ALTER TABLE institucion ADD CONSTRAINT ck_institucion_nivel_territorial CHECK (
    nivel_territorial IN ('nacional','estadal','municipal')
);

ALTER TABLE institucion ADD CONSTRAINT ck_institucion_password_hash CHECK (
    password_hash IS NOT NULL AND length(password_hash) > 0
);

ALTER TABLE institucion ADD CONSTRAINT ck_institucion_activo CHECK (
    activo IN (TRUE, FALSE)
);

-- Regla 1: fecha_vencimiento > fecha_activacion
ALTER TABLE experiencia_promocional ADD CONSTRAINT ck_experiencia_promocional_fechas CHECK (
    fecha_vencimiento > fecha_activacion
);

-- Regla 2: cupo_maximo >= 1
ALTER TABLE experiencia_promocional ADD CONSTRAINT ck_experiencia_promocional_cupo CHECK (
    cupo_maximo >= 1
);

ALTER TABLE experiencia_promocional ADD CONSTRAINT ck_experiencia_promocional_descuento CHECK (
    porcentaje_descuento BETWEEN 0 AND 100
);

ALTER TABLE experiencia_promocional ADD CONSTRAINT ck_experiencia_promocional_precio CHECK (
    precio_total >= 0
);

-- Regla XOR: o es comercio o guía, no ambos
ALTER TABLE experiencia_promocional ADD CONSTRAINT ck_experiencia_promocional_xor_comercio_guia CHECK (
    (rif_comercio IS NOT NULL AND nro_rtn_guia IS NULL)
    OR
    (rif_comercio IS NULL AND nro_rtn_guia IS NOT NULL)
);

-- Regla 12: dominio de estado_pase
ALTER TABLE credencial_digital ADD CONSTRAINT ck_credencial_digital_estado_pase CHECK (
    estado IN ('emitido','canjeado','cancelado','vencido')
);

-- R-D: XOR hito / comercio / guía (no puede haber los tres a la vez)
ALTER TABLE credencial_digital ADD CONSTRAINT ck_credencial_digital_xor_tipo CHECK (
    (hito_id IS NOT NULL AND rif_comercio IS NULL AND nro_rtn_guia IS NULL)
    OR
    (hito_id IS NULL AND rif_comercio IS NOT NULL AND nro_rtn_guia IS NULL)
    OR
    (hito_id IS NULL AND rif_comercio IS NULL AND nro_rtn_guia IS NOT NULL)
);

-- Regla 7: canjeado ⇔ fecha_hora_canje NOT NULL
ALTER TABLE credencial_digital ADD CONSTRAINT ck_credencial_digital_canje CHECK (
    (estado = 'canjeado') = (fecha_hora_canje IS NOT NULL)
);

ALTER TABLE credencial_digital ADD CONSTRAINT ck_credencial_digital_beneficiarios CHECK (
    beneficiarios >= 1
);

ALTER TABLE credencial_digital ADD CONSTRAINT ck_credencial_digital_monto CHECK (
    monto >= 0
);



-- =====================================================================
-- §4. DOMINIO DE INCIDENCIAS, RECORRIDOS Y EVALUACIONES
-- =====================================================================
ALTER TABLE incidencia ADD CONSTRAINT ck_incidencia_tipo_incidencia CHECK (
    tipo_incidencia IN ('restauracion','falla_suministro','manifestacion','derrumbe','otro')
);

-- Regla 12: dominio de estado_reporte
ALTER TABLE incidencia ADD CONSTRAINT ck_incidencia_estado_reporte CHECK (
    estado_reporte IN ('preliminar','activo','resuelto','rechazado')
);

-- Regla 12: dominio de nivel_severidad
ALTER TABLE incidencia ADD CONSTRAINT ck_incidencia_nivel_severidad CHECK (
    nivel_severidad IN ('bajo','medio','critico')
);

-- R-B: XOR hito / tramo
ALTER TABLE incidencia ADD CONSTRAINT ck_incidencia_hito_o_tramo CHECK (
    (nombre_hito IS NOT NULL
     AND nombre_parroquia_hito IS NOT NULL
     AND nombre_municipio_hito IS NOT NULL
     AND nombre_estado_hito IS NOT NULL
     AND nombre_via IS NULL
     AND nombre_municipio_via IS NULL
     AND nombre_estado_via IS NULL
     AND nro_tramo IS NULL)
    OR
    (nombre_hito IS NULL
     AND nombre_parroquia_hito IS NULL
     AND nombre_municipio_hito IS NULL
     AND nombre_estado_hito IS NULL
     AND nombre_via IS NOT NULL
     AND nombre_municipio_via IS NOT NULL
     AND nombre_estado_via IS NOT NULL
     AND nro_tramo IS NOT NULL)
);

-- Coherencia entre estado y campos de confirmación/cierre
ALTER TABLE incidencia ADD CONSTRAINT ck_incidencia_estado_fechas CHECK (
    (estado_reporte = 'preliminar'
     AND rif_institucion_confirma IS NULL
     AND fecha_hora_confirmacion IS NULL
     AND rif_institucion_cierra IS NULL
     AND fecha_hora_cierre IS NULL)
    OR
    (estado_reporte = 'activo'
     AND rif_institucion_confirma IS NOT NULL
     AND fecha_hora_confirmacion IS NOT NULL
     AND rif_institucion_cierra IS NULL
     AND fecha_hora_cierre IS NULL)
    OR
    (estado_reporte = 'resuelto'
     AND rif_institucion_confirma IS NOT NULL
     AND fecha_hora_confirmacion IS NOT NULL
     AND rif_institucion_cierra IS NOT NULL
     AND fecha_hora_cierre IS NOT NULL)
    OR
    (estado_reporte = 'rechazado'
     AND rif_institucion_confirma IS NULL
     AND fecha_hora_confirmacion IS NULL
     AND rif_institucion_cierra IS NOT NULL
     AND fecha_hora_cierre IS NOT NULL)
);

-- Orden cronológico de fechas
ALTER TABLE incidencia ADD CONSTRAINT ck_incidencia_orden_fechas CHECK (
    (fecha_hora_confirmacion IS NULL
        OR fecha_hora_confirmacion >= fecha_hora_deteccion)
    AND
    (fecha_hora_cierre IS NULL
        OR fecha_hora_cierre >= COALESCE(fecha_hora_confirmacion, fecha_hora_deteccion))
);

ALTER TABLE recorrido ADD CONSTRAINT ck_recorrido_fechas CHECK (
    fecha_hora_fin IS NULL OR fecha_hora_fin >= fecha_hora_inicio
);

ALTER TABLE recorrido ADD CONSTRAINT ck_recorrido_completado CHECK (
    NOT completado OR fecha_hora_fin IS NOT NULL
);

-- Regla 10: rangos de calificación y seguridad
ALTER TABLE evaluacion ADD CONSTRAINT ck_evaluacion_rangos CHECK (
    calificacion BETWEEN 1 AND 5 AND indice_seguridad BETWEEN 1 AND 5
);

-- R-A: XOR ruta / hito
ALTER TABLE evaluacion ADD CONSTRAINT ck_evaluacion_ruta_o_hito CHECK (
    (nombre_ruta IS NOT NULL
     AND nombre_municipio_ruta IS NOT NULL
     AND nombre_estado_ruta IS NOT NULL
     AND nombre_hito IS NULL
     AND nombre_parroquia_hito IS NULL
     AND nombre_municipio_hito IS NULL
     AND nombre_estado_hito IS NULL)
    OR
    (nombre_ruta IS NULL
     AND nombre_municipio_ruta IS NULL
     AND nombre_estado_ruta IS NULL
     AND nombre_hito IS NOT NULL
     AND nombre_parroquia_hito IS NOT NULL
     AND nombre_municipio_hito IS NOT NULL
     AND nombre_estado_hito IS NOT NULL)
);


-- =====================================================================
-- §5. DOMINIO DE GAMIFICACIÓN Y BILLETERA
-- =====================================================================
ALTER TABLE billetera ADD CONSTRAINT ck_billetera_saldo CHECK (saldo >= 0);

ALTER TABLE movimiento ADD CONSTRAINT ck_movimiento_tipo_movimiento CHECK (
    tipo_movimiento IN ('recarga','pago','reembolso','premio')
);

ALTER TABLE movimiento ADD CONSTRAINT ck_movimiento_monto CHECK (monto > 0);

ALTER TABLE nivel ADD CONSTRAINT ck_nivel_puntos CHECK (puntos_requeridos >= 0);


-- =====================================================================
-- §6. TABLAS COMPLEMENTARIAS
-- =====================================================================
ALTER TABLE paso_ruta ADD CONSTRAINT ck_paso_ruta_modo_traslado CHECK (
    modo_traslado IN ('a_pie','bicicleta','transporte_publico','vehiculo_adaptado')
);

-- R-C: XOR hito / parada
ALTER TABLE paso_ruta ADD CONSTRAINT ck_paso_ruta_hito_o_parada CHECK (
    (nombre_hito IS NOT NULL
     AND nombre_parroquia_hito IS NOT NULL
     AND nombre_municipio_hito IS NOT NULL
     AND nombre_estado_hito IS NOT NULL
     AND cod_terminal IS NULL)
    OR
    (nombre_hito IS NULL
     AND nombre_parroquia_hito IS NULL
     AND nombre_municipio_hito IS NULL
     AND nombre_estado_hito IS NULL
     AND cod_terminal IS NOT NULL)
);

ALTER TABLE paso_ruta ADD CONSTRAINT ck_paso_ruta_orden CHECK (nro_orden >= 1);

ALTER TABLE paso_ruta ADD CONSTRAINT ck_paso_ruta_tiempo CHECK (tiempo_estimado_min >= 0);


-- =====================================================================
-- §7. VERIFICACIÓN
-- =====================================================================
-- Listar todos los CHECK registrados
SELECT
    conrelid::regclass AS tabla,
    conname            AS constraint,
    pg_get_constraintdef(oid) AS definicion
FROM pg_constraint
WHERE contype = 'c'
  AND connamespace = 'public'::regnamespace
ORDER BY tabla, constraint;

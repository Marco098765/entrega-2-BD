// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';

const ESTADOS_OPERATIVOS = new Set([
  'disponible',
  'en_restauracion',
  'clausurado_temporalmente',
  'cerrado_permanentemente',
]);

const ESTADOS_CONSERVACION = new Set(['excelente', 'bueno', 'regular', 'deficiente', 'critico']);

const DIAS_SEMANA = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];

// Whitelist de columnas ordenables expuestas por fn_hito_listar_filtrado
const SORT_COLS = new Set([
  'nombre_hito',
  'estado_operativo',
  'nombre_estado',
  'nombre_municipio',
  'nombre_parroquia',
  'elevacion',
  'estado_conservacion',
  'libre_acceso',
]);

function texto(value) {
  if (value === undefined || value === null) return null;
  const normalizado = String(value).trim();
  return normalizado === '' ? null : normalizado;
}

function errorHttp(status, message) {
  const err = new Error(message);
  err.status = status;
  return err;
}

function valoresClave(key) {
  return [key.nombre_hito, key.nombre_parroquia, key.nombre_municipio, key.nombre_estado];
}

function claveDesdeQuery(query = {}) {
  const key = {
    nombre_hito: texto(query.nombre_hito),
    nombre_parroquia: texto(query.nombre_parroquia),
    nombre_municipio: texto(query.nombre_municipio),
    nombre_estado: texto(query.nombre_estado),
  };

  if (!key.nombre_hito || !key.nombre_parroquia || !key.nombre_municipio || !key.nombre_estado) {
    return null;
  }
  return key;
}

function parseOptionalBoolean(value) {
  if (value === undefined || value === null || value === '') {
    return { valid: true, value: null };
  }
  if (typeof value === 'boolean') {
    return { valid: true, value };
  }

  const normalizado = String(value).trim().toLowerCase();
  if (normalizado === 'true' || normalizado === '1') return { valid: true, value: true };
  if (normalizado === 'false' || normalizado === '0') return { valid: true, value: false };
  return { valid: false, value: null };
}

function parseBooleanRequired(value, campo) {
  if (typeof value === 'boolean') return value;
  if (typeof value === 'string') {
    const normalizado = value.trim().toLowerCase();
    if (normalizado === 'true') return true;
    if (normalizado === 'false') return false;
  }
  throw errorHttp(400, `El campo ${campo} debe ser true o false.`);
}

function numeroRequired(value, campo, min = null, max = null) {
  const numero = Number(value);
  if (
    value === undefined ||
    value === null ||
    value === '' ||
    Number.isNaN(numero) ||
    !Number.isFinite(numero)
  ) {
    throw errorHttp(400, `El campo ${campo} debe ser un número válido.`);
  }
  if (min !== null && numero < min) {
    throw errorHttp(400, `El campo ${campo} debe ser mayor o igual a ${min}.`);
  }
  if (max !== null && numero > max) {
    throw errorHttp(400, `El campo ${campo} debe ser menor o igual a ${max}.`);
  }
  return numero;
}

function normalizarHora(value) {
  const horario = texto(value);
  if (!horario) return null;
  const match = /^([01]\d|2[0-3]):([0-5]\d)(?::([0-5]\d))?$/.exec(horario);
  if (!match) return null;
  return `${match[1]}:${match[2]}`;
}

function minutos(hora) {
  const [h, m] = hora.split(':').map(Number);
  return h * 60 + m;
}

function parsearPayloadHito(body = {}) {
  const key = {
    nombre_hito: texto(body.nombre_hito),
    nombre_parroquia: texto(body.nombre_parroquia),
    nombre_municipio: texto(body.nombre_municipio),
    nombre_estado: texto(body.nombre_estado),
  };

  if (!key.nombre_hito) throw errorHttp(400, 'El nombre del hito es obligatorio.');
  if (!key.nombre_parroquia || !key.nombre_municipio || !key.nombre_estado) {
    throw errorHttp(400, 'La parroquia, el municipio y el estado del hito son obligatorios.');
  }
  if (key.nombre_hito.length > 150) {
    throw errorHttp(400, 'El nombre del hito no puede superar 150 caracteres.');
  }
  if (key.nombre_parroquia.length > 80 || key.nombre_municipio.length > 80) {
    throw errorHttp(400, 'La parroquia y el municipio no pueden superar 80 caracteres.');
  }
  if (key.nombre_estado.length > 60) {
    throw errorHttp(400, 'El estado no puede superar 60 caracteres.');
  }

  const estado_operativo = texto(body.estado_operativo);
  if (!ESTADOS_OPERATIVOS.has(estado_operativo)) {
    throw errorHttp(
      400,
      'El estado operativo debe ser: disponible, en_restauracion, clausurado_temporalmente o cerrado_permanentemente.'
    );
  }

  const estado_conservacion = texto(body.estado_conservacion);
  if (!ESTADOS_CONSERVACION.has(estado_conservacion)) {
    throw errorHttp(
      400,
      'El estado de conservación debe ser: excelente, bueno, regular, deficiente o critico.'
    );
  }

  const libre_acceso = parseBooleanRequired(body.libre_acceso, 'libre_acceso');
  const latitud = numeroRequired(body.latitud, 'latitud', -90, 90);
  const longitud = numeroRequired(body.longitud, 'longitud', -180, 180);
  const elevacion = numeroRequired(body.elevacion, 'elevacion');

  const categorias = [
    ...new Set((Array.isArray(body.categorias) ? body.categorias : []).map(texto).filter(Boolean)),
  ];
  if (categorias.length === 0) {
    throw errorHttp(400, 'Debes seleccionar al menos una categoría para el hito.');
  }
  if (categorias.some((categoria) => categoria.length > 60)) {
    throw errorHttp(400, 'El nombre de una categoría no puede superar 60 caracteres.');
  }

  const horariosRaw = Array.isArray(body.horarios) ? body.horarios : [];
  if (libre_acceso && horariosRaw.length > 0) {
    throw errorHttp(400, 'Un hito con libre acceso no puede tener horarios de visita.');
  }
  if (!libre_acceso && horariosRaw.length === 0) {
    throw errorHttp(
      400,
      'Debes registrar al menos un horario para un hito que no es de libre acceso.'
    );
  }

  const horarios = [];
  const vistos = new Set();
  for (const item of horariosRaw) {
    const dia_semana = texto(item?.dia_semana);
    if (!DIAS_SEMANA.includes(dia_semana)) {
      throw errorHttp(
        400,
        'El día del horario debe ser: lunes, martes, miercoles, jueves, viernes, sabado o domingo.'
      );
    }

    const hora_apertura = normalizarHora(item?.hora_apertura);
    const hora_cierre = normalizarHora(item?.hora_cierre);
    if (!hora_apertura || !hora_cierre) {
      throw errorHttp(400, 'Las horas de apertura y cierre deben tener el formato HH:MM.');
    }
    if (minutos(hora_cierre) <= minutos(hora_apertura)) {
      throw errorHttp(400, `La hora de cierre debe ser mayor que la de apertura (${dia_semana}).`);
    }

    const identificador = `${dia_semana}|${hora_apertura}`;
    if (vistos.has(identificador)) continue;
    vistos.add(identificador);

    horarios.push({ dia_semana, hora_apertura, hora_cierre });
  }

  return {
    key,
    values: {
      descripcion: texto(body.descripcion),
      estado_operativo,
      libre_acceso,
      estado_conservacion,
      latitud,
      longitud,
      elevacion,
    },
    categorias,
    horarios,
  };
}

async function asignarCategorias(client, key, categorias) {
  for (const categoria of categorias) {
    await client.query('SELECT sp_categoria_hito_asignar($1, $2, $3, $4, $5)', [
      ...valoresClave(key),
      categoria,
    ]);
  }
}

async function agregarHorarios(client, key, horarios) {
  for (const horario of horarios) {
    await client.query('SELECT sp_horario_visita_agregar($1, $2, $3, $4, $5, $6, $7)', [
      ...valoresClave(key),
      horario.dia_semana,
      horario.hora_apertura,
      horario.hora_cierre,
    ]);
  }
}

function traducirErrorEscritura(err) {
  if (err.status) return err;

  if (err.code === '23503') {
    const traducido = errorHttp(
      400,
      'El territorio o alguna de las categorías seleccionadas no existe en la base de datos.'
    );
    traducido.code = err.code;
    traducido.detail = err.detail;
    return traducido;
  }

  if (err.code === '23505') {
    const traducido = errorHttp(
      409,
      'Ya existe un hito con ese nombre en la misma parroquia, municipio y estado.'
    );
    traducido.code = err.code;
    traducido.detail = err.detail;
    return traducido;
  }

  return err;
}

export async function listarHitos(req, res) {
  const search = texto(req.query.search);
  const estado = texto(req.query.estado);
  const municipio = texto(req.query.municipio);
  const parroquia = texto(req.query.parroquia);
  const categoria = texto(req.query.categoria);
  const estadoOperativo = texto(req.query.estadoOperativo);

  const libres = parseOptionalBoolean(req.query.libreAcceso);
  if (!libres.valid) {
    throw errorHttp(400, 'El filtro libreAcceso debe ser true o false.');
  }
  if (estadoOperativo && !ESTADOS_OPERATIVOS.has(estadoOperativo)) {
    throw errorHttp(400, 'El filtro estadoOperativo recibido no es válido.');
  }

  const sortSolicitado = texto(req.query.sortCol);
  const sortCol = SORT_COLS.has(sortSolicitado) ? sortSolicitado : 'nombre_hito';
  const sortDir = String(req.query.sortDir || 'ASC').toUpperCase() === 'DESC' ? 'DESC' : 'ASC';
  const page = Math.max(1, Number(req.query.page) || 1);
  const pageSize = Math.min(100, Math.max(1, Number(req.query.pageSize) || 10));

  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT *
         FROM fn_hito_listar_filtrado(
           $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11
         )`,
      [
        search,
        estado,
        municipio,
        parroquia,
        categoria,
        estadoOperativo,
        libres.value,
        sortCol,
        sortDir,
        page,
        pageSize,
      ]
    );
    return rows;
  });

  const total = rows.length > 0 ? Number(rows[0].total) : 0;
  return res.json({ rows, total, page, pageSize });
}

export async function obtenerHitoDetalle(req, res) {
  const key = claveDesdeQuery(req.query);
  if (!key) {
    throw errorHttp(
      400,
      'Debes indicar nombre_hito, nombre_parroquia, nombre_municipio y nombre_estado.'
    );
  }

  const data = await withRole(req.user.dbRole, async (client) => {
    const hitoRes = await client.query(
      `SELECT h.*,
              m.promedio_calificacion,
              m.promedio_seguridad,
              m.total_visitas,
              m.incidencias_abiertas,
              m.total_anclajes_ra
         FROM hito h
         JOIN v_hito_con_metricas m
           ON m.nombre_hito      = h.nombre_hito
          AND m.nombre_parroquia = h.nombre_parroquia
          AND m.nombre_municipio = h.nombre_municipio
          AND m.nombre_estado    = h.nombre_estado
        WHERE h.nombre_hito      = $1
          AND h.nombre_parroquia = $2
          AND h.nombre_municipio = $3
          AND h.nombre_estado    = $4`,
      valoresClave(key)
    );

    if (!hitoRes.rows[0]) return null;

    const categoriasRes = await client.query(
      `SELECT nombre_categoria
         FROM hito_categoria
        WHERE nombre_hito      = $1
          AND nombre_parroquia = $2
          AND nombre_municipio = $3
          AND nombre_estado    = $4
        ORDER BY nombre_categoria ASC`,
      valoresClave(key)
    );

    const horariosRes = await client.query(
      `SELECT dia_semana, hora_apertura, hora_cierre
         FROM horario_visita
        WHERE nombre_hito      = $1
          AND nombre_parroquia = $2
          AND nombre_municipio = $3
          AND nombre_estado    = $4
        ORDER BY CASE dia_semana
                   WHEN 'lunes'     THEN 1
                   WHEN 'martes'    THEN 2
                   WHEN 'miercoles' THEN 3
                   WHEN 'jueves'    THEN 4
                   WHEN 'viernes'   THEN 5
                   WHEN 'sabado'    THEN 6
                   WHEN 'domingo'   THEN 7
                 END,
                 hora_apertura ASC`,
      valoresClave(key)
    );

    const anclajesRes = await client.query(
      `SELECT nro_anclaje, id_recurso_3d, latitud, longitud, altitud,
              azimut, inclinacion, rotacion, radio_activacion_m, escala
         FROM anclaje_ra
        WHERE nombre_hito      = $1
          AND nombre_parroquia = $2
          AND nombre_municipio = $3
          AND nombre_estado    = $4
        ORDER BY nro_anclaje ASC`,
      valoresClave(key)
    );

    return {
      hito: hitoRes.rows[0],
      categorias: categoriasRes.rows.map((row) => row.nombre_categoria),
      horarios: horariosRes.rows.map((row) => ({
        dia_semana: row.dia_semana,
        hora_apertura: String(row.hora_apertura).slice(0, 5),
        hora_cierre: String(row.hora_cierre).slice(0, 5),
      })),
      anclajes: anclajesRes.rows,
    };
  });

  if (!data) {
    throw errorHttp(404, 'El hito solicitado no existe.');
  }

  return res.json(data);
}

export async function crearHito(req, res) {
  const payload = parsearPayloadHito(req.body);

  try {
    await withRole('rol_institucion', async (client) => {
      await client.query('SET CONSTRAINTS ALL DEFERRED');

      await client.query('SELECT sp_hito_crear($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)', [
        ...valoresClave(payload.key),
        payload.values.descripcion,
        payload.values.estado_operativo,
        payload.values.libre_acceso,
        payload.values.estado_conservacion,
        payload.values.latitud,
        payload.values.longitud,
        payload.values.elevacion,
      ]);

      await asignarCategorias(client, payload.key, payload.categorias);
      await agregarHorarios(client, payload.key, payload.horarios);
    });
  } catch (err) {
    throw traducirErrorEscritura(err);
  }

  return res.status(201).json({
    message: 'Hito creado correctamente.',
    hito: payload.key,
  });
}

export async function actualizarHito(req, res) {
  const payload = parsearPayloadHito(req.body);

  try {
    await withRole('rol_institucion', async (client) => {
      await client.query('SET CONSTRAINTS ALL DEFERRED');

      const existe = await client.query(
        `SELECT 1
           FROM hito
          WHERE nombre_hito      = $1
            AND nombre_parroquia = $2
            AND nombre_municipio = $3
            AND nombre_estado    = $4
          FOR UPDATE`,
        valoresClave(payload.key)
      );
      if (existe.rowCount === 0) {
        throw errorHttp(404, 'El hito solicitado no existe.');
      }

      // Se eliminan los horarios antes del UPDATE para permitir libre_acceso FALSE -> TRUE
      // sin incumplir el disparador inmediato trg_hito_libre_acceso_sin_horarios.
      await client.query(
        `DELETE FROM horario_visita
          WHERE nombre_hito      = $1
            AND nombre_parroquia = $2
            AND nombre_municipio = $3
            AND nombre_estado    = $4`,
        valoresClave(payload.key)
      );

      await client.query(
        'SELECT sp_hito_actualizar($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)',
        [
          ...valoresClave(payload.key),
          payload.values.descripcion,
          payload.values.estado_operativo,
          payload.values.libre_acceso,
          payload.values.estado_conservacion,
          payload.values.latitud,
          payload.values.longitud,
          payload.values.elevacion,
        ]
      );

      await client.query(
        `DELETE FROM hito_categoria
          WHERE nombre_hito      = $1
            AND nombre_parroquia = $2
            AND nombre_municipio = $3
            AND nombre_estado    = $4`,
        valoresClave(payload.key)
      );

      await asignarCategorias(client, payload.key, payload.categorias);
      await agregarHorarios(client, payload.key, payload.horarios);
    });
  } catch (err) {
    throw traducirErrorEscritura(err);
  }

  return res.json({
    message: 'Hito actualizado correctamente.',
    hito: payload.key,
  });
}

export async function eliminarHito(req, res) {
  const key = claveDesdeQuery(req.query);
  if (!key) {
    throw errorHttp(
      400,
      'Debes indicar nombre_hito, nombre_parroquia, nombre_municipio y nombre_estado.'
    );
  }

  try {
    await withRole('rol_institucion', async (client) => {
      const existe = await client.query(
        `SELECT 1
           FROM hito
          WHERE nombre_hito      = $1
            AND nombre_parroquia = $2
            AND nombre_municipio = $3
            AND nombre_estado    = $4
          FOR UPDATE`,
        valoresClave(key)
      );
      if (existe.rowCount === 0) {
        throw errorHttp(404, 'El hito solicitado no existe.');
      }

      await client.query('SELECT sp_hito_eliminar($1, $2, $3, $4)', valoresClave(key));
    });
  } catch (err) {
    if (err.code === '23503') {
      throw errorHttp(
        409,
        'No se puede eliminar el hito porque tiene registros asociados (incidencias, visitas, evaluaciones o rutas).'
      );
    }
    throw err;
  }

  return res.json({ message: 'Hito eliminado correctamente.' });
}

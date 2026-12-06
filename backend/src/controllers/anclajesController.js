// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';

const SORT_COLS = new Set([
  'nombre_hito',
  'id_recurso_3d',
  'nro_anclaje',
  'radio_activacion_m',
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

function enteroRequired(value, campo, min = null) {
  const numero = Number(value);
  if (
    value === undefined ||
    value === null ||
    value === '' ||
    !Number.isInteger(numero)
  ) {
    throw errorHttp(400, `El campo ${campo} debe ser un número entero válido.`);
  }
  if (min !== null && numero < min) {
    throw errorHttp(400, `El campo ${campo} debe ser mayor o igual a ${min}.`);
  }
  return numero;
}

function valoresClave(key) {
  return [key.nombre_hito, key.nombre_parroquia, key.nombre_municipio, key.nombre_estado];
}

function claveAnclajeDesdeQuery(query = {}) {
  const key = {
    nombre_hito: texto(query.nombre_hito),
    nombre_parroquia: texto(query.nombre_parroquia),
    nombre_municipio: texto(query.nombre_municipio),
    nombre_estado: texto(query.nombre_estado),
    nro_anclaje: Number(query.nro_anclaje),
  };

  if (
    !key.nombre_hito ||
    !key.nombre_parroquia ||
    !key.nombre_municipio ||
    !key.nombre_estado ||
    !Number.isInteger(key.nro_anclaje) ||
    key.nro_anclaje < 1
  ) {
    return null;
  }
  return key;
}

function parsearPayloadAnclaje(body = {}) {
  const key = {
    nombre_hito: texto(body.nombre_hito),
    nombre_parroquia: texto(body.nombre_parroquia),
    nombre_municipio: texto(body.nombre_municipio),
    nombre_estado: texto(body.nombre_estado),
  };

  if (!key.nombre_hito || !key.nombre_parroquia || !key.nombre_municipio || !key.nombre_estado) {
    throw errorHttp(
      400,
      'El hito del anclaje debe indicar nombre, parroquia, municipio y estado.'
    );
  }

  const nro_anclaje = enteroRequired(body.nro_anclaje, 'nro_anclaje', 1);
  const latitud = numeroRequired(body.latitud, 'latitud', -90, 90);
  const longitud = numeroRequired(body.longitud, 'longitud', -180, 180);
  const altitud = numeroRequired(body.altitud, 'altitud');
  const azimut = numeroRequired(body.azimut, 'azimut', 0, 359.99);
  const inclinacion = numeroRequired(body.inclinacion, 'inclinacion', -90, 90);
  const rotacion = numeroRequired(body.rotacion, 'rotacion', 0, 359.99);
  const radio_activacion_m = numeroRequired(body.radio_activacion_m, 'radio_activacion_m');
  const escala = numeroRequired(body.escala, 'escala');

  if (radio_activacion_m <= 0) {
    throw errorHttp(400, 'El radio de activación debe ser mayor que 0.');
  }
  if (escala <= 0) {
    throw errorHttp(400, 'La escala debe ser mayor que 0.');
  }

  const id_recurso_3d = texto(body.id_recurso_3d);
  if (!id_recurso_3d) {
    throw errorHttp(400, 'El identificador del recurso 3D es obligatorio.');
  }
  if (id_recurso_3d.length > 100) {
    throw errorHttp(400, 'El identificador del recurso 3D no puede superar 100 caracteres.');
  }

  return {
    key,
    values: {
      nro_anclaje,
      latitud,
      longitud,
      altitud,
      azimut,
      inclinacion,
      rotacion,
      id_recurso_3d,
      radio_activacion_m,
      escala,
    },
  };
}

function argumentosAnclaje(key, values) {
  return [
    ...valoresClave(key),
    values.nro_anclaje,
    values.latitud,
    values.longitud,
    values.altitud,
    values.azimut,
    values.inclinacion,
    values.rotacion,
    values.id_recurso_3d,
    values.radio_activacion_m,
    values.escala,
  ];
}

function traducirErrorAnclaje(err) {
  if (err.status) return err;

  if (err.code === '23505') {
    const traducido = errorHttp(
      409,
      'Ya existe un anclaje con ese número para el hito seleccionado.'
    );
    traducido.code = err.code;
    traducido.detail = err.detail;
    return traducido;
  }

  if (err.code === '23503') {
    const traducido = errorHttp(400, 'El hito seleccionado no existe.');
    traducido.code = err.code;
    traducido.detail = err.detail;
    return traducido;
  }

  return err;
}

export async function listarAnclajes(req, res) {
  const search = texto(req.query.search);
  const nombreHito = texto(req.query.nombre_hito);
  const sortSolicitado = texto(req.query.sortCol);
  const sortCol = SORT_COLS.has(sortSolicitado) ? sortSolicitado : 'nombre_hito';
  const sortDir = String(req.query.sortDir || 'ASC').toUpperCase() === 'DESC' ? 'DESC' : 'ASC';
  const page = Math.max(1, Number(req.query.page) || 1);
  const pageSize = Math.min(100, Math.max(1, Number(req.query.pageSize) || 10));

  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT *
         FROM fn_anclaje_ra_listar($1, $2, $3, $4, $5, $6)`,
      [search, nombreHito, sortCol, sortDir, page, pageSize]
    );
    return rows;
  });

  const total = rows.length > 0 ? Number(rows[0].total) : 0;
  return res.json({ rows, total, page, pageSize });
}

export async function listarCercanos(req, res) {
  const latitud = numeroRequired(req.query.latitud, 'latitud', -90, 90);
  const longitud = numeroRequired(req.query.longitud, 'longitud', -180, 180);
  const elevacion = numeroRequired(req.query.elevacion, 'elevacion');
  const radio =
    req.query.radio === undefined || req.query.radio === ''
      ? 50
      : numeroRequired(req.query.radio, 'radio');

  if (radio <= 0) {
    throw errorHttp(400, 'El radio de búsqueda debe ser mayor que 0.');
  }
  if (radio > 10000) {
    throw errorHttp(400, 'El radio de búsqueda no puede superar 10.000 metros.');
  }

  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT *
         FROM fn_anclajes_ra_cercanos($1, $2, $3, $4)`,
      [latitud, longitud, elevacion, radio]
    );
    return rows;
  });

  return res.json({ rows, latitud, longitud, elevacion, radio });
}

export async function crearAnclaje(req, res) {
  const payload = parsearPayloadAnclaje(req.body);

  try {
    await withRole('rol_institucion', async (client) => {
      await client.query(
        `SELECT sp_anclaje_ra_crear($1, $2, $3, $4, $5, $6, $7, $8, $9,
                                    $10, $11, $12, $13, $14)`,
        argumentosAnclaje(payload.key, payload.values)
      );
    });
  } catch (err) {
    throw traducirErrorAnclaje(err);
  }

  return res.status(201).json({
    message: 'Anclaje RA creado correctamente.',
    anclaje: { ...payload.key, nro_anclaje: payload.values.nro_anclaje },
  });
}

export async function actualizarAnclaje(req, res) {
  const payload = parsearPayloadAnclaje(req.body);
  const key = { ...payload.key, nro_anclaje: payload.values.nro_anclaje };

  try {
    await withRole('rol_institucion', async (client) => {
      const existe = await client.query(
        `SELECT 1
           FROM anclaje_ra
          WHERE nombre_hito      = $1
            AND nombre_parroquia = $2
            AND nombre_municipio = $3
            AND nombre_estado    = $4
            AND nro_anclaje      = $5
          FOR UPDATE`,
        valoresClave(key).concat(key.nro_anclaje)
      );
      if (existe.rowCount === 0) {
        throw errorHttp(404, 'El anclaje RA solicitado no existe.');
      }

      await client.query(
        `SELECT sp_anclaje_ra_actualizar($1, $2, $3, $4, $5, $6, $7, $8, $9,
                                         $10, $11, $12, $13, $14)`,
        argumentosAnclaje(payload.key, payload.values)
      );
    });
  } catch (err) {
    throw traducirErrorAnclaje(err);
  }

  return res.json({
    message: 'Anclaje RA actualizado correctamente.',
    anclaje: key,
  });
}

export async function eliminarAnclaje(req, res) {
  const key = claveAnclajeDesdeQuery(req.query);
  if (!key) {
    throw errorHttp(
      400,
      'Debes indicar nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado y nro_anclaje.'
    );
  }

  try {
    await withRole('rol_institucion', async (client) => {
      const existe = await client.query(
        `SELECT 1
           FROM anclaje_ra
          WHERE nombre_hito      = $1
            AND nombre_parroquia = $2
            AND nombre_municipio = $3
            AND nombre_estado    = $4
            AND nro_anclaje      = $5
          FOR UPDATE`,
        valoresClave(key).concat(key.nro_anclaje)
      );
      if (existe.rowCount === 0) {
        throw errorHttp(404, 'El anclaje RA solicitado no existe.');
      }

      await client.query('SELECT sp_anclaje_ra_eliminar($1, $2, $3, $4, $5)', [
        ...valoresClave(key),
        key.nro_anclaje,
      ]);
    });
  } catch (err) {
    throw traducirErrorAnclaje(err);
  }

  return res.json({ message: 'Anclaje RA eliminado correctamente.' });
}

// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';

const MODALIDADES = new Set(['metro', 'autobus_urbano', 'embarcadero', 'teleferico']);
const NIVELES_ACCESIBILIDAD = new Set(['total', 'parcial', 'ninguna']);
const ESTADOS_DISPONIBILIDAD = new Set([
  'activa',
  'en_mantenimiento',
  'fuera_de_servicio',
]);
const SORT_COLS = new Set([
  'cod_terminal',
  'nombre',
  'modalidad',
  'estado_disponibilidad',
  'tarifa_basica',
]);
const CAMPOS_EQUIPAMIENTO = [
  'tiene_techo',
  'tiene_iluminacion',
  'tiene_taquilla',
  'tiene_vigilancia',
  'tiene_estacionamiento',
  'tiene_resguardo_bicicletas',
];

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

function claveVia(via = {}) {
  return [via.nombre_via, via.nombre_municipio, via.nombre_estado].join('||');
}

function claveHito(hito = {}) {
  return [
    hito.nombre_hito,
    hito.nombre_parroquia,
    hito.nombre_municipio,
    hito.nombre_estado,
  ].join('||');
}

function valoresVia(via) {
  return [via.nombre_via, via.nombre_municipio, via.nombre_estado];
}

function valoresHito(hito) {
  return [
    hito.nombre_hito,
    hito.nombre_parroquia,
    hito.nombre_municipio,
    hito.nombre_estado,
  ];
}

function normalizarHora(value) {
  const hora = texto(value);
  if (!hora) return null;
  const match = /^([01]\d|2[0-3]):([0-5]\d)(?::([0-5]\d))?$/.exec(hora);
  if (!match) return null;
  return `${match[1]}:${match[2]}`;
}

function minutos(hora) {
  const [h, m] = hora.split(':').map(Number);
  return h * 60 + m;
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

function parseBooleanRequired(value, campo) {
  if (typeof value === 'boolean') return value;
  if (typeof value === 'string') {
    const normalizado = value.trim().toLowerCase();
    if (normalizado === 'true') return true;
    if (normalizado === 'false') return false;
  }
  throw errorHttp(400, `El campo ${campo} debe ser true o false.`);
}

function normalizarVias(raw) {
  if (!Array.isArray(raw)) return [];
  const vias = [];
  const vistos = new Set();

  for (const item of raw) {
    const via = {
      nombre_via: texto(item?.nombre_via),
      nombre_municipio: texto(item?.nombre_municipio),
      nombre_estado: texto(item?.nombre_estado),
    };
    if (!via.nombre_via || !via.nombre_municipio || !via.nombre_estado) {
      throw errorHttp(400, 'Cada vía asociada debe indicar nombre, municipio y estado.');
    }
    const clave = claveVia(via);
    if (vistos.has(clave)) continue;
    vistos.add(clave);
    vias.push(via);
  }

  return vias;
}

function normalizarHitos(raw) {
  if (!Array.isArray(raw)) return [];
  const hitos = [];
  const vistos = new Set();

  for (const item of raw) {
    const hito = {
      nombre_hito: texto(item?.nombre_hito),
      nombre_parroquia: texto(item?.nombre_parroquia),
      nombre_municipio: texto(item?.nombre_municipio),
      nombre_estado: texto(item?.nombre_estado),
    };
    if (
      !hito.nombre_hito ||
      !hito.nombre_parroquia ||
      !hito.nombre_municipio ||
      !hito.nombre_estado
    ) {
      throw errorHttp(
        400,
        'Cada hito asociado debe indicar nombre, parroquia, municipio y estado.'
      );
    }
    const clave = claveHito(hito);
    if (vistos.has(clave)) continue;
    vistos.add(clave);
    hitos.push(hito);
  }

  return hitos;
}

function parsearPayloadParada(body = {}) {
  const cod_terminal = texto(body.cod_terminal);
  const nombre = texto(body.nombre);

  if (!cod_terminal) throw errorHttp(400, 'El código de terminal es obligatorio.');
  if (cod_terminal.length > 20) {
    throw errorHttp(400, 'El código de terminal no puede superar 20 caracteres.');
  }
  if (!nombre) throw errorHttp(400, 'El nombre de la parada es obligatorio.');
  if (nombre.length > 150) {
    throw errorHttp(400, 'El nombre de la parada no puede superar 150 caracteres.');
  }

  const modalidad = texto(body.modalidad);
  if (!MODALIDADES.has(modalidad)) {
    throw errorHttp(
      400,
      'La modalidad debe ser: metro, autobus_urbano, embarcadero o teleferico.'
    );
  }

  const nivel_accesibilidad = texto(body.nivel_accesibilidad);
  if (!NIVELES_ACCESIBILIDAD.has(nivel_accesibilidad)) {
    throw errorHttp(400, 'El nivel de accesibilidad debe ser: total, parcial o ninguna.');
  }

  const estado_disponibilidad = texto(body.estado_disponibilidad);
  if (!ESTADOS_DISPONIBILIDAD.has(estado_disponibilidad)) {
    throw errorHttp(
      400,
      'El estado debe ser: activa, en_mantenimiento o fuera_de_servicio.'
    );
  }

  const tarifa_basica = numeroRequired(body.tarifa_basica, 'tarifa_basica', 0);
  const frecuencia_paso_min = enteroRequired(
    body.frecuencia_paso_min,
    'frecuencia_paso_min',
    1
  );
  const aforo_maximo = enteroRequired(body.aforo_maximo, 'aforo_maximo', 1);
  const latitud = numeroRequired(body.latitud, 'latitud', -90, 90);
  const longitud = numeroRequired(body.longitud, 'longitud', -180, 180);
  const elevacion = numeroRequired(body.elevacion, 'elevacion');

  const hora_apertura = normalizarHora(body.hora_apertura);
  const hora_cierre = normalizarHora(body.hora_cierre);
  if (!hora_apertura || !hora_cierre) {
    throw errorHttp(400, 'Las horas de apertura y cierre deben tener el formato HH:MM.');
  }
  if (minutos(hora_cierre) <= minutos(hora_apertura)) {
    throw errorHttp(400, 'La hora de cierre debe ser mayor que la de apertura.');
  }

  const equipamiento = {};
  for (const campo of CAMPOS_EQUIPAMIENTO) {
    equipamiento[campo] = parseBooleanRequired(body[campo], campo);
  }

  const vias = normalizarVias(body.vias);
  const hitos = normalizarHitos(body.hitos);

  if (estado_disponibilidad === 'activa' && vias.length === 0) {
    throw errorHttp(
      400,
      'Una parada en estado activa requiere al menos una vía asociada.'
    );
  }

  return {
    values: {
      cod_terminal,
      nombre,
      modalidad,
      tarifa_basica,
      nivel_accesibilidad,
      estado_disponibilidad,
      frecuencia_paso_min,
      aforo_maximo,
      latitud,
      longitud,
      elevacion,
      hora_apertura,
      hora_cierre,
      ...equipamiento,
    },
    vias,
    hitos,
  };
}

async function obtenerEstadosVias(client, vias) {
  const estados = new Map();

  for (const via of vias) {
    const { rows } = await client.query(
      `SELECT estado_operativo
         FROM via
        WHERE nombre_via       = $1
          AND nombre_municipio = $2
          AND nombre_estado    = $3`,
      valoresVia(via)
    );

    if (!rows[0]) {
      throw errorHttp(400, `La vía "${via.nombre_via}" no existe.`);
    }
    estados.set(claveVia(via), rows[0].estado_operativo);
  }

  return estados;
}

function argumentosParada(values) {
  return [
    values.cod_terminal,
    values.nombre,
    values.modalidad,
    values.tarifa_basica,
    values.nivel_accesibilidad,
    values.estado_disponibilidad,
    values.frecuencia_paso_min,
    values.aforo_maximo,
    values.latitud,
    values.longitud,
    values.elevacion,
    values.hora_apertura,
    values.hora_cierre,
    values.tiene_techo,
    values.tiene_iluminacion,
    values.tiene_taquilla,
    values.tiene_vigilancia,
    values.tiene_estacionamiento,
    values.tiene_resguardo_bicicletas,
  ];
}

function normalizarParadaFila(fila) {
  return {
    ...fila,
    hora_apertura: String(fila.hora_apertura).slice(0, 5),
    hora_cierre: String(fila.hora_cierre).slice(0, 5),
  };
}

function traducirErrorParada(err) {
  if (err.status) return err;

  if (err.code === '23505') {
    const traducido = errorHttp(409, 'Ya existe una parada con ese código de terminal.');
    traducido.code = err.code;
    traducido.detail = err.detail;
    return traducido;
  }

  if (err.code === '23503') {
    const traducido = errorHttp(
      400,
      'La vía o el hito seleccionado no existe en la base de datos.'
    );
    traducido.code = err.code;
    traducido.detail = err.detail;
    return traducido;
  }

  return err;
}

export async function listarParadas(req, res) {
  const search = texto(req.query.search);
  const modalidad = texto(req.query.modalidad);
  const estado = texto(req.query.estado);

  if (modalidad && !MODALIDADES.has(modalidad)) {
    throw errorHttp(400, 'El filtro modalidad no es válido.');
  }
  if (estado && !ESTADOS_DISPONIBILIDAD.has(estado)) {
    throw errorHttp(400, 'El filtro estado no es válido.');
  }

  const sortSolicitado = texto(req.query.sortCol);
  const sortCol = SORT_COLS.has(sortSolicitado) ? sortSolicitado : 'nombre';
  const sortDir = String(req.query.sortDir || 'ASC').toUpperCase() === 'DESC' ? 'DESC' : 'ASC';
  const page = Math.max(1, Number(req.query.page) || 1);
  const pageSize = Math.min(100, Math.max(1, Number(req.query.pageSize) || 10));

  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT *
         FROM fn_parada_listar($1, $2, $3, $4, $5, $6, $7)`,
      [search, modalidad, estado, sortCol, sortDir, page, pageSize]
    );
    return rows;
  });

  const total = rows.length > 0 ? Number(rows[0].total) : 0;
  return res.json({
    rows: rows.map(normalizarParadaFila),
    total,
    page,
    pageSize,
  });
}

export async function obtenerParadaDetalle(req, res) {
  const cod_terminal = texto(req.query.cod_terminal);
  if (!cod_terminal) {
    throw errorHttp(400, 'Debes indicar el código de terminal de la parada.');
  }

  const data = await withRole(req.user.dbRole, async (client) => {
    const paradaRes = await client.query(
      `SELECT *
         FROM parada_transporte
        WHERE cod_terminal = $1`,
      [cod_terminal]
    );

    if (!paradaRes.rows[0]) return null;

    const viasRes = await client.query(
      `SELECT pv.nombre_via,
              pv.nombre_municipio,
              pv.nombre_estado,
              v.tipo_via,
              v.estado_operativo
         FROM parada_via pv
         JOIN via v
           ON v.nombre_via       = pv.nombre_via
          AND v.nombre_municipio = pv.nombre_municipio
          AND v.nombre_estado    = pv.nombre_estado
        WHERE pv.cod_terminal = $1
        ORDER BY pv.nombre_via ASC`,
      [cod_terminal]
    );

    const hitosRes = await client.query(
      `SELECT nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado
         FROM parada_hito
        WHERE cod_terminal = $1
        ORDER BY nombre_hito ASC`,
      [cod_terminal]
    );

    return {
      parada: normalizarParadaFila(paradaRes.rows[0]),
      vias: viasRes.rows,
      hitos: hitosRes.rows,
    };
  });

  if (!data) {
    throw errorHttp(404, 'La parada solicitada no existe.');
  }

  return res.json(data);
}

export async function crearParada(req, res) {
  const payload = parsearPayloadParada(req.body);
  const cod_terminal = payload.values.cod_terminal;

  try {
    await withRole('rol_institucion', async (client) => {
      await client.query('SET CONSTRAINTS ALL DEFERRED');

      const estados = await obtenerEstadosVias(client, payload.vias);
      for (const via of payload.vias) {
        if (estados.get(claveVia(via)) === 'cierre_total') {
          throw errorHttp(
            400,
            `No se puede asociar la parada a la vía "${via.nombre_via}" porque tiene cierre_total.`
          );
        }
      }

      await client.query(
        `SELECT sp_parada_crear($1, $2, $3, $4, $5, $6, $7, $8, $9, $10,
                                $11, $12, $13, $14, $15, $16, $17, $18, $19)`,
        argumentosParada(payload.values)
      );

      for (const via of payload.vias) {
        await client.query('SELECT sp_parada_via_asignar($1, $2, $3, $4)', [
          cod_terminal,
          ...valoresVia(via),
        ]);
      }
      for (const hito of payload.hitos) {
        await client.query('SELECT sp_parada_hito_asignar($1, $2, $3, $4, $5)', [
          cod_terminal,
          ...valoresHito(hito),
        ]);
      }
    });
  } catch (err) {
    throw traducirErrorParada(err);
  }

  return res.status(201).json({
    message: 'Parada creada correctamente.',
    parada: { cod_terminal: payload.values.cod_terminal },
  });
}

export async function actualizarParada(req, res) {
  const payload = parsearPayloadParada(req.body);
  const cod_terminal = payload.values.cod_terminal;

  try {
    await withRole('rol_institucion', async (client) => {
      await client.query('SET CONSTRAINTS ALL DEFERRED');

      const existe = await client.query(
        `SELECT 1
           FROM parada_transporte
          WHERE cod_terminal = $1
          FOR UPDATE`,
        [cod_terminal]
      );
      if (existe.rowCount === 0) {
        throw errorHttp(404, 'La parada solicitada no existe.');
      }

      const viasActualesRes = await client.query(
        `SELECT nombre_via, nombre_municipio, nombre_estado
           FROM parada_via
          WHERE cod_terminal = $1`,
        [cod_terminal]
      );
      const hitosActualesRes = await client.query(
        `SELECT nombre_hito, nombre_parroquia, nombre_municipio, nombre_estado
           FROM parada_hito
          WHERE cod_terminal = $1`,
        [cod_terminal]
      );

      const estados = await obtenerEstadosVias(client, payload.vias);
      const setActualesVias = new Set(viasActualesRes.rows.map(claveVia));
      const setDeseadasVias = new Set(payload.vias.map(claveVia));
      const viasNuevas = payload.vias.filter((via) => !setActualesVias.has(claveVia(via)));

      for (const via of viasNuevas) {
        if (estados.get(claveVia(via)) === 'cierre_total') {
          throw errorHttp(
            400,
            `No se puede asociar la parada a la vía "${via.nombre_via}" porque tiene cierre_total.`
          );
        }
      }

      if (payload.values.estado_disponibilidad === 'activa') {
        const tieneViaHabilitada = payload.vias.some(
          (via) => estados.get(claveVia(via)) !== 'cierre_total'
        );
        if (!tieneViaHabilitada) {
          throw errorHttp(
            400,
            'Una parada en estado activa requiere al menos una vía habilitada (no cierre_total).'
          );
        }
      }

      await client.query(
        `SELECT sp_parada_actualizar($1, $2, $3, $4, $5, $6, $7, $8, $9, $10,
                                     $11, $12, $13, $14, $15, $16, $17, $18, $19)`,
        argumentosParada(payload.values)
      );

      for (const via of viasActualesRes.rows) {
        if (!setDeseadasVias.has(claveVia(via))) {
          await client.query('SELECT sp_parada_via_desasignar($1, $2, $3, $4)', [
            cod_terminal,
            ...valoresVia(via),
          ]);
        }
      }
      for (const via of viasNuevas) {
        await client.query('SELECT sp_parada_via_asignar($1, $2, $3, $4)', [
          cod_terminal,
          ...valoresVia(via),
        ]);
      }

      const setActualesHitos = new Set(hitosActualesRes.rows.map(claveHito));
      const setDeseadosHitos = new Set(payload.hitos.map(claveHito));

      for (const hito of hitosActualesRes.rows) {
        if (!setDeseadosHitos.has(claveHito(hito))) {
          await client.query('SELECT sp_parada_hito_desasignar($1, $2, $3, $4, $5)', [
            cod_terminal,
            ...valoresHito(hito),
          ]);
        }
      }
      for (const hito of payload.hitos) {
        if (!setActualesHitos.has(claveHito(hito))) {
          await client.query('SELECT sp_parada_hito_asignar($1, $2, $3, $4, $5)', [
            cod_terminal,
            ...valoresHito(hito),
          ]);
        }
      }
    });
  } catch (err) {
    throw traducirErrorParada(err);
  }

  return res.json({
    message: 'Parada actualizada correctamente.',
    parada: { cod_terminal },
  });
}

export async function eliminarParada(req, res) {
  const cod_terminal = texto(req.query.cod_terminal);
  if (!cod_terminal) {
    throw errorHttp(400, 'Debes indicar el código de terminal de la parada.');
  }

  try {
    await withRole('rol_institucion', async (client) => {
      const existe = await client.query(
        `SELECT 1
           FROM parada_transporte
          WHERE cod_terminal = $1
          FOR UPDATE`,
        [cod_terminal]
      );
      if (existe.rowCount === 0) {
        throw errorHttp(404, 'La parada solicitada no existe.');
      }

      await client.query('SELECT sp_parada_eliminar($1)', [cod_terminal]);
    });
  } catch (err) {
    if (err.code === '23503') {
      throw errorHttp(
        409,
        'No se puede eliminar la parada porque tiene pasos de ruta asociados.'
      );
    }
    throw err;
  }

  return res.json({ message: 'Parada eliminada correctamente.' });
}

// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';

const TIPOS_VIA = new Set(['calle', 'avenida', 'bulevar', 'camineria', 'sendero', 'puente']);
const ESTADOS_VIA = new Set(['operativa', 'cierre_parcial', 'cierre_total']);
const SORT_COLS = new Set([
  'nombre_via',
  'nombre_municipio',
  'nombre_estado',
  'tipo_via',
  'estado_operativo',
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

function claveVia(obj = {}) {
  return [obj.nombre_via, obj.nombre_municipio, obj.nombre_estado].join('||');
}

function valoresClave(key) {
  return [key.nombre_via, key.nombre_municipio, key.nombre_estado];
}

function claveDesdeQuery(query = {}) {
  const key = {
    nombre_via: texto(query.nombre_via),
    nombre_municipio: texto(query.nombre_municipio),
    nombre_estado: texto(query.nombre_estado),
  };

  if (!key.nombre_via || !key.nombre_municipio || !key.nombre_estado) {
    return null;
  }
  return key;
}

async function paradasDeVia(client, key) {
  const { rows } = await client.query(
    `SELECT DISTINCT p.cod_terminal, p.nombre, p.estado_disponibilidad
       FROM parada_transporte p
       JOIN parada_via pv ON pv.cod_terminal = p.cod_terminal
      WHERE pv.nombre_via       = $1
        AND pv.nombre_municipio = $2
        AND pv.nombre_estado    = $3
      ORDER BY p.cod_terminal ASC`,
    valoresClave(key)
  );
  return rows;
}

export async function listarVias(req, res) {
  const search = texto(req.query.search);
  const estado = texto(req.query.estado);
  const municipio = texto(req.query.municipio);
  const tipo = texto(req.query.tipo);
  const estadoOperativo = texto(req.query.estadoOperativo);

  if (tipo && !TIPOS_VIA.has(tipo)) {
    throw errorHttp(400, 'El filtro tipo no es válido.');
  }
  if (estadoOperativo && !ESTADOS_VIA.has(estadoOperativo)) {
    throw errorHttp(400, 'El filtro estadoOperativo no es válido.');
  }

  const sortSolicitado = texto(req.query.sortCol);
  const sortCol = SORT_COLS.has(sortSolicitado) ? sortSolicitado : 'nombre_via';
  const sortDir = String(req.query.sortDir || 'ASC').toUpperCase() === 'DESC' ? 'DESC' : 'ASC';
  const page = Math.max(1, Number(req.query.page) || 1);
  const pageSize = Math.min(100, Math.max(1, Number(req.query.pageSize) || 10));

  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT *
         FROM fn_via_listar($1, $2, $3, $4, $5, $6, $7, $8, $9)`,
      [search, estado, municipio, tipo, estadoOperativo, sortCol, sortDir, page, pageSize]
    );
    return rows;
  });

  const total = rows.length > 0 ? Number(rows[0].total) : 0;
  return res.json({ rows, total, page, pageSize });
}

export async function listarCatalogoVias(req, res) {
  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo
         FROM via
        ORDER BY nombre_via ASC`
    );
    return rows;
  });

  return res.json({ rows });
}

export async function obtenerViaDetalle(req, res) {
  const key = claveDesdeQuery(req.query);
  if (!key) {
    throw errorHttp(400, 'Debes indicar nombre_via, nombre_municipio y nombre_estado.');
  }

  const data = await withRole(req.user.dbRole, async (client) => {
    const viaRes = await client.query(
      `SELECT nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo
         FROM via
        WHERE nombre_via       = $1
          AND nombre_municipio = $2
          AND nombre_estado    = $3`,
      valoresClave(key)
    );

    if (!viaRes.rows[0]) return null;

    const tramosRes = await client.query(
      `SELECT t.nro_tramo,
              t.longitud_m,
              t.condicion_terreno,
              t.tiene_escalinata,
              t.origen_latitud,
              t.origen_longitud,
              t.origen_elevacion,
              t.destino_latitud,
              t.destino_longitud,
              t.destino_elevacion,
              t.desnivel_m,
              t.nombre_parroquia,
              t.nombre_municipio_parroquia,
              t.nombre_estado_parroquia,
              (SELECT STRING_AGG(m.modo_permitido, ', ' ORDER BY m.modo_permitido)
                 FROM tramo_via_modo m
                WHERE m.nombre_via           = t.nombre_via
                  AND m.nombre_municipio_via = t.nombre_municipio_via
                  AND m.nombre_estado_via    = t.nombre_estado_via
                  AND m.nro_tramo            = t.nro_tramo) AS modos
         FROM tramo_via t
        WHERE t.nombre_via           = $1
          AND t.nombre_municipio_via = $2
          AND t.nombre_estado_via    = $3
        ORDER BY t.nro_tramo ASC`,
      valoresClave(key)
    );

    const paradas = await paradasDeVia(client, key);

    return {
      via: viaRes.rows[0],
      tramos: tramosRes.rows.map((row) => ({
        ...row,
        modos: row.modos ? row.modos.split(', ') : [],
      })),
      paradas: paradas.map((parada) => ({
        cod_terminal: parada.cod_terminal,
        nombre: parada.nombre,
        estado_disponibilidad: parada.estado_disponibilidad,
      })),
    };
  });

  if (!data) {
    throw errorHttp(404, 'La vía solicitada no existe.');
  }

  return res.json(data);
}

export async function cambiarEstadoVia(req, res) {
  const body = req.body || {};
  const key = claveDesdeQuery(body);
  if (!key) {
    throw errorHttp(400, 'Debes indicar nombre_via, nombre_municipio y nombre_estado.');
  }

  const estadoOperativo = texto(body.estado_operativo);
  if (!ESTADOS_VIA.has(estadoOperativo)) {
    throw errorHttp(
      400,
      'El estado operativo debe ser: operativa, cierre_parcial o cierre_total.'
    );
  }

  const data = await withRole('rol_institucion', async (client) => {
    const antes = await paradasDeVia(client, key);

    const actualizacion = await client.query(
      `UPDATE via
          SET estado_operativo = $4
        WHERE nombre_via       = $1
          AND nombre_municipio = $2
          AND nombre_estado    = $3
        RETURNING nombre_via, nombre_municipio, nombre_estado, tipo_via, estado_operativo`,
      [...valoresClave(key), estadoOperativo]
    );

    if (actualizacion.rowCount === 0) {
      throw errorHttp(404, 'La vía solicitada no existe.');
    }

    const despues = await paradasDeVia(client, key);
    const estadoAnterior = new Map(
      antes.map((parada) => [parada.cod_terminal, parada.estado_disponibilidad])
    );

    const cambios = despues
      .filter((parada) => estadoAnterior.get(parada.cod_terminal) !== parada.estado_disponibilidad)
      .map((parada) => ({
        cod_terminal: parada.cod_terminal,
        nombre: parada.nombre,
        estado_anterior: estadoAnterior.get(parada.cod_terminal),
        estado_nuevo: parada.estado_disponibilidad,
      }));

    return { via: actualizacion.rows[0], cambios };
  });

  return res.json({
    message: 'Estado de la vía actualizado correctamente.',
    ...data,
  });
}

// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';

const TIPOS_INCIDENCIA = new Set([
  'restauracion',
  'falla_suministro',
  'manifestacion',
  'derrumbe',
  'otro',
]);

const ESTADOS_INCIDENCIA = new Set(['preliminar', 'activo', 'resuelto', 'rechazado']);
const SEVERIDADES = new Set(['bajo', 'medio', 'critico']);
const DESTINO_TIPOS = new Set(['hito', 'tramo']);

const SORT_COLS = new Set([
  'numero_reporte',
  'fecha_hora_deteccion',
  'fecha_estimada_resolucion',
  'nivel_severidad',
  'estado_reporte',
  'tipo_incidencia',
  'dias_vencida',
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

function parseOptionalBoolean(value) {
  if (value === undefined || value === null || value === '') {
    return { valid: true, value: false };
  }
  if (typeof value === 'boolean') return { valid: true, value };
  const normalizado = String(value).trim().toLowerCase();
  if (normalizado === 'true' || normalizado === '1') return { valid: true, value: true };
  if (normalizado === 'false' || normalizado === '0') return { valid: true, value: false };
  return { valid: false, value: false };
}

function numeroReporte(value) {
  const numero = Number(value);
  if (!Number.isInteger(numero) || numero <= 0) {
    throw errorHttp(400, 'El número de reporte no es válido.');
  }
  return numero;
}

function hoyISO() {
  const hoy = new Date();
  return `${hoy.getFullYear()}-${String(hoy.getMonth() + 1).padStart(2, '0')}-${String(
    hoy.getDate()
  ).padStart(2, '0')}`;
}

function fechaISO(value, campo) {
  const fecha = texto(value);
  if (!fecha || !/^\d{4}-\d{2}-\d{2}$/.test(fecha)) {
    throw errorHttp(400, `El campo ${campo} debe tener formato YYYY-MM-DD.`);
  }
  const [anio, mes, dia] = fecha.split('-').map(Number);
  const comprobacion = new Date(Date.UTC(anio, mes - 1, dia));
  if (
    comprobacion.getUTCFullYear() !== anio ||
    comprobacion.getUTCMonth() !== mes - 1 ||
    comprobacion.getUTCDate() !== dia
  ) {
    throw errorHttp(400, `El campo ${campo} no es una fecha válida.`);
  }
  return fecha;
}

function parsearPayloadIncidencia(body = {}) {
  const descripcion = texto(body.descripcion);
  if (!descripcion) {
    throw errorHttp(400, 'La descripción de la incidencia es obligatoria.');
  }

  const tipo_incidencia = texto(body.tipo_incidencia);
  if (!TIPOS_INCIDENCIA.has(tipo_incidencia)) {
    throw errorHttp(
      400,
      'El tipo debe ser: restauracion, falla_suministro, manifestacion, derrumbe u otro.'
    );
  }

  const nivel_severidad = texto(body.nivel_severidad);
  if (!SEVERIDADES.has(nivel_severidad)) {
    throw errorHttp(400, 'La severidad debe ser: bajo, medio o critico.');
  }

  const fecha_estimada_resolucion = fechaISO(
    body.fecha_estimada_resolucion,
    'fecha_estimada_resolucion'
  );
  if (fecha_estimada_resolucion < hoyISO()) {
    throw errorHttp(400, 'La fecha estimada de resolución no puede estar en el pasado.');
  }

  const destino = body.destino;
  if (!destino || typeof destino !== 'object') {
    throw errorHttp(400, 'Debes indicar el destino de la incidencia (hito o tramo).');
  }

  const tipoDestino = texto(destino.tipo);
  if (!DESTINO_TIPOS.has(tipoDestino)) {
    throw errorHttp(400, 'El tipo de destino debe ser hito o tramo.');
  }

  let hito = null;
  let tramo = null;

  if (tipoDestino === 'hito') {
    hito = {
      nombre_hito: texto(destino.nombre_hito),
      nombre_parroquia: texto(destino.nombre_parroquia),
      nombre_municipio: texto(destino.nombre_municipio),
      nombre_estado: texto(destino.nombre_estado),
    };
    if (!hito.nombre_hito || !hito.nombre_parroquia || !hito.nombre_municipio || !hito.nombre_estado) {
      throw errorHttp(
        400,
        'El hito debe indicar nombre, parroquia, municipio y estado.'
      );
    }
  } else {
    const nroTramo = Number(destino.nro_tramo);
    tramo = {
      nombre_via: texto(destino.nombre_via),
      nombre_municipio: texto(destino.nombre_municipio),
      nombre_estado: texto(destino.nombre_estado),
      nro_tramo: Number.isInteger(nroTramo) && nroTramo >= 1 ? nroTramo : null,
    };
    if (!tramo.nombre_via || !tramo.nombre_municipio || !tramo.nombre_estado || tramo.nro_tramo === null) {
      throw errorHttp(
        400,
        'El tramo debe indicar vía, municipio, estado y un número de tramo válido.'
      );
    }
  }

  return {
    descripcion,
    tipo_incidencia,
    nivel_severidad,
    fecha_estimada_resolucion,
    hito,
    tramo,
  };
}

function traducirErrorIncidencia(err) {
  if (err.status) return err;

  if (err.code === '23503') {
    const traducido = errorHttp(
      400,
      'El destino o la institución asociada no existe en la base de datos.'
    );
    traducido.code = err.code;
    traducido.detail = err.detail;
    return traducido;
  }

  if (err.code === '23505') {
    const traducido = errorHttp(
      409,
      'Ya existe una prórroga con esa fecha para la incidencia.'
    );
    traducido.code = err.code;
    traducido.detail = err.detail;
    return traducido;
  }

  return err;
}

export async function listarIncidencias(req, res) {
  const search = texto(req.query.search);
  const estado = texto(req.query.estado);
  const severidad = texto(req.query.severidad);
  const tipo = texto(req.query.tipo);
  const destinoTipo = texto(req.query.destinoTipo);

  if (estado && !ESTADOS_INCIDENCIA.has(estado)) {
    throw errorHttp(400, 'El filtro estado no es válido.');
  }
  if (severidad && !SEVERIDADES.has(severidad)) {
    throw errorHttp(400, 'El filtro severidad no es válido.');
  }
  if (tipo && !TIPOS_INCIDENCIA.has(tipo)) {
    throw errorHttp(400, 'El filtro tipo no es válido.');
  }
  if (destinoTipo && !DESTINO_TIPOS.has(destinoTipo)) {
    throw errorHttp(400, 'El filtro destinoTipo debe ser hito o tramo.');
  }

  const vencidas = parseOptionalBoolean(req.query.soloVencidas);
  if (!vencidas.valid) {
    throw errorHttp(400, 'El filtro soloVencidas debe ser true o false.');
  }

  const sortSolicitado = texto(req.query.sortCol);
  const sortCol = SORT_COLS.has(sortSolicitado) ? sortSolicitado : 'fecha_hora_deteccion';
  const sortDir = String(req.query.sortDir || 'DESC').toUpperCase() === 'ASC' ? 'ASC' : 'DESC';
  const page = Math.max(1, Number(req.query.page) || 1);
  const pageSize = Math.min(100, Math.max(1, Number(req.query.pageSize) || 10));

  // Un visitante solo puede ver sus propios reportes; la institución ve todos.
  const idCuenta = req.user.tipoMiembro === 'VISITANTE' ? req.user.idCuenta : null;

  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT *
         FROM fn_incidencia_listar_filtrado(
           $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11
         )`,
      [
        search,
        estado,
        severidad,
        tipo,
        destinoTipo,
        idCuenta,
        vencidas.value,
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

export async function obtenerIncidenciaDetalle(req, res) {
  const numero = numeroReporte(req.query.numero_reporte);

  const data = await withRole(req.user.dbRole, async (client) => {
    const incidenciaRes = await client.query(
      `SELECT *
         FROM v_incidencia_panel
        WHERE numero_reporte = $1`,
      [numero]
    );

    if (!incidenciaRes.rows[0]) return null;

    const incidencia = incidenciaRes.rows[0];
    if (req.user.tipoMiembro === 'VISITANTE' && incidencia.id_cuenta_genera !== req.user.idCuenta) {
      return null;
    }

    const prorrogasRes = await client.query(
      `SELECT nueva_fecha_resolucion, justificacion, fecha_registro
         FROM incidencia_prorroga
        WHERE numero_reporte = $1
        ORDER BY fecha_registro ASC`,
      [numero]
    );

    return { incidencia, prorrogas: prorrogasRes.rows };
  });

  if (!data) {
    throw errorHttp(404, 'La incidencia solicitada no existe.');
  }

  return res.json(data);
}

export async function crearIncidencia(req, res) {
  const payload = parsearPayloadIncidencia(req.body);

  const numero_reporte = await withRole(req.user.dbRole, async (client) => {
    try {
      const { rows } = await client.query(
        `SELECT sp_incidencia_reportar(
           $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13
         ) AS numero_reporte`,
        [
          req.user.idCuenta,
          payload.fecha_estimada_resolucion,
          payload.descripcion,
          payload.tipo_incidencia,
          payload.nivel_severidad,
          payload.hito?.nombre_hito || null,
          payload.hito?.nombre_parroquia || null,
          payload.hito?.nombre_municipio || null,
          payload.hito?.nombre_estado || null,
          payload.tramo?.nombre_via || null,
          payload.tramo?.nombre_municipio || null,
          payload.tramo?.nombre_estado || null,
          payload.tramo?.nro_tramo || null,
        ]
      );
      return rows[0].numero_reporte;
    } catch (err) {
      throw traducirErrorIncidencia(err);
    }
  });

  return res.status(201).json({
    message: 'Incidencia reportada correctamente. Queda en estado preliminar.',
    numero_reporte,
  });
}

export async function confirmarIncidencia(req, res) {
  const numero = numeroReporte(req.params.numero);
  const severidad = req.body?.nivel_severidad ? texto(req.body.nivel_severidad) : null;
  if (severidad && !SEVERIDADES.has(severidad)) {
    throw errorHttp(400, 'La severidad debe ser: bajo, medio o critico.');
  }
  if (!req.user.rifInstitucional) {
    throw errorHttp(400, 'La sesión no tiene un RIF institucional asociado.');
  }

  try {
    await withRole('rol_institucion', async (client) => {
      const incidenciaRes = await client.query(
        `SELECT estado_reporte, fecha_estimada_resolucion
           FROM incidencia
          WHERE numero_reporte = $1
          FOR UPDATE`,
        [numero]
      );
      if (!incidenciaRes.rows[0]) {
        throw errorHttp(404, 'La incidencia solicitada no existe.');
      }

      const incidencia = incidenciaRes.rows[0];
      if (incidencia.estado_reporte !== 'preliminar') {
        throw errorHttp(
          409,
          'Solo se pueden confirmar incidencias en estado preliminar.'
        );
      }

      const prorrogaRes = await client.query(
        `SELECT 1
           FROM incidencia_prorroga
          WHERE numero_reporte = $1
            AND nueva_fecha_resolucion >= CURRENT_DATE
          LIMIT 1`,
        [numero]
      );
      if (incidencia.fecha_estimada_resolucion < hoyISO() && prorrogaRes.rowCount === 0) {
        throw errorHttp(
          400,
          'La incidencia tiene la fecha estimada vencida y no tiene una prórroga vigente. Registra una prórroga antes de confirmarla.'
        );
      }

      await client.query('SELECT sp_incidencia_confirmar($1, $2, $3)', [
        numero,
        req.user.rifInstitucional,
        severidad,
      ]);
    });
  } catch (err) {
    throw traducirErrorIncidencia(err);
  }

  return res.json({ message: 'Incidencia confirmada correctamente.' });
}

export async function registrarProrroga(req, res) {
  const numero = numeroReporte(req.params.numero);
  const nuevaFecha = fechaISO(req.body?.nueva_fecha_resolucion, 'nueva_fecha_resolucion');
  const justificacion = texto(req.body?.justificacion);
  if (!justificacion) {
    throw errorHttp(400, 'La justificación de la prórroga es obligatoria.');
  }

  try {
    await withRole('rol_institucion', async (client) => {
      const incidenciaRes = await client.query(
        `SELECT estado_reporte, fecha_estimada_resolucion
           FROM incidencia
          WHERE numero_reporte = $1
          FOR UPDATE`,
        [numero]
      );
      if (!incidenciaRes.rows[0]) {
        throw errorHttp(404, 'La incidencia solicitada no existe.');
      }

      const incidencia = incidenciaRes.rows[0];
      if (!['preliminar', 'activo'].includes(incidencia.estado_reporte)) {
        throw errorHttp(
          409,
          'Solo se puede prorrogar una incidencia en estado preliminar o activo.'
        );
      }

      const ultimaRes = await client.query(
        `SELECT MAX(nueva_fecha_resolucion) AS ultima
           FROM incidencia_prorroga
          WHERE numero_reporte = $1`,
        [numero]
      );
      const ultima = ultimaRes.rows[0]?.ultima;
      const limite =
        ultima && ultima > incidencia.fecha_estimada_resolucion
          ? ultima
          : incidencia.fecha_estimada_resolucion;

      if (nuevaFecha <= limite) {
        throw errorHttp(
          400,
          `La nueva fecha de resolución debe ser posterior a ${limite}.`
        );
      }

      await client.query('SELECT sp_incidencia_prorroga_registrar($1, $2, $3)', [
        numero,
        nuevaFecha,
        justificacion,
      ]);
    });
  } catch (err) {
    throw traducirErrorIncidencia(err);
  }

  return res.json({ message: 'Prórroga registrada correctamente.' });
}

export async function rechazarIncidencia(req, res) {
  const numero = numeroReporte(req.params.numero);
  if (!req.user.rifInstitucional) {
    throw errorHttp(400, 'La sesión no tiene un RIF institucional asociado.');
  }

  try {
    await withRole('rol_institucion', async (client) => {
      const incidenciaRes = await client.query(
        `SELECT estado_reporte
           FROM incidencia
          WHERE numero_reporte = $1
          FOR UPDATE`,
        [numero]
      );
      if (!incidenciaRes.rows[0]) {
        throw errorHttp(404, 'La incidencia solicitada no existe.');
      }
      if (incidenciaRes.rows[0].estado_reporte !== 'preliminar') {
        throw errorHttp(
          409,
          'Solo se pueden rechazar incidencias en estado preliminar.'
        );
      }

      await client.query('SELECT sp_incidencia_rechazar($1, $2)', [
        numero,
        req.user.rifInstitucional,
      ]);
    });
  } catch (err) {
    throw traducirErrorIncidencia(err);
  }

  return res.json({ message: 'Incidencia rechazada correctamente.' });
}

export async function cerrarIncidencia(req, res) {
  const numero = numeroReporte(req.params.numero);
  if (!req.user.rifInstitucional) {
    throw errorHttp(400, 'La sesión no tiene un RIF institucional asociado.');
  }

  try {
    await withRole('rol_institucion', async (client) => {
      const incidenciaRes = await client.query(
        `SELECT estado_reporte
           FROM incidencia
          WHERE numero_reporte = $1
          FOR UPDATE`,
        [numero]
      );
      if (!incidenciaRes.rows[0]) {
        throw errorHttp(404, 'La incidencia solicitada no existe.');
      }
      if (incidenciaRes.rows[0].estado_reporte !== 'activo') {
        throw errorHttp(409, 'Solo se pueden cerrar incidencias en estado activo.');
      }

      await client.query('SELECT sp_incidencia_cerrar($1, $2)', [
        numero,
        req.user.rifInstitucional,
      ]);
    });
  } catch (err) {
    throw traducirErrorIncidencia(err);
  }

  return res.json({ message: 'Incidencia cerrada correctamente.' });
}

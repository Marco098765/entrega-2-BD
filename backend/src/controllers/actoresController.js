// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';

export async function listarVisitantes(req, res) {
  const search = req.query.search ? String(req.query.search).trim() : null;
  const sortCol = req.query.sortCol ? String(req.query.sortCol) : 'apellidos';
  const sortDir = req.query.sortDir ? String(req.query.sortDir) : 'ASC';
  const page = Math.max(1, Number(req.query.page) || 1);
  const pageSize = Math.min(100, Math.max(1, Number(req.query.pageSize) || 10));

  // No se filtra aquí por tipoMiembro: PostgreSQL valida directamente con rol_visitante vs rol_institucion
  const rows = await withRole(req.user.dbRole, async (client) => {
    const result = await client.query(
      'SELECT * FROM fn_visitante_listar($1, $2, $3, $4, $5)',
      [search || null, sortCol, sortDir, page, pageSize]
    );
    return result.rows;
  });

  const total = rows.length > 0 ? Number(rows[0].total) : 0;
  return res.json({ rows, total, page, pageSize });
}

export async function actualizarMiPerfilVisitante(req, res) {
  const {
    nombres,
    apellidos,
    pais_origen,
    idioma_nativo,
    telefono_emergencia,
    grupo_sanguineo,
  } = req.body || {};

  if (!req.user.tipoDocumento || !req.user.numeroDocumento) {
    return res.status(400).json({ error: 'Sesión sin documento de visitante asociado.' });
  }

  await withRole('rol_visitante', async (client) => {
    await client.query(
      'SELECT sp_visitante_actualizar($1, $2, $3, $4, $5, $6, $7, $8)',
      [
        req.user.tipoDocumento,
        req.user.numeroDocumento,
        String(nombres || '').trim(),
        String(apellidos || '').trim(),
        String(pais_origen || '').trim(),
        String(idioma_nativo || '').trim(),
        String(telefono_emergencia || '').trim(),
        grupo_sanguineo,
      ]
    );
  });

  return res.json({ message: 'Perfil de visitante actualizado correctamente.' });
}

export async function agregarMiAccesibilidad(req, res) {
  const necesidad = req.body?.necesidad ? String(req.body.necesidad).trim() : '';
  if (!necesidad) {
    return res.status(400).json({ error: 'Debes indicar la necesidad de accesibilidad.' });
  }

  await withRole('rol_visitante', async (client) => {
    await client.query('SELECT sp_visitante_accesibilidad_agregar($1, $2, $3)', [
      req.user.tipoDocumento,
      req.user.numeroDocumento,
      necesidad,
    ]);
  });

  return res.status(201).json({ message: 'Especificación de accesibilidad agregada.' });
}

export async function eliminarMiAccesibilidad(req, res) {
  const necesidad = String(req.body?.necesidad || req.query?.necesidad || '').trim();
  if (!necesidad) {
    return res.status(400).json({ error: 'Debes indicar la necesidad a eliminar.' });
  }

  await withRole('rol_visitante', async (client) => {
    await client.query('SELECT sp_visitante_accesibilidad_eliminar($1, $2, $3)', [
      req.user.tipoDocumento,
      req.user.numeroDocumento,
      necesidad,
    ]);
  });

  return res.json({ message: 'Especificación de accesibilidad eliminada.' });
}

export async function listarInstituciones(req, res) {
  const search = req.query.search ? String(req.query.search).trim() : null;
  const nivel = req.query.nivel ? String(req.query.nivel).trim() : null;
  const sortCol = req.query.sortCol ? String(req.query.sortCol) : 'denominacion_oficial';
  const sortDir = req.query.sortDir ? String(req.query.sortDir) : 'ASC';
  const page = Math.max(1, Number(req.query.page) || 1);
  const pageSize = Math.min(100, Math.max(1, Number(req.query.pageSize) || 10));

  const rows = await withRole(req.user.dbRole, async (client) => {
    const result = await client.query(
      'SELECT * FROM fn_institucion_listar($1, $2, $3, $4, $5, $6)',
      [search || null, nivel || null, sortCol, sortDir, page, pageSize]
    );
    return result.rows;
  });

  const total = rows.length > 0 ? Number(rows[0].total) : 0;
  return res.json({ rows, total, page, pageSize });
}

export async function actualizarMiInstitucion(req, res) {
  const {
    denominacion_oficial,
    nivel_territorial,
    funcionario_enlace,
    decreto_adscripcion,
  } = req.body || {};

  if (!req.user.rifInstitucional) {
    return res.status(400).json({ error: 'Sesión sin RIF institucional asociado.' });
  }

  await withRole('rol_institucion', async (client) => {
    await client.query('SELECT sp_institucion_actualizar($1, $2, $3, $4, $5)', [
      req.user.rifInstitucional,
      String(denominacion_oficial || '').trim(),
      nivel_territorial,
      String(funcionario_enlace || '').trim(),
      String(decreto_adscripcion || '').trim(),
    ]);
  });

  return res.json({ message: 'Ficha institucional actualizada correctamente.' });
}

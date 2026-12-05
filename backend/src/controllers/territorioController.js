// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';

function texto(value) {
  if (value === undefined || value === null) return null;
  const normalizado = String(value).trim();
  return normalizado === '' ? null : normalizado;
}

export async function listarEstados(req, res) {
  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      'SELECT nombre_estado FROM estado ORDER BY nombre_estado ASC'
    );
    return rows;
  });

  return res.json({ rows });
}

export async function listarMunicipios(req, res) {
  const estado = texto(req.query.estado);
  if (!estado) {
    return res.status(400).json({ error: 'Debes indicar el estado para listar sus municipios.' });
  }

  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT nombre_municipio, nombre_estado
         FROM municipio
        WHERE nombre_estado = $1
        ORDER BY nombre_municipio ASC`,
      [estado]
    );
    return rows;
  });

  return res.json({ rows });
}

export async function listarParroquias(req, res) {
  const estado = texto(req.query.estado);
  const municipio = texto(req.query.municipio);

  if (!estado || !municipio) {
    return res
      .status(400)
      .json({ error: 'Debes indicar el estado y el municipio para listar sus parroquias.' });
  }

  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT nombre_parroquia, nombre_municipio, nombre_estado
         FROM parroquia
        WHERE nombre_estado = $1
          AND nombre_municipio = $2
        ORDER BY nombre_parroquia ASC`,
      [estado, municipio]
    );
    return rows;
  });

  return res.json({ rows });
}

export async function listarCategorias(req, res) {
  const rows = await withRole(req.user.dbRole, async (client) => {
    const { rows } = await client.query(
      `SELECT nombre_categoria, descripcion
         FROM categoria_hito
        ORDER BY nombre_categoria ASC`
    );
    return rows;
  });

  return res.json({ rows });
}

// Autor: Azael Charco (Grupo 7 — RutasVenezuela)
import { withRole } from '../config/db.js';
import { ROLE_BY_TIPO, signToken } from '../utils/authToken.js';

export async function login(req, res) {
  const { identificador, contrasena } = req.body || {};

  if (!identificador || !contrasena) {
    return res.status(400).json({ error: 'Debes ingresar identificador y contraseña.' });
  }

  let authRow;
  try {
    authRow = await withRole('rol_auth', async (client) => {
      const { rows } = await client.query(
        'SELECT id_cuenta, tipo_miembro, nombre_visible FROM sp_autenticar($1, $2)',
        [String(identificador).trim(), String(contrasena)]
      );
      return rows[0];
    });
  } catch (err) {
    if (err.code === 'P0001' && /credenciales inválidas/i.test(err.message)) {
      return res.status(401).json({ error: 'Identificador o contraseña incorrectos.' });
    }
    throw err;
  }

  const dbRole = ROLE_BY_TIPO[authRow.tipo_miembro];
  if (!dbRole) {
    return res.status(403).json({ error: `Tipo de cuenta no soportado: ${authRow.tipo_miembro}` });
  }

  const tokenPayload = {
    idCuenta: authRow.id_cuenta,
    tipoMiembro: authRow.tipo_miembro,
    dbRole,
    nombreVisible: authRow.nombre_visible,
  };

  if (authRow.tipo_miembro === 'VISITANTE') {
    const visitante = await withRole(dbRole, async (client) => {
      const { rows } = await client.query(
        `SELECT tipo_documento, numero_documento
         FROM visitante
         WHERE id_cuenta = $1`,
        [authRow.id_cuenta]
      );
      return rows[0];
    });
    if (visitante) {
      tokenPayload.tipoDocumento = visitante.tipo_documento;
      tokenPayload.numeroDocumento = visitante.numero_documento;
    }
  } else if (authRow.tipo_miembro === 'INSTITUCION') {
    const institucion = await withRole(dbRole, async (client) => {
      const { rows } = await client.query(
        `SELECT rif_institucional, nivel_territorial
         FROM institucion
         WHERE id_cuenta = $1`,
        [authRow.id_cuenta]
      );
      return rows[0];
    });
    if (institucion) {
      tokenPayload.rifInstitucional = institucion.rif_institucional;
      tokenPayload.nivelTerritorial = institucion.nivel_territorial;
    }
  }

  const token = signToken(tokenPayload);
  return res.json({ token, user: tokenPayload });
}

export async function registerVisitante(req, res) {
  const {
    tipo_documento,
    numero_documento,
    nombres,
    apellidos,
    pais_origen,
    idioma_nativo,
    telefono_emergencia,
    grupo_sanguineo,
    contrasena,
  } = req.body || {};

  const required = [
    tipo_documento,
    numero_documento,
    nombres,
    apellidos,
    pais_origen,
    idioma_nativo,
    telefono_emergencia,
    grupo_sanguineo,
    contrasena,
  ];
  if (required.some((v) => !v || String(v).trim() === '')) {
    return res.status(400).json({ error: 'Todos los campos del visitante son obligatorios.' });
  }
  if (String(contrasena).length < 8) {
    return res.status(400).json({ error: 'La contraseña debe tener al menos 8 caracteres.' });
  }

  const idCuenta = await withRole('rol_auth', async (client) => {
    const { rows } = await client.query(
      `SELECT sp_visitante_registrar($1, $2, $3, $4, $5, $6, $7, $8, $9) AS id_cuenta`,
      [
        tipo_documento,
        String(numero_documento).trim(),
        String(nombres).trim(),
        String(apellidos).trim(),
        String(pais_origen).trim(),
        String(idioma_nativo).trim(),
        String(telefono_emergencia).trim(),
        grupo_sanguineo,
        contrasena,
      ]
    );
    return rows[0].id_cuenta;
  });

  return res.status(201).json({
    id_cuenta: idCuenta,
    message: 'Visitante registrado correctamente. Ya puedes iniciar sesión.',
  });
}

export async function registerInstitucion(req, res) {
  const {
    rif_institucional,
    denominacion_oficial,
    nivel_territorial,
    funcionario_enlace,
    decreto_adscripcion,
    contrasena,
  } = req.body || {};

  const required = [
    rif_institucional,
    denominacion_oficial,
    nivel_territorial,
    funcionario_enlace,
    decreto_adscripcion,
    contrasena,
  ];
  if (required.some((v) => !v || String(v).trim() === '')) {
    return res.status(400).json({ error: 'Todos los campos de la institución son obligatorios.' });
  }
  if (String(contrasena).length < 8) {
    return res.status(400).json({ error: 'La contraseña debe tener al menos 8 caracteres.' });
  }

  const idCuenta = await withRole('rol_auth', async (client) => {
    const { rows } = await client.query(
      `SELECT sp_institucion_registrar($1, $2, $3, $4, $5, $6) AS id_cuenta`,
      [
        String(rif_institucional).trim(),
        String(denominacion_oficial).trim(),
        nivel_territorial,
        String(funcionario_enlace).trim(),
        String(decreto_adscripcion).trim(),
        contrasena,
      ]
    );
    return rows[0].id_cuenta;
  });

  return res.status(201).json({
    id_cuenta: idCuenta,
    message: 'Institución registrada correctamente. Ya puedes iniciar sesión.',
  });
}

export async function changePassword(req, res) {
  const { contrasena_actual, contrasena_nueva } = req.body || {};
  if (!contrasena_actual || !contrasena_nueva) {
    return res.status(400).json({ error: 'Debes indicar la contraseña actual y la nueva.' });
  }

  await withRole(req.user.dbRole, async (client) => {
    await client.query('SELECT sp_cambiar_contrasena($1, $2, $3)', [
      req.user.idCuenta,
      contrasena_actual,
      contrasena_nueva,
    ]);
  });

  return res.json({ message: 'Contraseña actualizada correctamente.' });
}

export async function me(req, res) {
  const data = await withRole(req.user.dbRole, async (client) => {
    const roleInfoRes = await client.query(
      'SELECT current_user AS db_user, current_role AS active_role'
    );
    const roleInfo = roleInfoRes.rows[0];

    let perfil = null;
    let accesibilidades = [];

    if (req.user.tipoMiembro === 'VISITANTE') {
      const pRes = await client.query(
        `SELECT tipo_documento, numero_documento, nombres, apellidos,
                pais_origen, idioma_nativo, telefono_emergencia,
                grupo_sanguineo, puntos_experiencia, id_cuenta
         FROM visitante
         WHERE id_cuenta = $1`,
        [req.user.idCuenta]
      );
      perfil = pRes.rows[0] || null;
      if (perfil) {
        const aRes = await client.query(
          `SELECT necesidad_accesibilidad
           FROM visitante_accesibilidad
           WHERE tipo_documento = $1 AND numero_documento = $2
           ORDER BY necesidad_accesibilidad ASC`,
          [perfil.tipo_documento, perfil.numero_documento]
        );
        accesibilidades = aRes.rows.map((r) => r.necesidad_accesibilidad);
      }
    } else if (req.user.tipoMiembro === 'INSTITUCION') {
      const iRes = await client.query(
        `SELECT rif_institucional, denominacion_oficial, nivel_territorial,
                funcionario_enlace, decreto_adscripcion, id_cuenta
         FROM institucion
         WHERE id_cuenta = $1`,
        [req.user.idCuenta]
      );
      perfil = iRes.rows[0] || null;
    }

    return {
      user: req.user,
      db_user: roleInfo.db_user,
      active_role: roleInfo.active_role,
      perfil,
      accesibilidades,
    };
  });

  return res.json(data);
}

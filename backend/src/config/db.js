import pg from 'pg';

const { Pool } = pg;

// Mantener DATE, TIMESTAMP e INTERVAL como texto para evitar desfases de zona
// horaria y objetos no serializables (PostgresInterval) en las respuestas JSON.
pg.types.setTypeParser(1082, (value) => value); // DATE
pg.types.setTypeParser(1114, (value) => value); // TIMESTAMP WITHOUT TIME ZONE
pg.types.setTypeParser(1186, (value) => value); // INTERVAL

const ALLOWED_DB_ROLES = new Set([
  'rol_auth',
  'rol_visitante',
  'rol_institucion',
  'rol_guia',
  'rol_comercio',
  'rol_admin_bd',
]);

export const pool = new Pool({
  host: process.env.DB_HOST || 'localhost',
  port: Number(process.env.DB_PORT) || 5432,
  database: process.env.DB_NAME || 'rutas_venezuela',
  user: process.env.DB_APP_USER || process.env.DB_USER || 'postgres',
  password: process.env.DB_APP_PASSWORD || process.env.DB_PASSWORD || '',
});

pool.on('error', (err) => {
  console.error('Error inesperado en el pool de PostgreSQL:', err.message);
});

export async function checkDatabaseConnection() {
  const result = await pool.query(
    'SELECT NOW() AS server_time, current_database() AS database, current_user AS db_user'
  );
  return result.rows[0];
}

/**
 * Ejecuta una operación transaccional bajo un rol de negocio real de PostgreSQL
 * usando SET LOCAL ROLE sobre la cuenta NOINHERIT usr_app_backend.
 */
export async function withRole(dbRole, callback) {
  if (!ALLOWED_DB_ROLES.has(dbRole)) {
    const err = new Error(`Rol de base de datos no permitido: ${dbRole}`);
    err.status = 403;
    throw err;
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    await client.query(`SET LOCAL ROLE ${dbRole}`);
    const result = await callback(client);
    await client.query('COMMIT');
    return result;
  } catch (err) {
    try {
      await client.query('ROLLBACK');
    } catch {
      // Ignorar fallo secundario en rollback si la conexión ya se cerró
    }
    throw err;
  } finally {
    client.release();
  }
}

const PG_ERROR_MAP = {
  '23505': { status: 409, error: 'Conflicto: el registro ya existe (restricción UNIQUE).' },
  '23503': { status: 400, error: 'Referencia inválida: la clave foránea no existe o está en uso.' },
  '23502': { status: 400, error: 'Falta un campo obligatorio (restricción NOT NULL).' },
  '23514': { status: 400, error: 'Valor inválido: se incumplió una restricción CHECK.' },
  '22P02': { status: 400, error: 'Formato de dato inválido para PostgreSQL.' },
  '42501': { status: 403, error: 'Permisos insuficientes en la base de datos para esta operación.' },
  'P0001': { status: 400, error: 'Regla de negocio incumplida en la base de datos.' },
};

export function notFoundHandler(req, res) {
  res.status(404).json({
    error: `Ruta no encontrada: ${req.method} ${req.originalUrl}`,
  });
}

export function errorHandler(err, req, res, next) {
  if (res.headersSent) {
    return next(err);
  }

  if (err.code && PG_ERROR_MAP[err.code]) {
    const mapped = PG_ERROR_MAP[err.code];
    return res.status(mapped.status).json({
      error: err.code === 'P0001' ? err.message : mapped.error,
      code: err.code,
      detail: err.detail || undefined,
    });
  }

  const status = err.status || err.statusCode || 500;
  console.error('[Error]', err);

  return res.status(status).json({
    error: status >= 500 ? 'Error interno del servidor' : err.message,
  });
}

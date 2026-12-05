import { verifyToken } from '../utils/authToken.js';

export function requireAuth(req, res, next) {
  const header = req.headers.authorization || '';
  if (!header.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Debes iniciar sesión para continuar.' });
  }

  const token = header.slice(7).trim();
  try {
    req.user = verifyToken(token);
    return next();
  } catch (err) {
    return res.status(err.status || 401).json({ error: err.message });
  }
}

export function requireActorType(...allowedTypes) {
  return (req, res, next) => {
    if (!req.user || !allowedTypes.includes(req.user.tipoMiembro)) {
      return res.status(403).json({
        error: `Acceso denegado: esta operación requiere rol ${allowedTypes.join(' o ')}.`,
      });
    }
    return next();
  };
}

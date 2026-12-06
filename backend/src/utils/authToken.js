import { createHmac, timingSafeEqual } from 'node:crypto';

export const ROLE_BY_TIPO = {
  VISITANTE: 'rol_visitante',
  INSTITUCION: 'rol_institucion',
  GUIA: 'rol_guia',
  COMERCIO: 'rol_comercio',
};

function getAuthSecret() {
  return process.env.AUTH_SECRET || 'rutas_venezuela_dev_secret';
}

function toBase64Url(value) {
  return Buffer.from(JSON.stringify(value), 'utf8').toString('base64url');
}

export function signToken(payload, expiresInSeconds = 28800) {
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: 'HS256', typ: 'JWT' };
  const body = {
    ...payload,
    iat: now,
    exp: now + expiresInSeconds,
  };

  const unsigned = `${toBase64Url(header)}.${toBase64Url(body)}`;
  const signature = createHmac('sha256', getAuthSecret())
    .update(unsigned)
    .digest('base64url');

  return `${unsigned}.${signature}`;
}

export function verifyToken(token) {
  if (!token || typeof token !== 'string') {
    const err = new Error('Token de autenticación requerido');
    err.status = 401;
    throw err;
  }

  const parts = token.split('.');
  if (parts.length !== 3) {
    const err = new Error('Token de autenticación inválido');
    err.status = 401;
    throw err;
  }

  const [headerB64, bodyB64, sigB64] = parts;
  const unsigned = `${headerB64}.${bodyB64}`;
  const expectedSig = createHmac('sha256', getAuthSecret())
    .update(unsigned)
    .digest('base64url');

  const sigBuf = Buffer.from(sigB64, 'utf8');
  const expectedBuf = Buffer.from(expectedSig, 'utf8');

  if (sigBuf.length !== expectedBuf.length || !timingSafeEqual(sigBuf, expectedBuf)) {
    const err = new Error('Firma de token inválida');
    err.status = 401;
    throw err;
  }

  let payload;
  try {
    payload = JSON.parse(Buffer.from(bodyB64, 'base64url').toString('utf8'));
  } catch {
    const err = new Error('Carga útil del token corrupta');
    err.status = 401;
    throw err;
  }

  const now = Math.floor(Date.now() / 1000);
  if (!payload.exp || payload.exp < now) {
    const err = new Error('La sesión ha expirado. Inicia sesión nuevamente.');
    err.status = 401;
    throw err;
  }

  return payload;
}

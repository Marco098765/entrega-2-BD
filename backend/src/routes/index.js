import { Router } from 'express';
import { checkDatabaseConnection } from '../config/db.js';

const router = Router();

router.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    service: 'rutas-venezuela-backend',
    timestamp: new Date().toISOString(),
  });
});

router.get('/health/db', async (req, res) => {
  try {
    const info = await checkDatabaseConnection();
    res.json({
      status: 'ok',
      database: info.database,
      serverTime: info.server_time,
    });
  } catch (err) {
    res.status(503).json({
      status: 'error',
      message: 'No se pudo conectar con PostgreSQL. Revisa las variables en backend/.env.',
      detail: err.message,
    });
  }
});

export default router;

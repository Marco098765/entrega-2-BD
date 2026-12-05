import { Router } from 'express';
import { checkDatabaseConnection } from '../config/db.js';
import authRoutes from './authRoutes.js';
import actoresRoutes from './actoresRoutes.js';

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
      db_user: info.db_user,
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

router.use('/auth', authRoutes);
router.use('/', actoresRoutes);

export default router;

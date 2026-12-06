import { Router } from 'express';
import { checkDatabaseConnection } from '../config/db.js';
import authRoutes from './authRoutes.js';
import actoresRoutes from './actoresRoutes.js';
import territorioRoutes from './territorioRoutes.js';
import hitosRoutes from './hitosRoutes.js';
import paradasRoutes from './paradasRoutes.js';
import viasRoutes from './viasRoutes.js';
import incidenciasRoutes from './incidenciasRoutes.js';
import reportesRoutes from './reportesRoutes.js';
import anclajesRoutes from './anclajesRoutes.js';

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
router.use('/territorio', territorioRoutes);
router.use('/hitos', hitosRoutes);
router.use('/paradas', paradasRoutes);
router.use('/vias', viasRoutes);
router.use('/incidencias', incidenciasRoutes);
router.use('/reportes', reportesRoutes);
router.use('/anclajes-ra', anclajesRoutes);
router.use('/', actoresRoutes);

export default router;

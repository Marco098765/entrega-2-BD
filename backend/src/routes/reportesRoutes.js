import { Router } from 'express';
import { reporteIncidencias } from '../controllers/reportesController.js';
import { requireAuth, requireActorType } from '../middlewares/authMiddleware.js';

const router = Router();

router.use(requireAuth);
router.use(requireActorType('INSTITUCION'));

router.get('/incidencias', reporteIncidencias);

export default router;

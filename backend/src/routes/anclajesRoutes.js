import { Router } from 'express';
import {
  listarAnclajes,
  listarCercanos,
  crearAnclaje,
  actualizarAnclaje,
  eliminarAnclaje,
} from '../controllers/anclajesController.js';
import { requireAuth, requireActorType } from '../middlewares/authMiddleware.js';

const router = Router();

router.use(requireAuth);

router.get('/cercanos', listarCercanos);
router.get('/', listarAnclajes);

router.post('/', requireActorType('INSTITUCION'), crearAnclaje);
router.put('/', requireActorType('INSTITUCION'), actualizarAnclaje);
router.delete('/', requireActorType('INSTITUCION'), eliminarAnclaje);

export default router;

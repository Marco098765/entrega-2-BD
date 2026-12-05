import { Router } from 'express';
import {
  listarHitos,
  obtenerHitoDetalle,
  crearHito,
  actualizarHito,
  eliminarHito,
} from '../controllers/hitosController.js';
import { requireAuth, requireActorType } from '../middlewares/authMiddleware.js';

const router = Router();

router.use(requireAuth);

router.get('/', listarHitos);
router.get('/detalle', obtenerHitoDetalle);

router.post('/', requireActorType('INSTITUCION'), crearHito);
router.put('/', requireActorType('INSTITUCION'), actualizarHito);
router.delete('/', requireActorType('INSTITUCION'), eliminarHito);

export default router;

import { Router } from 'express';
import {
  listarParadas,
  obtenerParadaDetalle,
  crearParada,
  actualizarParada,
  eliminarParada,
} from '../controllers/paradasController.js';
import { requireAuth, requireActorType } from '../middlewares/authMiddleware.js';

const router = Router();

router.use(requireAuth);

router.get('/', listarParadas);
router.get('/detalle', obtenerParadaDetalle);

router.post('/', requireActorType('INSTITUCION'), crearParada);
router.put('/', requireActorType('INSTITUCION'), actualizarParada);
router.delete('/', requireActorType('INSTITUCION'), eliminarParada);

export default router;

import { Router } from 'express';
import {
  listarVias,
  listarCatalogoVias,
  obtenerViaDetalle,
  cambiarEstadoVia,
} from '../controllers/viasController.js';
import { requireAuth, requireActorType } from '../middlewares/authMiddleware.js';

const router = Router();

router.use(requireAuth);

router.get('/', listarVias);
router.get('/catalogo', listarCatalogoVias);
router.get('/detalle', obtenerViaDetalle);

router.put('/estado', requireActorType('INSTITUCION'), cambiarEstadoVia);

export default router;

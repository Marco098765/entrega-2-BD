import { Router } from 'express';
import {
  listarIncidencias,
  obtenerIncidenciaDetalle,
  crearIncidencia,
  confirmarIncidencia,
  registrarProrroga,
  rechazarIncidencia,
  cerrarIncidencia,
} from '../controllers/incidenciasController.js';
import { requireAuth, requireActorType } from '../middlewares/authMiddleware.js';

const router = Router();

router.use(requireAuth);
router.use(requireActorType('VISITANTE', 'INSTITUCION'));

router.get('/', listarIncidencias);
router.get('/detalle', obtenerIncidenciaDetalle);
router.post('/', crearIncidencia);

router.post('/:numero/confirmar', requireActorType('INSTITUCION'), confirmarIncidencia);
router.post('/:numero/prorroga', requireActorType('INSTITUCION'), registrarProrroga);
router.post('/:numero/rechazar', requireActorType('INSTITUCION'), rechazarIncidencia);
router.post('/:numero/cerrar', requireActorType('INSTITUCION'), cerrarIncidencia);

export default router;

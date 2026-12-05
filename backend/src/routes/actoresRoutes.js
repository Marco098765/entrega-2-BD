import { Router } from 'express';
import {
  listarVisitantes,
  actualizarMiPerfilVisitante,
  agregarMiAccesibilidad,
  eliminarMiAccesibilidad,
  listarInstituciones,
  actualizarMiInstitucion,
} from '../controllers/actoresController.js';
import { requireAuth, requireActorType } from '../middlewares/authMiddleware.js';

const router = Router();

router.get('/visitantes', requireAuth, listarVisitantes);
router.put('/visitantes/me', requireAuth, requireActorType('VISITANTE'), actualizarMiPerfilVisitante);
router.post('/visitantes/me/accesibilidad', requireAuth, requireActorType('VISITANTE'), agregarMiAccesibilidad);
router.delete('/visitantes/me/accesibilidad', requireAuth, requireActorType('VISITANTE'), eliminarMiAccesibilidad);

router.get('/instituciones', requireAuth, listarInstituciones);
router.put('/instituciones/me', requireAuth, requireActorType('INSTITUCION'), actualizarMiInstitucion);

export default router;

import { Router } from 'express';
import {
  listarEstados,
  listarMunicipios,
  listarParroquias,
  listarCategorias,
} from '../controllers/territorioController.js';
import { requireAuth } from '../middlewares/authMiddleware.js';

const router = Router();

router.use(requireAuth);

router.get('/estados', listarEstados);
router.get('/municipios', listarMunicipios);
router.get('/parroquias', listarParroquias);
router.get('/categorias', listarCategorias);

export default router;

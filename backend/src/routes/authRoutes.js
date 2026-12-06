import { Router } from 'express';
import {
  login,
  registerVisitante,
  registerInstitucion,
  changePassword,
  me,
} from '../controllers/authController.js';
import { requireAuth } from '../middlewares/authMiddleware.js';

const router = Router();

router.post('/login', login);
router.post('/register/visitante', registerVisitante);
router.post('/register/institucion', registerInstitucion);
router.get('/me', requireAuth, me);
router.post('/change-password', requireAuth, changePassword);

export default router;

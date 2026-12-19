import { Router } from 'express';
import {
  getMe,
  login,
  logout,
  logoutAllSessions,
  register,
} from '../controllers/authController.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();

router.post('/register', register);
router.post('/login', login);
router.post('/logout', requireAuth, logout);
router.post('/logout-all', requireAuth, logoutAllSessions);
router.get('/me', requireAuth, getMe);

export default router;

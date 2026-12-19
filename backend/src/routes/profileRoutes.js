import { Router } from 'express';
import {
  changePassword,
  getProfile,
  updateProfile,
} from '../controllers/profileController.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();

router.use(requireAuth);

router.get('/', getProfile);
router.put('/', updateProfile);
router.patch('/', updateProfile);
router.put('/password', changePassword);
router.patch('/password', changePassword);

export default router;

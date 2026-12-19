import { Router } from 'express';
import {
  clearCompletedTasks,
  createTask,
  deleteTask,
  exportTasks,
  getTaskById,
  getTaskStats,
  listTasks,
  toggleSubtask,
  toggleTaskStatus,
  updateTask,
} from '../controllers/taskController.js';
import { requireAuth } from '../middleware/auth.js';

const router = Router();

// Every task operation requires a valid authenticated user; no shared/admin endpoints exist.
router.use(requireAuth);

router.get('/stats', getTaskStats);
router.get('/export', exportTasks);
router.delete('/completed', clearCompletedTasks);

router.get('/', listTasks);
router.post('/', createTask);
router.get('/:id', getTaskById);
router.put('/:id', updateTask);
router.patch('/:id', updateTask);
router.patch('/:id/toggle', toggleTaskStatus);
router.patch('/:id/subtasks/:subtaskId/toggle', toggleSubtask);
router.delete('/:id', deleteTask);

export default router;

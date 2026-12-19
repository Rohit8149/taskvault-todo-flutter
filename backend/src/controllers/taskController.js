import { Task, TASK_PRIORITIES, TASK_STATUSES } from '../models/Task.js';
import {
  HttpError,
  assertObjectId,
  asyncHandler,
  escapeRegex,
  normalizeSubtasks,
  parseDueDate,
} from '../middleware/validate.js';

const PRIORITY_RANK = { high: 0, medium: 1, low: 2 };

/**
 * Computes start/end of the current UTC day for consistent overview counts.
 */
function getDayBounds(now = new Date()) {
  const startOfDay = new Date(now);
  startOfDay.setHours(0, 0, 0, 0);
  const endOfDay = new Date(now);
  endOfDay.setHours(23, 59, 59, 999);
  return { now, startOfDay, endOfDay };
}

/**
 * Aggregates personal overview counts and category list strictly for req.userId.
 */
async function buildOverviewSummary(userId) {
  const { now, startOfDay, endOfDay } = getDayBounds();

  const [tasks, categories] = await Promise.all([
    Task.find({ userId }).select('status dueDate priority completedAt').lean(),
    Task.distinct('category', { userId }),
  ]);

  let pending = 0;
  let completed = 0;
  let overdue = 0;
  let upcoming = 0;
  let dueToday = 0;
  let completedToday = 0;
  let highPriorityPending = 0;

  for (const t of tasks) {
    if (t.status === 'completed') {
      completed += 1;
      if (t.completedAt && t.completedAt >= startOfDay && t.completedAt <= endOfDay) {
        completedToday += 1;
      }
      continue;
    }

    pending += 1;
    if (t.priority === 'high') {
      highPriorityPending += 1;
    }
    if (t.dueDate) {
      const due = new Date(t.dueDate);
      if (due < now) {
        overdue += 1;
      } else {
        upcoming += 1;
      }
      if (due >= startOfDay && due <= endOfDay) {
        dueToday += 1;
      }
    }
  }

  const total = tasks.length;
  const completionRate = total > 0 ? Math.round((completed / total) * 100) : 0;

  return {
    counts: {
      total,
      pending,
      completed,
      overdue,
      upcoming,
      dueToday,
      completedToday,
      highPriorityPending,
      completionRate,
    },
    categories: categories.filter(Boolean).sort((a, b) => a.localeCompare(b)),
  };
}

/**
 * Sorts personal tasks cleanly with pinned items prioritized and predictable tie-breaking.
 */
function sortTaskDocs(tasks, sortKey = 'dueAsc') {
  return [...tasks].sort((a, b) => {
    if (a.isPinned !== b.isPinned) {
      return a.isPinned ? -1 : 1;
    }

    if (sortKey === 'priority') {
      const diff = (PRIORITY_RANK[a.priority] ?? 1) - (PRIORITY_RANK[b.priority] ?? 1);
      if (diff !== 0) return diff;
    }

    if (sortKey === 'dueDesc') {
      const aTime = a.dueDate ? new Date(a.dueDate).getTime() : -Infinity;
      const bTime = b.dueDate ? new Date(b.dueDate).getTime() : -Infinity;
      if (aTime !== bTime) return bTime - aTime;
    }

    if (sortKey === 'dueAsc' || sortKey === 'priority') {
      const aTime = a.dueDate ? new Date(a.dueDate).getTime() : Infinity;
      const bTime = b.dueDate ? new Date(b.dueDate).getTime() : Infinity;
      if (aTime !== bTime) return aTime - bTime;
    }

    return new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime();
  });
}

/**
 * Applies validated task update fields from request body onto a task object.
 */
function applyTaskFields(target, body, { isCreate = false } = {}) {
  if (body.title !== undefined || isCreate) {
    const title = typeof body.title === 'string' ? body.title.trim() : '';
    if (!title) {
      throw new HttpError(400, 'Task title is required');
    }
    if (title.length > 150) {
      throw new HttpError(400, 'Task title must be at most 150 characters');
    }
    target.title = title;
  }

  if (body.description !== undefined) {
    const desc = typeof body.description === 'string' ? body.description.trim() : '';
    if (desc.length > 2000) {
      throw new HttpError(400, 'Description must be at most 2000 characters');
    }
    target.description = desc;
  }

  if (body.priority !== undefined) {
    if (!TASK_PRIORITIES.includes(body.priority)) {
      throw new HttpError(400, 'Priority must be low, medium, or high');
    }
    target.priority = body.priority;
  }

  if (body.category !== undefined) {
    const cat = typeof body.category === 'string' ? body.category.trim() : '';
    if (cat.length > 40) {
      throw new HttpError(400, 'Category must be at most 40 characters');
    }
    target.category = cat || 'General';
  }

  if (body.isPinned !== undefined) {
    target.isPinned = Boolean(body.isPinned);
  }

  const parsedDue = parseDueDate(body.dueDate);
  if (parsedDue !== undefined) {
    target.dueDate = parsedDue;
  }

  const normalizedSubs = normalizeSubtasks(body.subtasks);
  if (normalizedSubs !== undefined) {
    target.subtasks = normalizedSubs;
  }

  if (body.status !== undefined) {
    if (!TASK_STATUSES.includes(body.status)) {
      throw new HttpError(400, 'Status must be pending or completed');
    }
    target.status = body.status;
    target.completedAt = body.status === 'completed' ? target.completedAt || new Date() : null;
  }
}

/**
 * Lists the authenticated user's own tasks with overview, priority, category, search, and sort.
 */
export const listTasks = asyncHandler(async (req, res) => {
  const { overview = 'all', priority = 'all', category = 'all', search = '', sort = 'dueAsc' } =
    req.query;
  const { now, startOfDay, endOfDay } = getDayBounds();

  const filter = { userId: req.userId };

  switch (overview) {
    case 'pending':
      filter.status = 'pending';
      break;
    case 'completed':
      filter.status = 'completed';
      break;
    case 'overdue':
      filter.status = 'pending';
      filter.dueDate = { $ne: null, $lt: now };
      break;
    case 'upcoming':
      filter.status = 'pending';
      filter.dueDate = { $ne: null, $gte: now };
      break;
    case 'today':
      filter.status = 'pending';
      filter.dueDate = { $gte: startOfDay, $lte: endOfDay };
      break;
    case 'all':
    case '':
      break;
    default:
      throw new HttpError(400, 'Invalid overview filter value');
  }

  if (priority && priority !== 'all') {
    if (!TASK_PRIORITIES.includes(priority)) {
      throw new HttpError(400, 'Invalid priority filter value');
    }
    filter.priority = priority;
  }

  if (category && category !== 'all') {
    filter.category = String(category).trim();
  }

  if (typeof search === 'string' && search.trim()) {
    const regex = new RegExp(escapeRegex(search.trim()), 'i');
    filter.$or = [{ title: regex }, { description: regex }, { category: regex }];
  }

  const [rawTasks, summary] = await Promise.all([
    Task.find(filter),
    buildOverviewSummary(req.userId),
  ]);

  const sorted = sortTaskDocs(rawTasks, String(sort)).map((t) => t.toJSON());

  res.json({
    tasks: sorted,
    counts: summary.counts,
    categories: summary.categories,
  });
});

/**
 * Returns overview counts and categories strictly for the authenticated user.
 */
export const getTaskStats = asyncHandler(async (req, res) => {
  const summary = await buildOverviewSummary(req.userId);
  res.json(summary);
});

/**
 * Exports all tasks owned by the authenticated user as JSON.
 */
export const exportTasks = asyncHandler(async (req, res) => {
  const tasks = await Task.find({ userId: req.userId }).sort({ createdAt: -1 });
  res.json({
    exportedAt: new Date().toISOString(),
    ownerEmail: req.user.email,
    totalTasks: tasks.length,
    tasks: tasks.map((t) => t.toJSON()),
  });
});

/**
 * Fetches one personal task only if it belongs to req.userId.
 */
export const getTaskById = asyncHandler(async (req, res) => {
  const taskId = assertObjectId(req.params.id, 'task ID');
  const task = await Task.findOne({ _id: taskId, userId: req.userId });
  if (!task) {
    throw new HttpError(404, 'Task not found');
  }
  res.json({ task: task.toJSON() });
});

/**
 * Creates a personal task bound exclusively to req.userId.
 */
export const createTask = asyncHandler(async (req, res) => {
  const draft = { userId: req.userId };
  applyTaskFields(draft, req.body || {}, { isCreate: true });

  const task = await Task.create(draft);
  const summary = await buildOverviewSummary(req.userId);

  res.status(201).json({
    message: 'Task created successfully',
    task: task.toJSON(),
    counts: summary.counts,
    categories: summary.categories,
  });
});

/**
 * Updates a personal task only if it belongs to req.userId.
 */
export const updateTask = asyncHandler(async (req, res) => {
  const taskId = assertObjectId(req.params.id, 'task ID');
  const task = await Task.findOne({ _id: taskId, userId: req.userId });
  if (!task) {
    throw new HttpError(404, 'Task not found');
  }

  applyTaskFields(task, req.body || {}, { isCreate: false });
  await task.save();

  const summary = await buildOverviewSummary(req.userId);
  res.json({
    message: 'Task updated successfully',
    task: task.toJSON(),
    counts: summary.counts,
    categories: summary.categories,
  });
});

/**
 * Toggles a personal task between completed and pending (reopen), owned by req.userId.
 */
export const toggleTaskStatus = asyncHandler(async (req, res) => {
  const taskId = assertObjectId(req.params.id, 'task ID');
  const task = await Task.findOne({ _id: taskId, userId: req.userId });
  if (!task) {
    throw new HttpError(404, 'Task not found');
  }

  const nextStatus = task.status === 'completed' ? 'pending' : 'completed';
  task.status = nextStatus;
  task.completedAt = nextStatus === 'completed' ? new Date() : null;
  await task.save();

  const summary = await buildOverviewSummary(req.userId);
  res.json({
    message: nextStatus === 'completed' ? 'Task marked as completed' : 'Task reopened',
    task: task.toJSON(),
    counts: summary.counts,
    categories: summary.categories,
  });
});

/**
 * Toggles a single subtask inside a task owned by req.userId.
 */
export const toggleSubtask = asyncHandler(async (req, res) => {
  const taskId = assertObjectId(req.params.id, 'task ID');
  const subtaskId = assertObjectId(req.params.subtaskId, 'subtask ID');

  const task = await Task.findOne({ _id: taskId, userId: req.userId });
  if (!task) {
    throw new HttpError(404, 'Task not found');
  }

  const subtask = task.subtasks.id(subtaskId);
  if (!subtask) {
    throw new HttpError(404, 'Subtask not found');
  }

  subtask.completed = !subtask.completed;
  await task.save();

  res.json({
    message: 'Subtask updated',
    task: task.toJSON(),
  });
});

/**
 * Deletes a personal task only if it belongs to req.userId.
 */
export const deleteTask = asyncHandler(async (req, res) => {
  const taskId = assertObjectId(req.params.id, 'task ID');
  const deleted = await Task.findOneAndDelete({ _id: taskId, userId: req.userId });
  if (!deleted) {
    throw new HttpError(404, 'Task not found');
  }

  const summary = await buildOverviewSummary(req.userId);
  res.json({
    message: 'Task deleted successfully',
    id: taskId.toString(),
    counts: summary.counts,
    categories: summary.categories,
  });
});

/**
 * Deletes all completed tasks belonging solely to req.userId.
 */
export const clearCompletedTasks = asyncHandler(async (req, res) => {
  const result = await Task.deleteMany({ userId: req.userId, status: 'completed' });
  const summary = await buildOverviewSummary(req.userId);

  res.json({
    message: `Cleared ${result.deletedCount} completed task(s)`,
    deletedCount: result.deletedCount,
    counts: summary.counts,
    categories: summary.categories,
  });
});

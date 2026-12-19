import mongoose from 'mongoose';

/**
 * Custom HTTP error carrying status code for clean API error responses.
 */
export class HttpError extends Error {
  constructor(status, message, details = undefined) {
    super(message);
    this.status = status;
    this.details = details;
  }
}

/**
 * Wraps async Express route handlers to forward rejected promises to error middleware.
 */
export function asyncHandler(fn) {
  return (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);
}

/**
 * Escapes user-provided search text for safe MongoDB $regex matching.
 * @param {string} value
 */
export function escapeRegex(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

/**
 * Validates and parses a MongoDB ObjectId route parameter.
 * @param {string} id
 */
export function assertObjectId(id, label = 'Resource ID') {
  if (!mongoose.Types.ObjectId.isValid(id)) {
    throw new HttpError(400, `Invalid ${label}`);
  }
  return new mongoose.Types.ObjectId(id);
}

/**
 * Validates email format cleanly.
 * @param {string} email
 */
export function isValidEmail(email) {
  return typeof email === 'string' && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim());
}

/**
 * Parses an optional/nullable dueDate ISO value.
 * @param {unknown} raw
 */
export function parseDueDate(raw) {
  if (raw === undefined) return undefined;
  if (raw === null || raw === '') return null;
  const parsed = new Date(raw);
  if (Number.isNaN(parsed.getTime())) {
    throw new HttpError(400, 'dueDate must be a valid date/time string');
  }
  return parsed;
}

/**
 * Normalizes and validates subtasks array input.
 * @param {unknown} raw
 */
export function normalizeSubtasks(raw) {
  if (raw === undefined) return undefined;
  if (!Array.isArray(raw)) {
    throw new HttpError(400, 'subtasks must be an array');
  }
  if (raw.length > 25) {
    throw new HttpError(400, 'A task can have at most 25 subtasks');
  }
  return raw.map((item) => {
    const title = typeof item?.title === 'string' ? item.title.trim() : '';
    if (!title) {
      throw new HttpError(400, 'Each subtask must have a non-empty title');
    }
    if (title.length > 120) {
      throw new HttpError(400, 'Subtask title must be at most 120 characters');
    }
    return {
      title,
      completed: Boolean(item?.completed),
    };
  });
}

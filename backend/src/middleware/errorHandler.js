import { HttpError } from './validate.js';

/**
 * Fallback 404 handler for unknown API routes.
 */
export function notFoundHandler(_req, res) {
  res.status(404).json({ message: 'Endpoint not found' });
}

/**
 * Central Express error handler returning structured JSON without stack leakage.
 */
export function errorHandler(err, _req, res, _next) {
  if (err instanceof HttpError) {
    return res.status(err.status).json({
      message: err.message,
      ...(err.details ? { details: err.details } : {}),
    });
  }

  if (err?.name === 'ValidationError') {
    const messages = Object.values(err.errors || {}).map((e) => e.message);
    return res.status(400).json({
      message: messages[0] || 'Validation failed',
      details: messages,
    });
  }

  if (err?.code === 11000) {
    return res.status(409).json({
      message: 'An account with this email already exists',
    });
  }

  if (err?.name === 'CastError') {
    return res.status(400).json({ message: 'Invalid identifier format' });
  }

  console.error('[API Error]', err);
  return res.status(500).json({ message: 'Internal server error' });
}

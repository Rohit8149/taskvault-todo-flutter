import jwt from 'jsonwebtoken';
import { env } from '../config/env.js';
import { User } from '../models/User.js';
import { HttpError, asyncHandler } from './validate.js';

/**
 * Issues a signed JWT bound to the user's current tokenVersion.
 * Changing password or logging out all sessions increments tokenVersion, revoking older JWTs.
 */
export function signAccessToken(user) {
  return jwt.sign(
    {
      sub: user._id.toString(),
      tokenVersion: user.tokenVersion,
    },
    env.jwtSecret,
    { expiresIn: env.jwtExpiresIn }
  );
}

/**
 * Verifies the Bearer JWT, loads the owning user, and sets req.userId solely from token claims.
 */
export const requireAuth = asyncHandler(async (req, _res, next) => {
  const header = req.headers.authorization || '';
  const [scheme, token] = header.split(' ');

  if (scheme !== 'Bearer' || !token) {
    throw new HttpError(401, 'Authentication required');
  }

  let payload;
  try {
    payload = jwt.verify(token, env.jwtSecret);
  } catch {
    throw new HttpError(401, 'Invalid or expired authentication token');
  }

  const user = await User.findById(payload.sub);
  if (!user || user.tokenVersion !== payload.tokenVersion) {
    throw new HttpError(401, 'Session is no longer valid. Please sign in again.');
  }

  req.user = user;
  req.userId = user._id;
  next();
});

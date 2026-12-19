import bcrypt from 'bcryptjs';
import { User } from '../models/User.js';
import { signAccessToken } from '../middleware/auth.js';
import { HttpError, asyncHandler, isValidEmail } from '../middleware/validate.js';

const SALT_ROUNDS = 10;

/**
 * Registers a new personal user account with hashed credentials.
 */
export const register = asyncHandler(async (req, res) => {
  const name = typeof req.body?.name === 'string' ? req.body.name.trim() : '';
  const rawEmail = typeof req.body?.email === 'string' ? req.body.email.trim() : '';
  const password = typeof req.body?.password === 'string' ? req.body.password : '';

  if (name.length < 2) {
    throw new HttpError(400, 'Name must be at least 2 characters');
  }
  if (!isValidEmail(rawEmail)) {
    throw new HttpError(400, 'Please enter a valid email address');
  }
  if (password.length < 6) {
    throw new HttpError(400, 'Password must be at least 6 characters');
  }

  const email = rawEmail.toLowerCase();
  const existing = await User.findOne({ email });
  if (existing) {
    throw new HttpError(409, 'An account with this email already exists');
  }

  const passwordHash = await bcrypt.hash(password, SALT_ROUNDS);
  const user = await User.create({
    name,
    email,
    passwordHash,
  });

  const token = signAccessToken(user);
  res.status(201).json({
    message: 'Account created successfully',
    token,
    user: user.toJSON(),
  });
});

/**
 * Authenticates an existing user and returns a signed JWT.
 */
export const login = asyncHandler(async (req, res) => {
  const rawEmail = typeof req.body?.email === 'string' ? req.body.email.trim() : '';
  const password = typeof req.body?.password === 'string' ? req.body.password : '';

  if (!isValidEmail(rawEmail) || !password) {
    throw new HttpError(400, 'Email and password are required');
  }

  const user = await User.findOne({ email: rawEmail.toLowerCase() }).select('+passwordHash');
  if (!user) {
    throw new HttpError(401, 'Invalid email or password');
  }

  const matches = await bcrypt.compare(password, user.passwordHash);
  if (!matches) {
    throw new HttpError(401, 'Invalid email or password');
  }

  const token = signAccessToken(user);
  res.json({
    message: 'Signed in successfully',
    token,
    user: user.toJSON(),
  });
});

/**
 * Acknowledges client sign-out cleanly.
 */
export const logout = asyncHandler(async (_req, res) => {
  res.json({ message: 'Logged out successfully' });
});

/**
 * Invalidates all previously issued JWTs for the current user by bumping tokenVersion.
 */
export const logoutAllSessions = asyncHandler(async (req, res) => {
  req.user.tokenVersion += 1;
  await req.user.save();
  res.json({ message: 'Signed out from all active sessions' });
});

/**
 * Returns the authenticated user's session record.
 */
export const getMe = asyncHandler(async (req, res) => {
  res.json({ user: req.user.toJSON() });
});

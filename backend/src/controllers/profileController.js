import bcrypt from 'bcryptjs';
import { User } from '../models/User.js';
import { signAccessToken } from '../middleware/auth.js';
import { HttpError, asyncHandler, isValidEmail } from '../middleware/validate.js';

const SALT_ROUNDS = 10;
const ALLOWED_THEMES = ['light', 'dark', 'system'];

/**
 * Returns the authenticated user's profile details.
 */
export const getProfile = asyncHandler(async (req, res) => {
  res.json({ user: req.user.toJSON() });
});

/**
 * Updates basic personal profile details for the authenticated user.
 */
export const updateProfile = asyncHandler(async (req, res) => {
  const { name, email, bio, dailyGoal, themePreference } = req.body || {};

  if (name !== undefined) {
    const trimmed = typeof name === 'string' ? name.trim() : '';
    if (trimmed.length < 2 || trimmed.length > 80) {
      throw new HttpError(400, 'Name must be between 2 and 80 characters');
    }
    req.user.name = trimmed;
  }

  if (email !== undefined) {
    const trimmedEmail = typeof email === 'string' ? email.trim().toLowerCase() : '';
    if (!isValidEmail(trimmedEmail)) {
      throw new HttpError(400, 'Please enter a valid email address');
    }
    if (trimmedEmail !== req.user.email) {
      const taken = await User.findOne({
        email: trimmedEmail,
        _id: { $ne: req.user._id },
      });
      if (taken) {
        throw new HttpError(409, 'This email is already used by another account');
      }
      req.user.email = trimmedEmail;
    }
  }

  if (bio !== undefined) {
    const trimmedBio = typeof bio === 'string' ? bio.trim() : '';
    if (trimmedBio.length > 300) {
      throw new HttpError(400, 'Bio must be at most 300 characters');
    }
    req.user.bio = trimmedBio;
  }

  if (dailyGoal !== undefined) {
    const parsedGoal = Number(dailyGoal);
    if (!Number.isInteger(parsedGoal) || parsedGoal < 1 || parsedGoal > 50) {
      throw new HttpError(400, 'Daily goal must be a whole number between 1 and 50');
    }
    req.user.dailyGoal = parsedGoal;
  }

  if (themePreference !== undefined) {
    if (!ALLOWED_THEMES.includes(themePreference)) {
      throw new HttpError(400, 'Theme preference must be light, dark, or system');
    }
    req.user.themePreference = themePreference;
  }

  await req.user.save();
  res.json({
    message: 'Profile updated successfully',
    user: req.user.toJSON(),
  });
});

/**
 * Verifies the user's current password, sets a new password hash, and rotates tokenVersion.
 */
export const changePassword = asyncHandler(async (req, res) => {
  const currentPassword =
    typeof req.body?.currentPassword === 'string' ? req.body.currentPassword : '';
  const newPassword =
    typeof req.body?.newPassword === 'string' ? req.body.newPassword : '';

  if (!currentPassword || !newPassword) {
    throw new HttpError(400, 'Current password and new password are required');
  }
  if (newPassword.length < 6) {
    throw new HttpError(400, 'New password must be at least 6 characters');
  }
  if (currentPassword === newPassword) {
    throw new HttpError(400, 'New password must differ from current password');
  }

  const user = await User.findById(req.user._id).select('+passwordHash');
  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  const matches = await bcrypt.compare(currentPassword, user.passwordHash);
  if (!matches) {
    throw new HttpError(401, 'Current password is incorrect');
  }

  user.passwordHash = await bcrypt.hash(newPassword, SALT_ROUNDS);
  user.tokenVersion += 1;
  await user.save();

  const token = signAccessToken(user);
  res.json({
    message: 'Password changed successfully',
    token,
    user: user.toJSON(),
  });
});

import dotenv from 'dotenv';

dotenv.config();

const isTest = process.env.NODE_ENV === 'test';

export const env = {
  nodeEnv: process.env.NODE_ENV || 'development',
  isTest,
  port: Number(process.env.PORT) || 5000,
  mongodbUri:
    process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/getfly_personal_todo',
  jwtSecret:
    process.env.JWT_SECRET ||
    (isTest ? 'test_only_jwt_secret_key_do_not_use_in_prod' : ''),
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
  corsOrigin: process.env.CORS_ORIGIN || 'http://localhost:5173',
};

/**
 * Ensures mandatory runtime environment variables are present before booting.
 */
export function validateEnv() {
  if (!env.jwtSecret) {
    throw new Error(
      'Missing JWT_SECRET environment variable. Set it in backend/.env before starting the server.'
    );
  }
}

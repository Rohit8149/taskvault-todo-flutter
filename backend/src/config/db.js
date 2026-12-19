import mongoose from 'mongoose';

/**
 * Connects Mongoose to the configured MongoDB instance.
 * @param {string} uri
 */
export async function connectDB(uri) {
  mongoose.set('strictQuery', true);
  await mongoose.connect(uri);
  return mongoose.connection;
}

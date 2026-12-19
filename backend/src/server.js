import { createApp } from './app.js';
import { connectDB } from './config/db.js';
import { env, validateEnv } from './config/env.js';

async function startServer() {
  validateEnv();
  await connectDB(env.mongodbUri);
  console.log('Connected to MongoDB');

  const app = createApp();
  app.listen(env.port, () => {
    console.log(`Personal To-Do API listening on http://localhost:${env.port}`);
  });
}

startServer().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});

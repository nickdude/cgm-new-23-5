import mongoose from 'mongoose';

import { env } from './env.js';

export async function connectDb() {
  if (!env.mongoUri) {
    return Promise.resolve();
  }

  if (mongoose.connection.readyState === 1) {
    return Promise.resolve();
  }

  return mongoose.connect(env.mongoUri);
}

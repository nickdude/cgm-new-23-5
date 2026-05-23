import express from 'express';
import cors from 'cors';
import appRoutes from './modules/app/app.routes.js';
import authRoutes from './modules/auth/auth.routes.js';
import userRoutes from './modules/users/user.routes.js';

const app = express();

app.use(cors());
app.use(express.json({ limit: '25mb' }));
app.use(express.urlencoded({ extended: true, limit: '25mb' }));

app.get('/health', (_req, res) => {
  res.json({ status: 'ok' });
});

app.use('/api/app', appRoutes);
app.use('/api/auth', authRoutes);
app.use('/api/users', userRoutes);

export default app;

import { Router } from 'express';
import { appController } from './app.controller.js';

const router = Router();

router.get('/bootstrap', appController);

export default router;

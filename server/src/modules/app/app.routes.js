import { Router } from 'express';
import { appController, bootstrapController } from './app.controller.js';

const router = Router();

router.get('/bootstrap', bootstrapController);
router.get('/app', appController);

export default router;

import { Router } from 'express';
import { glucoseController } from './glucose.controller.js';

const router = Router();

router.get('/', glucoseController);

export default router;

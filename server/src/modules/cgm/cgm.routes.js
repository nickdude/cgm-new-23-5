import { Router } from 'express';
import { cgmController } from './cgm.controller.js';

const router = Router();

router.get('/', cgmController);

export default router;

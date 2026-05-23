import { Router } from 'express';
import { authController, sendOtpController, verifyOtpController } from './auth.controller.js';

const router = Router();

router.get('/', authController);
router.post('/send-otp', sendOtpController);
router.post('/verify-otp', verifyOtpController);

export default router;

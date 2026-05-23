import { Router } from 'express';
import { getOnboardingController, getProfileController, saveOnboardingController, saveProfileController, updateProfileController, userController } from './user.controller.js';

const router = Router();

router.get('/', userController);
router.get('/profile/:phoneNumber', getProfileController);
router.post('/profile', saveProfileController);
router.put('/profile/:phoneNumber', updateProfileController);
router.get('/onboarding/:phoneNumber', getOnboardingController);
router.put('/onboarding/:phoneNumber', saveOnboardingController);

export default router;

import { Router } from 'express';
import { getOnboardingController, getProfileController, markCgmConnectedController, saveOnboardingController, saveProfileController, updateProfileController, userController } from './user.controller.js';

const router = Router();

router.get('/', userController);
router.get('/profile/:phoneNumber', getProfileController);
router.post('/profile', saveProfileController);
router.put('/profile/:phoneNumber', updateProfileController);
router.get('/onboarding/:phoneNumber', getOnboardingController);
router.put('/onboarding/:phoneNumber', saveOnboardingController);
router.post('/cgm/:phoneNumber/connect', markCgmConnectedController);

export default router;

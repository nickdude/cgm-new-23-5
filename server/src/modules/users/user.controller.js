import { getOnboardingByPhoneNumber, getUserByPhoneNumber, markCgmConnected, upsertUserOnboarding, upsertUserProfile, updateUserProfile } from './user.repository.js';

export function userController(_req, res) {
  res.json({ module: 'users' });
}

export async function getProfileController(req, res) {
  const phoneNumber = req.params.phoneNumber;

  if (!phoneNumber) {
    return res.status(400).json({
      success: false,
      message: 'phoneNumber is required.',
    });
  }

  const profile = await getUserByPhoneNumber(phoneNumber);
  if (!profile) {
    return res.status(404).json({
      success: false,
      message: 'Profile not found.',
      data: null,
    });
  }

  return res.status(200).json({
    success: true,
    message: 'Profile loaded successfully.',
    data: profile,
  });
}

export async function saveProfileController(req, res) {
  const { phoneNumber, fullName, email, photoName, photoBase64 } = req.body ?? {};

  if (!phoneNumber || !fullName || !email) {
    return res.status(400).json({
      success: false,
      message: 'phoneNumber, fullName, and email are required.',
    });
  }

  const profile = await upsertUserProfile({
    phoneNumber,
    fullName,
    email,
    photoName,
    photoBase64,
  });

  return res.status(201).json({
    success: true,
    message: 'Profile saved successfully.',
    data: profile,
  });
}

export async function updateProfileController(req, res) {
  const phoneNumber = req.params.phoneNumber;
  const { fullName, email, photoName, photoBase64 } = req.body ?? {};

  if (!phoneNumber) {
    return res.status(400).json({
      success: false,
      message: 'phoneNumber is required.',
    });
  }

  const profile = await updateUserProfile(phoneNumber, {
    fullName,
    email,
    photoName,
    photoBase64,
    profileCompletedAt: new Date(),
  });

  if (!profile) {
    return res.status(404).json({
      success: false,
      message: 'Profile not found.',
    });
  }

  return res.status(200).json({
    success: true,
    message: 'Profile updated successfully.',
    data: profile,
  });
}

export async function getOnboardingController(req, res) {
  const phoneNumber = req.params.phoneNumber;

  if (!phoneNumber) {
    return res.status(400).json({
      success: false,
      message: 'phoneNumber is required.',
    });
  }

  const user = await getOnboardingByPhoneNumber(phoneNumber);
  if (!user) {
    return res.status(404).json({
      success: false,
      message: 'Onboarding data not found.',
      data: null,
    });
  }

  return res.status(200).json({
    success: true,
    message: 'Onboarding data loaded successfully.',
    data: user.onboardingData ?? {},
  });
}

export async function saveOnboardingController(req, res) {
  const phoneNumber = req.params.phoneNumber;
  const onboardingData = req.body ?? {};

  if (!phoneNumber) {
    return res.status(400).json({
      success: false,
      message: 'phoneNumber is required.',
    });
  }

  const user = await upsertUserOnboarding(phoneNumber, onboardingData);

  return res.status(200).json({
    success: true,
    message: 'Onboarding data saved successfully.',
    data: user.onboardingData ?? {},
  });
}

export async function markCgmConnectedController(req, res) {
  const phoneNumber = req.params.phoneNumber;

  if (!phoneNumber) {
    return res.status(400).json({
      success: false,
      message: 'phoneNumber is required.',
    });
  }

  const user = await markCgmConnected(phoneNumber);

  return res.status(200).json({
    success: true,
    message: 'CGM connection marked successfully.',
    data: user,
  });
}

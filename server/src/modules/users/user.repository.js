import { userModel } from './user.model.js';

export async function upsertUserProfile(profile) {
  return userModel.findOneAndUpdate(
    { phoneNumber: profile.phoneNumber },
    {
      phoneNumber: profile.phoneNumber,
      fullName: profile.fullName,
      email: profile.email,
      photoName: profile.photoName ?? '',
      photoBase64: profile.photoBase64 ?? '',
      profileCompletedAt: new Date(),
    },
    { upsert: true, new: true, setDefaultsOnInsert: true }
  ).lean();
}

export async function getUserByPhoneNumber(phoneNumber) {
  return userModel.findOne({ phoneNumber }).lean();
}

export async function updateUserProfile(phoneNumber, profile) {
  const existingUser = await userModel.findOne({ phoneNumber });

  if (!existingUser) {
    return null;
  }

  if (profile.fullName !== undefined) {
    existingUser.fullName = profile.fullName;
  }

  if (profile.email !== undefined) {
    existingUser.email = profile.email;
  }

  if (profile.photoName !== undefined) {
    existingUser.photoName = profile.photoName ?? '';
  }

  if (profile.photoBase64 !== undefined) {
    existingUser.photoBase64 = profile.photoBase64 ?? '';
  }

  if (profile.profileCompletedAt !== undefined) {
    existingUser.profileCompletedAt = profile.profileCompletedAt;
  }

  await existingUser.save();
  return existingUser.toObject();
}

export async function getOnboardingByPhoneNumber(phoneNumber) {
  return userModel.findOne({ phoneNumber }).lean();
}

export async function upsertUserOnboarding(phoneNumber, onboardingData) {
  return userModel.findOneAndUpdate(
    { phoneNumber },
    {
      $set: {
        onboardingData: {
          weight: onboardingData.weight ?? '',
          height: onboardingData.height ?? '',
          typeOfDiabetes: onboardingData.typeOfDiabetes ?? '',
          diagnosisDate: onboardingData.diagnosisDate ?? '',
          glucoseUnit: onboardingData.glucoseUnit ?? '',
          cgmSensor: onboardingData.cgmSensor ?? '',
          hba1cAtBaseline: onboardingData.hba1cAtBaseline ?? '',
          lowThreshold: onboardingData.lowThreshold ?? '',
          highThreshold: onboardingData.highThreshold ?? '',
          medications: onboardingData.medications ?? [],
          comorbidities: onboardingData.comorbidities ?? [],
          activityLevel: onboardingData.activityLevel ?? '',
          dietaryPattern: onboardingData.dietaryPattern ?? '',
        },
        onboardingCompletedAt: new Date(),
      },
    },
    { upsert: true, new: true, setDefaultsOnInsert: true }
  ).lean();
}

export async function markCgmConnected(phoneNumber) {
  return userModel.findOneAndUpdate(
    { phoneNumber },
    {
      $set: {
        cgmConnectedAt: new Date(),
      },
    },
    { upsert: true, new: true, setDefaultsOnInsert: true }
  ).lean();
}

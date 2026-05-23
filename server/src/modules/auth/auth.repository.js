import { authModel } from './auth.model.js';

export async function saveOtpRecord(record) {
  return authModel.create({
    phoneNumber: record.phoneNumber,
    otp: record.otp,
    createdAt: new Date(record.createdAt),
    expiresAt: new Date(record.expiresAt),
    verifiedAt: null,
  });
}

export async function findLatestOtpRecord(phoneNumber) {
  return authModel.findOne({ phoneNumber }).sort({ createdAt: -1 }).lean();
}

export async function markOtpVerified(phoneNumber, otp) {
  return authModel.findOneAndUpdate(
    { phoneNumber, otp },
    { verifiedAt: new Date() },
    { new: true }
  ).lean();
}

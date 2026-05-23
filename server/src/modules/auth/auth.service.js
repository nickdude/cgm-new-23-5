import { randomInt } from 'crypto';

import { findLatestOtpRecord, markOtpVerified, saveOtpRecord } from './auth.repository.js';

const OTP_TTL_MINUTES = 10;

function generateOtp() {
  return String(randomInt(100000, 1000000));
}

function toIsoMinutes(minutes) {
  return new Date(Date.now() + minutes * 60 * 1000).toISOString();
}

export async function createLoginOtp(phoneNumber) {
  const otp = generateOtp();
  const createdAt = new Date().toISOString();
  const expiresAt = toIsoMinutes(OTP_TTL_MINUTES);

  const record = await saveOtpRecord({
    phoneNumber,
    otp,
    createdAt,
    expiresAt,
  });

  return {
    phoneNumber: record.phoneNumber,
    otp: record.otp,
    createdAt: record.createdAt,
    expiresAt: record.expiresAt,
  };
}

export async function verifyLoginOtp(phoneNumber, otp) {
  const record = await findLatestOtpRecord(phoneNumber);

  if (!record) {
    const error = new Error('No OTP found for this phone number.');
    error.statusCode = 404;
    throw error;
  }

  if (record.expiresAt && new Date(record.expiresAt).getTime() < Date.now()) {
    const error = new Error('OTP has expired. Please request a new one.');
    error.statusCode = 400;
    throw error;
  }

  if (record.otp !== otp) {
    const error = new Error('Invalid OTP.');
    error.statusCode = 400;
    throw error;
  }

  await markOtpVerified(phoneNumber, otp);

  return {
    phoneNumber,
    verified: true,
  };
}

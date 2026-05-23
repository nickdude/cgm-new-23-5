import { createLoginOtp, verifyLoginOtp } from './auth.service.js';
import { sendOtpValidation, verifyOtpValidation } from './auth.validation.js';

export function authController(_req, res) {
  res.json({ module: 'auth' });
}

export async function sendOtpController(req, res) {
  try {
    const { error, value } = sendOtpValidation.validate(req.body);
    if (error) {
      return res.status(400).json({ success: false, message: error.message });
    }

    const otpRecord = await createLoginOtp(value.phoneNumber);
    return res.status(201).json({
      success: true,
      message: 'OTP created and stored successfully.',
      data: otpRecord,
    });
  } catch (error) {
    return res.status(500).json({
      success: false,
      message: error.message,
    });
  }
}

export async function verifyOtpController(req, res) {
  try {
    const { error, value } = verifyOtpValidation.validate(req.body);
    if (error) {
      return res.status(400).json({ success: false, message: error.message });
    }

    const verification = await verifyLoginOtp(value.phoneNumber, value.otp);
    return res.status(200).json({
      success: true,
      message: 'OTP verified successfully.',
      data: verification,
    });
  } catch (error) {
    return res.status(error.statusCode || 500).json({
      success: false,
      message: error.message,
    });
  }
}

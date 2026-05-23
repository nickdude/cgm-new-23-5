import mongoose from 'mongoose';

const authOtpSchema = new mongoose.Schema(
	{
		phoneNumber: {
			type: String,
			required: true,
			index: true,
		},
		otp: {
			type: String,
			required: true,
		},
		createdAt: {
			type: Date,
			required: true,
		},
		expiresAt: {
			type: Date,
			required: true,
		},
		verifiedAt: {
			type: Date,
			default: null,
		},
	},
	{
		collection: 'auth_otps',
	}
);

export const authModel = mongoose.models.AuthOtp || mongoose.model('AuthOtp', authOtpSchema);

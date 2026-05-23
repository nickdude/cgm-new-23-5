import Joi from 'joi';

export const sendOtpValidation = Joi.object({
	phoneNumber: Joi.string().pattern(/^[0-9]{7,15}$/).required(),
});

export const verifyOtpValidation = Joi.object({
	phoneNumber: Joi.string().pattern(/^[0-9]{7,15}$/).required(),
	otp: Joi.string().pattern(/^[0-9]{6}$/).required(),
});

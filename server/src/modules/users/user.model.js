import mongoose from 'mongoose';

const userSchema = new mongoose.Schema(
	{
		phoneNumber: {
			type: String,
			required: true,
			unique: true,
			index: true,
		},
		fullName: {
			type: String,
			default: '',
		},
		email: {
			type: String,
			default: '',
		},
		photoName: {
			type: String,
			default: '',
		},
		photoBase64: {
			type: String,
			default: '',
		},
		onboardingData: {
			type: {
				weight: { type: String, default: '' },
				height: { type: String, default: '' },
				typeOfDiabetes: { type: String, default: '' },
				diagnosisDate: { type: String, default: '' },
				glucoseUnit: { type: String, default: '' },
				cgmSensor: { type: String, default: '' },
				hba1cAtBaseline: { type: String, default: '' },
				lowThreshold: { type: String, default: '' },
				highThreshold: { type: String, default: '' },
				medications: { type: [String], default: [] },
				comorbidities: { type: [String], default: [] },
				activityLevel: { type: String, default: '' },
				dietaryPattern: { type: String, default: '' },
			},
			default: {},
		},
		profileCompletedAt: {
			type: Date,
			default: null,
		},
		onboardingCompletedAt: {
			type: Date,
			default: null,
		},
		cgmConnectedAt: {
			type: Date,
			default: null,
		},
	},
	{
		collection: 'users',
		timestamps: true,
	}
);

export const userModel = mongoose.models.User || mongoose.model('User', userSchema);

import { getUserByPhoneNumber } from '../users/user.repository.js';

export async function appController(_req, res) {
  res.json({
    appName: 'CGM Backend',
    splash: {
      logo: 'monitor_heart_rounded',
      loadingText: 'Initializing CGM...',
      nextRoute: '/welcome',
    },
  });
}

export async function bootstrapController(req, res) {
  const phoneNumber = req.query.phoneNumber;

  if (!phoneNumber) {
    return res.status(200).json({
      splash: {
        logo: 'monitor_heart_rounded',
        loadingText: 'Initializing CGM...',
        nextRoute: '/welcome',
      },
    });
  }

  try {
    const user = await getUserByPhoneNumber(phoneNumber);

    if (!user) {
      return res.status(200).json({
        splash: {
          logo: 'monitor_heart_rounded',
          loadingText: 'Initializing CGM...',
          nextRoute: '/welcome',
        },
      });
    }

    let nextRoute = '/welcome';

    if (user.profileCompletedAt) {
      if (user.onboardingCompletedAt) {
        if (user.cgmConnectedAt) {
          nextRoute = '/dashboard';
        } else {
          nextRoute = '/cgm-connection';
        }
      } else {
        nextRoute = '/onboarding';
      }
    } else {
      nextRoute = '/profile';
    }

    return res.status(200).json({
      splash: {
        logo: 'monitor_heart_rounded',
        loadingText: 'Initializing CGM...',
        nextRoute,
      },
    });
  } catch (_) {
    return res.status(200).json({
      splash: {
        logo: 'monitor_heart_rounded',
        loadingText: 'Initializing CGM...',
        nextRoute: '/welcome',
      },
    });
  }
}

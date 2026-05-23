import 'package:flutter/material.dart';

import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/otp_screen.dart';
import '../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../features/cgm_connection/presentation/screens/cgm_connection_screen.dart';
import '../features/profile/presentation/screens/profile_screen.dart';
import '../features/welcome/presentation/screens/welcome_screen.dart';
import '../features/splash/presentation/screens/splash_screen.dart';
import 'router.dart';

class CgmApp extends StatelessWidget {
  const CgmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CGM App',
      theme: ThemeData.dark(useMaterial3: true),
      initialRoute: AppRouter.splash,
      routes: {
        AppRouter.splash: (_) => const SplashScreen(),
        AppRouter.welcome: (_) => const WelcomeScreen(),
        AppRouter.login: (_) => const LoginScreen(),
        AppRouter.otp: (_) => const OtpScreen(),
        AppRouter.profile: (_) => const ProfileScreen(),
        AppRouter.onboarding: (_) => const OnboardingScreen(),
        AppRouter.cgmConnection: (_) => const CgmConnectionScreen(),
        AppRouter.dashboard: (_) => const DashboardScreen(),
      },
    );
  }
}

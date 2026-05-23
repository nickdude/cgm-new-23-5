import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/router.dart';
import '../../../../app/storage/user_preferences.dart';

class _RouteTarget {
  final String route;
  final Object? arguments;

  const _RouteTarget(this.route, {this.arguments});
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _bootstrapApp();
  }

  Future<void> _bootstrapApp() async {
    await Future<void>.delayed(const Duration(seconds: 2));

    if (!mounted) {
      return;
    }

    final target = await _resolveNextRoute();
    if (!mounted) {
      return;
    }

    if (target.arguments != null) {
      Navigator.of(context).pushReplacementNamed(target.route, arguments: target.arguments);
    } else {
      Navigator.of(context).pushReplacementNamed(target.route);
    }
  }

  Future<_RouteTarget> _resolveNextRoute() async {
    try {
      final phoneNumber = await UserPreferences.getPhoneNumber();

      if (phoneNumber == null || phoneNumber.isEmpty) {
        return const _RouteTarget(AppRouter.welcome);
      }

      final profileCompleted = await UserPreferences.isProfileCompleted();
      if (!profileCompleted) {
        return _RouteTarget(AppRouter.profile, arguments: {'phoneNumber': phoneNumber});
      }

      final onboardingCompleted = await UserPreferences.isOnboardingCompleted();
      if (!onboardingCompleted) {
        return _RouteTarget(AppRouter.onboarding, arguments: {'phoneNumber': phoneNumber});
      }

      final cgmConnected = await UserPreferences.isCgmConnected();
      if (!cgmConnected) {
        return const _RouteTarget(AppRouter.cgmConnection);
      }

      return const _RouteTarget(AppRouter.dashboard);
    } catch (_) {
      // Fall back to welcome on any error
      return const _RouteTarget(AppRouter.welcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0B0F14), Color(0xFF10161E)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SplashLogo(),
              SizedBox(height: 20),
              CircularProgressIndicator(color: Color(0xFF21D4C3)),
              SizedBox(height: 16),
              Text(
                'Initializing CGM...',
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: const Color(0xFF161B22),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFF21D4C3).withOpacity(0.3)),
      ),
      child: const Icon(Icons.monitor_heart_rounded, color: Color(0xFF21D4C3), size: 44),
    );
  }
}

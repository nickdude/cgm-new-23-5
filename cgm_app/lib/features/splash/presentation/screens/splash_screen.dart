import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../app/config/env.dart';
import '../../../../app/router.dart';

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

    final nextRoute = await _resolveNextRoute();
    if (!mounted) {
      return;
    }

    Navigator.of(context).pushReplacementNamed(nextRoute);
  }

  Future<String> _resolveNextRoute() async {
    try {
      final response = await http.get(Uri.parse('${Env.apiBaseUrl}/api/app/bootstrap'));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        final splash = decoded is Map<String, dynamic> ? decoded['splash'] : null;
        final nextRoute = splash is Map<String, dynamic> ? splash['nextRoute'] : null;
        return _normalizeRoute(nextRoute);
      }
    } catch (_) {
      // Fall back to the local auth entry when the backend is unavailable.
    }

    return AppRouter.login;
  }

  String _normalizeRoute(dynamic nextRoute) {
    switch (nextRoute) {
      case '/welcome':
        return AppRouter.welcome;
      case '/onboarding':
        return AppRouter.onboarding;
      case '/dashboard':
        return AppRouter.dashboard;
      default:
        return AppRouter.welcome;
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

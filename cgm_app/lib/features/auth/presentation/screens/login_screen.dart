import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../app/config/env.dart';
import '../../../../app/router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _requestOtp() async {
    final phoneNumber = _phoneController.text.trim();
    if (phoneNumber.isEmpty) {
      _showSnackBar('Enter a mobile number to continue.');
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final response = await http.post(
        Uri.parse('${Env.apiBaseUrl}/api/auth/send-otp'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'phoneNumber': phoneNumber}),
      );

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic> ? decoded['message']?.toString() : null;
        throw Exception(message ?? 'Unable to create OTP.');
      }

      final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
      final debugOtp = data is Map<String, dynamic> ? data['otp']?.toString() : null;

      if (!mounted) {
        return;
      }

      Navigator.of(context).pushNamed(
        AppRouter.otp,
        arguments: {
          'phoneNumber': phoneNumber,
          'debugOtp': debugOtp,
        },
      );
    } catch (error) {
      if (mounted) {
        _showSnackBar(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(
                height: 360,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/signin/signin.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
                    const _HeroFade(),
                    Positioned(
                      top: 12,
                      left: 12,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pushReplacementNamed(AppRouter.welcome),
                        icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF1D232D)),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.75),
                          minimumSize: const Size(44, 44),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                child: Column(
                  children: [
                    const Text(
                      'Take control\nof your health',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF1D232D),
                        fontSize: 42,
                        height: 0.98,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Elevate your health and wellness',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF1D232D),
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 34),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          height: 68,
                          width: 112,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFE7E7E7)),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _IndiaFlag(),
                              SizedBox(width: 10),
                              Text(
                                '+91',
                                style: TextStyle(
                                  color: Color(0xFF1D232D),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 68,
                            child: TextField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(
                                color: Color(0xFF1D232D),
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Mobile Number',
                                hintStyle: const TextStyle(
                                  color: Color(0xFF7B7B7B),
                                  fontSize: 18,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(color: Color(0xFFE7E7E7)),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(color: Color(0xFFE7E7E7)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(color: Color(0xFF1D232D), width: 1.2),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Enter your phone number. We will send you a\nconfirmation code there',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF8D8D8D),
                        fontSize: 16,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 26),
                    SizedBox(
                      width: double.infinity,
                      height: 60,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _requestOtp,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF050505),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                              )
                            : const Text(
                                'Continue',
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      children: [
                        Expanded(child: Container(height: 1, color: const Color(0xFFEAEAEA))),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or continue with',
                            style: TextStyle(color: Color(0xFF666666), fontSize: 15),
                          ),
                        ),
                        Expanded(child: Container(height: 1, color: const Color(0xFFEAEAEA))),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _SocialCircle(icon: Icons.apple, iconColor: Colors.black),
                        SizedBox(width: 18),
                        _GoogleCircle(),
                        SizedBox(width: 18),
                        _FacebookCircle(),
                      ],
                    ),
                    const SizedBox(height: 36),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: _TermsText(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroFade extends StatelessWidget {
  const _HeroFade();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x14FFFFFF),
            Color(0x08FFFFFF),
            Color(0x00FFFFFF),
            Color(0xB8FFFFFF),
            Color(0xFFFFFFFF),
          ],
          stops: [0.0, 0.40, 0.64, 0.86, 1.0],
        ),
      ),
    );
  }
}

class _IndiaFlag extends StatelessWidget {
  const _IndiaFlag();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: ClipOval(
        child: Column(
          children: const [
            Expanded(child: ColoredBox(color: Color(0xFFFF9933))),
            Expanded(
              child: ColoredBox(
                color: Colors.white,
                child: Center(
                  child: Icon(Icons.circle, size: 8, color: Color(0xFF1A4E9A)),
                ),
              ),
            ),
            Expanded(child: ColoredBox(color: Color(0xFF138808))),
          ],
        ),
      ),
    );
  }
}

class _SocialCircle extends StatelessWidget {
  const _SocialCircle({required this.icon, required this.iconColor});

  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE9E9E9)),
      ),
      child: Icon(icon, color: iconColor, size: 28),
    );
  }
}

class _GoogleCircle extends StatelessWidget {
  const _GoogleCircle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE9E9E9)),
      ),
      child: const Center(
        child: Icon(Icons.g_mobiledata, color: Color(0xFF4285F4), size: 38),
      ),
    );
  }
}

class _FacebookCircle extends StatelessWidget {
  const _FacebookCircle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE9E9E9)),
      ),
      child: const Center(
        child: Icon(Icons.facebook, color: Color(0xFF1877F2), size: 30),
      ),
    );
  }
}

class _TermsText extends StatelessWidget {
  const _TermsText();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: const TextStyle(color: Color(0xFF333333), fontSize: 14, height: 1.45),
        children: [
          const TextSpan(text: 'By continuing, you agree to YoloMed app’s '),
          TextSpan(
            text: 'Terms & Conditions',
            style: TextStyle(
              color: const Color(0xFF0C6B74),
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
              decorationColor: const Color(0xFF0C6B74).withOpacity(0.6),
            ),
          ),
          const TextSpan(text: ' and '),
          TextSpan(
            text: 'Privacy Policy',
            style: TextStyle(
              color: const Color(0xFF0C6B74),
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
              decorationColor: const Color(0xFF0C6B74).withOpacity(0.6),
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
    );
  }
}

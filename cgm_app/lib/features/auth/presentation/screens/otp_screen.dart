import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../app/config/env.dart';
import '../../../../app/router.dart';
import '../../../../app/storage/user_preferences.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final TextEditingController _otpController = TextEditingController();
  bool _isSubmitting = false;
  bool _routeInitialized = false;
  String _phoneNumber = '';
  String? _debugOtp;
  String? _errorText;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_routeInitialized) {
      return;
    }

    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is Map<String, dynamic>) {
      _phoneNumber = arguments['phoneNumber']?.toString() ?? '';
      _debugOtp = arguments['debugOtp']?.toString();
    }

    _routeInitialized = true;
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      setState(() {
        _errorText = 'Enter the 6-digit OTP.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final response = await http.post(
        Uri.parse('${Env.apiBaseUrl}/api/auth/verify-otp'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phoneNumber': _phoneNumber,
          'otp': otp,
        }),
      );

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic> ? decoded['message']?.toString() : null;
        throw Exception(message ?? 'OTP verification failed.');
      }

      if (!mounted) {
        return;
      }

      await UserPreferences.setPhoneNumber(_phoneNumber);

      Navigator.of(context).pushReplacementNamed(
        AppRouter.profile,
        arguments: {
          'phoneNumber': _phoneNumber,
        },
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorText = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Future<void> _resendOtp() async {
    if (_phoneNumber.isEmpty) {
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final response = await http.post(
        Uri.parse('${Env.apiBaseUrl}/api/auth/send-otp'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({'phoneNumber': _phoneNumber}),
      );

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic> ? decoded['message']?.toString() : null;
        throw Exception(message ?? 'Unable to resend OTP.');
      }

      final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
      final debugOtp = data is Map<String, dynamic> ? data['otp']?.toString() : null;

      if (mounted) {
        setState(() {
          _debugOtp = debugOtp;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('OTP regenerated and stored on the server.')),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorText = error.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFF20252F)),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFF4F4F4),
                    minimumSize: const Size(44, 44),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Verify OTP',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF1D232D),
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'We have created and stored an OTP for +91 $_phoneNumber.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 16,
                  height: 1.35,
                ),
              ),
              if (_debugOtp != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6FBFB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD8ECEB)),
                  ),
                  child: Text(
                    'Development OTP: $_debugOtp',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF0C6B74),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              TextField(
                controller: _otpController,
                maxLength: 6,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 30,
                  letterSpacing: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1D232D),
                ),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: '------',
                  hintStyle: const TextStyle(
                    color: Color(0xFFC2C2C2),
                    fontSize: 28,
                    letterSpacing: 8,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF9F9F9),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFFE8E8E8)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: const BorderSide(color: Color(0xFF1D232D), width: 1.2),
                  ),
                ),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorText!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _verifyOtp,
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
                          'Verify & Continue',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _isSubmitting ? null : _resendOtp,
                child: const Text('Resend OTP'),
              ),
              const Spacer(),
              const Text(
                'After verification you will continue to onboarding.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8D8D8D), fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

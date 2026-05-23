import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../app/config/env.dart';
import '../../../../app/router.dart';
import '../../../../app/storage/user_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  bool _isSubmitting = false;
  bool _routeInitialized = false;
  bool _hasLoadedProfile = false;
  bool _profileExists = false;
  String _phoneNumber = '';
  String? _photoName;
  String? _photoBase64;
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
    }

    _routeInitialized = true;
    if (!_hasLoadedProfile) {
      _loadProfile();
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final file = await openFile(
      acceptedTypeGroups: [
        const XTypeGroup(
          label: 'images',
          extensions: ['jpg', 'jpeg', 'png', 'webp'],
        ),
      ],
    );

    if (file == null) {
      return;
    }

    final bytes = await file.readAsBytes();
    setState(() {
      _photoName = file.name;
      _photoBase64 = base64Encode(bytes);
    });
  }

  Future<void> _loadProfile() async {
    if (_phoneNumber.isEmpty) {
      return;
    }

    try {
      final response = await http.get(
        Uri.parse('${Env.apiBaseUrl}/api/users/profile/$_phoneNumber'),
      );

      if (response.statusCode == 404) {
        if (mounted) {
          setState(() {
            _hasLoadedProfile = true;
          });
          Navigator.of(context).pushReplacementNamed(
            AppRouter.onboarding,
            arguments: {
              'phoneNumber': _phoneNumber,
            },
          );
        }
        return;
      }

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic> ? decoded['message']?.toString() : null;
        throw Exception(message ?? 'Unable to load profile.');
      }

      final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
      if (data is Map<String, dynamic> && mounted) {
        setState(() {
          _profileExists = true;
          _fullNameController.text = data['fullName']?.toString() ?? '';
          _emailController.text = data['email']?.toString() ?? '';
          _photoName = data['photoName']?.toString();
          _photoBase64 = data['photoBase64']?.toString();
          _hasLoadedProfile = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _profileExists = false;
          _hasLoadedProfile = true;
        });
      }
    }
  }

  Future<void> _saveProfile() async {
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();

    if (fullName.isEmpty || email.isEmpty) {
      setState(() {
        _errorText = 'Enter your full name and email.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final uri = _profileExists
          ? Uri.parse('${Env.apiBaseUrl}/api/users/profile/$_phoneNumber')
          : Uri.parse('${Env.apiBaseUrl}/api/users/profile');

      final response = _profileExists
          ? await http.put(
              uri,
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'fullName': fullName,
                'email': email,
                'photoName': _photoName,
                'photoBase64': _photoBase64,
              }),
            )
          : await http.post(
              uri,
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'phoneNumber': _phoneNumber,
                'fullName': fullName,
                'email': email,
                'photoName': _photoName,
                'photoBase64': _photoBase64,
              }),
            );

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic> ? decoded['message']?.toString() : null;
        throw Exception(message ?? 'Unable to save profile.');
      }

      if (!mounted) {
        return;
      }

      await UserPreferences.setProfileCompleted(true);

      Navigator.of(context).pushReplacementNamed(
        AppRouter.onboarding,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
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
              const SizedBox(height: 16),
              Text(
                _profileExists ? 'Edit your profile' : 'Complete your profile',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF1D232D),
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Add your full name, email, and photo before onboarding.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: const Color(0xFF666666),
                  fontSize: 15,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 28),
              GestureDetector(
                onTap: _pickPhoto,
                child: Container(
                  height: 132,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F8F8),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFE8E8E8)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: const Color(0xFFEFF7F6),
                        child: Icon(
                          _photoBase64 == null ? Icons.camera_alt_rounded : Icons.check_rounded,
                          color: const Color(0xFF0C6B74),
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _photoName == null ? 'Upload photo' : _photoName!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF1D232D),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tap to choose a profile image',
                        style: TextStyle(color: Color(0xFF7B7B7B), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: _fullNameController,
                decoration: _fieldDecoration('Full Name'),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _fieldDecoration('Email'),
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorText!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                height: 58,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _saveProfile,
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
                      : Text(
                          _profileExists ? 'Update and Continue' : 'Save and Continue',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Onboarding questions and CGM connection will remain placeholder steps for now.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF8D8D8D), fontSize: 13, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF9F9F9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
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
    );
  }
}
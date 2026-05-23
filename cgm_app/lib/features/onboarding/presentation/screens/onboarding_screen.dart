import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../app/config/env.dart';
import '../../../../app/router.dart';
import '../../../../app/storage/user_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _diagnosisDateController = TextEditingController();
  final TextEditingController _hba1cController = TextEditingController();
  final TextEditingController _lowThresholdController = TextEditingController();
  final TextEditingController _highThresholdController = TextEditingController();

  final List<String> _diabetesTypes = const [
    'None',
    'Type 1 Diabetes',
    'Type 2 Diabetes',
    'Generational Diabetes',
    'Special Diabetes',
    'Others',
  ];
  final List<String> _glucoseUnits = const ['mg/dL', 'mmol/L'];
  final List<String> _cgmSensors = const [
    'Dexcom G7',
    'Dexcom G6',
    'Libre 3',
    'Libre 2',
    'Medtronic Guardian',
    'Eversense E3',
    'Other',
  ];
  final List<String> _medications = const [
    'Insulin — Rapid-acting',
    'Insulin — Long-acting',
    'Metformin',
    'GLP-1 Agonist (Semaglutide / Liraglutide)',
    'SGLT2 Inhibitor',
    'DPP-4 Inhibitor',
    'Sulfonylurea',
    'None',
  ];
  final List<String> _comorbidities = const [
    'Hypertension',
    'Chronic Kidney Disease (CKD)',
    'Non-Alcoholic Fatty Liver',
    'Dyslipidaemia',
    'Obesity (BMI ≥30)',
    'Thyroid Disorder',
    'None',
  ];
  final List<String> _activityLevels = const [
    'Little to no exercise',
    '1–3 days/week',
    '3–5 days/week',
    '6–7 days/week',
    'Twice daily / competitive training',
  ];
  final List<String> _dietaryPatterns = const [
    'Standard / Mixed',
    'Low Carb / Keto',
    'Intermittent Fasting',
    'Plant-Based',
    'Mediterranean',
    'Other',
  ];

  bool _isSubmitting = false;
  bool _routeInitialized = false;
  bool _onboardingExists = false;
  bool _loaded = false;
  String _phoneNumber = '';
  String? _errorText;
  String? _selectedTypeOfDiabetes;
  String? _selectedGlucoseUnit;
  String? _selectedCgmSensor;
  String? _selectedActivityLevel;
  String? _selectedDietaryPattern;
  final Set<String> _selectedMedications = <String>{};
  final Set<String> _selectedComorbidities = <String>{};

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
    _loadOnboarding();
  }

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    _diagnosisDateController.dispose();
    _hba1cController.dispose();
    _lowThresholdController.dispose();
    _highThresholdController.dispose();
    super.dispose();
  }

  Future<void> _loadOnboarding() async {
    if (_phoneNumber.isEmpty) {
      if (mounted) {
        setState(() {
          _loaded = true;
        });
      }
      return;
    }

    try {
      final response = await http.get(Uri.parse('${Env.apiBaseUrl}/api/users/onboarding/$_phoneNumber'));
      if (response.statusCode == 404) {
        if (mounted) {
          setState(() {
            _onboardingExists = false;
            _loaded = true;
          });
        }
        return;
      }

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic> ? decoded['message']?.toString() : null;
        throw Exception(message ?? 'Unable to load onboarding data.');
      }

      final data = decoded is Map<String, dynamic> ? decoded['data'] : null;
      if (data is Map<String, dynamic> && mounted) {
        setState(() {
          _onboardingExists = true;
          _weightController.text = data['weight']?.toString() ?? '';
          _heightController.text = data['height']?.toString() ?? '';
          _selectedTypeOfDiabetes = data['typeOfDiabetes']?.toString();
          _diagnosisDateController.text = data['diagnosisDate']?.toString() ?? '';
          _selectedGlucoseUnit = data['glucoseUnit']?.toString();
          _selectedCgmSensor = data['cgmSensor']?.toString();
          _hba1cController.text = data['hba1cAtBaseline']?.toString() ?? '';
          _lowThresholdController.text = data['lowThreshold']?.toString() ?? '';
          _highThresholdController.text = data['highThreshold']?.toString() ?? '';
          _selectedMedications
            ..clear()
            ..addAll((data['medications'] as List?)?.map((value) => value.toString()) ?? const []);
          _selectedComorbidities
            ..clear()
            ..addAll((data['comorbidities'] as List?)?.map((value) => value.toString()) ?? const []);
          _selectedActivityLevel = data['activityLevel']?.toString();
          _selectedDietaryPattern = data['dietaryPattern']?.toString();
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loaded = true;
          _onboardingExists = false;
        });
      }
    }
  }

  Future<void> _pickDiagnosisDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );

    if (selectedDate == null) {
      return;
    }

    setState(() {
      _diagnosisDateController.text =
          '${selectedDate.year.toString().padLeft(4, '0')}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
    });
  }

  Future<void> _saveOnboarding() async {
    if (_phoneNumber.isEmpty) {
      setState(() {
        _errorText = 'Missing phone number. Please return to login.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final response = await http.put(
        Uri.parse('${Env.apiBaseUrl}/api/users/onboarding/$_phoneNumber'),
        headers: const {'Content-Type': 'application/json'},
        body: jsonEncode({
          'weight': _weightController.text.trim(),
          'height': _heightController.text.trim(),
          'typeOfDiabetes': _selectedTypeOfDiabetes,
          'diagnosisDate': _diagnosisDateController.text.trim(),
          'glucoseUnit': _selectedGlucoseUnit,
          'cgmSensor': _selectedCgmSensor,
          'hba1cAtBaseline': _hba1cController.text.trim(),
          'lowThreshold': _lowThresholdController.text.trim(),
          'highThreshold': _highThresholdController.text.trim(),
          'medications': _selectedMedications.toList(),
          'comorbidities': _selectedComorbidities.toList(),
          'activityLevel': _selectedActivityLevel,
          'dietaryPattern': _selectedDietaryPattern,
        }),
      );

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = decoded is Map<String, dynamic> ? decoded['message']?.toString() : null;
        throw Exception(message ?? 'Unable to save onboarding data.');
      }

      if (!mounted) {
        return;
      }

      await UserPreferences.setOnboardingCompleted(true);

      Navigator.of(context).pushReplacementNamed(AppRouter.cgmConnection);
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

  void _toggleSelection(Set<String> items, String value) {
    setState(() {
      if (items.contains(value)) {
        items.remove(value);
      } else {
        items.add(value);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = _onboardingExists ? 'Edit onboarding' : 'Complete onboarding';

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: !_loaded
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF050505)))
            : SingleChildScrollView(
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
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF1D232D),
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Answer a few questions so we can personalize your CGM experience.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF666666), fontSize: 15, height: 1.35),
                    ),
                    const SizedBox(height: 24),
                    _sectionCard(
                      title: 'Body details',
                      child: Column(
                        children: [
                          _textField(_weightController, 'Weight'),
                          const SizedBox(height: 12),
                          _textField(_heightController, 'Height'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'Type of Diabetes',
                      child: Column(
                        children: _diabetesTypes
                            .map(
                              (value) => _choiceTile(
                                label: value,
                                selected: _selectedTypeOfDiabetes == value,
                                onTap: () => setState(() => _selectedTypeOfDiabetes = value),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'Date of Diagnosis',
                      child: GestureDetector(
                        onTap: _pickDiagnosisDate,
                        child: AbsorbPointer(
                          child: _textField(_diagnosisDateController, 'YYYY-MM-DD', suffixIcon: Icons.calendar_month_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'Glucose Unit',
                      child: Column(
                        children: _glucoseUnits
                            .map(
                              (value) => _choiceTile(
                                label: value,
                                selected: _selectedGlucoseUnit == value,
                                onTap: () => setState(() => _selectedGlucoseUnit = value),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'CGM Sensor',
                      child: Column(
                        children: _cgmSensors
                            .map(
                              (value) => _choiceTile(
                                label: value,
                                selected: _selectedCgmSensor == value,
                                onTap: () => setState(() => _selectedCgmSensor = value),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'HbA1c at Baseline',
                      child: _textField(_hba1cController, 'Enter reading'),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'Target Glucose Range',
                      child: Column(
                        children: [
                          _textField(_lowThresholdController, 'Low Threshold'),
                          const SizedBox(height: 12),
                          _textField(_highThresholdController, 'High Threshold'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'Current Medications',
                      subtitle: 'Select all medications you are currently taking.',
                      child: Column(
                        children: _medications
                            .map(
                              (value) => _choiceTile(
                                label: value,
                                selected: _selectedMedications.contains(value),
                                multiSelect: true,
                                onTap: () => _toggleSelection(_selectedMedications, value),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'Comorbidities',
                      subtitle: 'Do you have any of the following conditions?',
                      child: Column(
                        children: _comorbidities
                            .map(
                              (value) => _choiceTile(
                                label: value,
                                selected: _selectedComorbidities.contains(value),
                                multiSelect: true,
                                onTap: () => _toggleSelection(_selectedComorbidities, value),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'Activity Level',
                      subtitle: 'How physically active are you on a typical week?',
                      child: Column(
                        children: _activityLevels
                            .map(
                              (value) => _choiceTile(
                                label: value,
                                selected: _selectedActivityLevel == value,
                                onTap: () => setState(() => _selectedActivityLevel = value),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionCard(
                      title: 'Dietary Pattern',
                      subtitle: 'Which best describes your current eating pattern?',
                      child: Column(
                        children: _dietaryPatterns
                            .map(
                              (value) => _choiceTile(
                                label: value,
                                selected: _selectedDietaryPattern == value,
                                onTap: () => setState(() => _selectedDietaryPattern = value),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    if (_errorText != null) ...[
                      const SizedBox(height: 14),
                      Text(
                        _errorText!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.redAccent),
                      ),
                    ],
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _saveOnboarding,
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
                                _onboardingExists ? 'Update and Continue' : 'Save and Continue',
                                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                              ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'You can edit these answers later from your profile flow.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF8D8D8D), fontSize: 13, height: 1.4),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _sectionCard({required String title, Widget? child, String? subtitle}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F8F8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE8E8E8)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1D232D))),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(color: Color(0xFF666666), fontSize: 14, height: 1.35)),
          ],
          if (child != null) ...[
            const SizedBox(height: 14),
            child,
          ],
        ],
      ),
    );
  }

  Widget _textField(TextEditingController controller, String hint, {IconData? suffixIcon}) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        suffixIcon: suffixIcon == null ? null : Icon(suffixIcon, color: const Color(0xFF777777)),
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
      ),
    );
  }

  Widget _choiceTile({required String label, required bool selected, required VoidCallback onTap, bool multiSelect = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? const Color(0xFF1D232D) : const Color(0xFFE7E7E7)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: Color(0xFF1D232D), fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ),
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  color: selected ? const Color(0xFF1D232D) : Colors.transparent,
                  border: Border.all(color: selected ? const Color(0xFF1D232D) : const Color(0xFFD8D8D8)),
                ),
                child: selected ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

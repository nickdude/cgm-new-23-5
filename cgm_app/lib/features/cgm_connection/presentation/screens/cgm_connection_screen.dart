import 'package:flutter/material.dart';

import '../../../../app/router.dart';

class CgmConnectionScreen extends StatelessWidget {
  const CgmConnectionScreen({super.key});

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
              const SizedBox(height: 24),
              const Text(
                'Connect CGM',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF1D232D),
                  fontSize: 34,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Connection steps will be added here next. This is a placeholder page for now.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF666666), fontSize: 15, height: 1.35),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F8F8),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE8E8E8)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Next steps', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    SizedBox(height: 10),
                    Text('• Pair your sensor'),
                    SizedBox(height: 6),
                    Text('• Confirm warm-up period'),
                    SizedBox(height: 6),
                    Text('• Start streaming readings to the dashboard'),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                height: 58,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pushReplacementNamed(AppRouter.dashboard),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF050505),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Continue to Dashboard',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

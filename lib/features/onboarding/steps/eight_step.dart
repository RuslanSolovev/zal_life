// features/onboarding/steps/height_step.dart
// Экран 4 · Рост: вертикальная линейка справа, крупная цифра слева.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/ruler_picker.dart';

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const sage = Color(0xFF5C9975);
}

class HeightStep extends StatelessWidget {
  final OnboardingController controller;

  const HeightStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    return OnboardingScaffold(
      controller: controller,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 10, 8),
        child: Column(
          children: [
            const Spacer(),
            Expanded(
              child: RulerPicker(
                value: draft.heightCm,
                onChanged: (v) =>
                    controller.update((d) => d.heightCm = v),
                min: 120,
                max: 220,
                step: 1,
                majorEvery: 10,
                unit: 'см',
                fractionDigits: 0,
                orientation: RulerOrientation.vertical,
                buttonStep: 1,
                pixelsPerStep: 7,
                rulerExtent: 96,
                accent: _Zal.forest,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.straight_rounded,
                  size: 14,
                  color: _Zal.muted,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Рост участвует в BMI и расчёте нормы калорий',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}
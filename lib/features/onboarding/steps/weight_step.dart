// features/onboarding/steps/weight_step.dart
// Экран 5 · Вес: горизонтальная линейка 0.1 кг + живая BMI-карточка.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/onboarding_draft.dart';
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
  static const blue = Color(0xFF7296C6);
  static const yellow = Color(0xFFC49B42);
  static const rose = Color(0xFFD77D82);
}

class WeightStep extends StatelessWidget {
  final OnboardingController controller;

  const WeightStep({super.key, required this.controller});

  Color _bmiColor(double v) {
    if (v < 18.5) return _Zal.blue;
    if (v < 25) return _Zal.sage;
    if (v < 30) return _Zal.yellow;
    return _Zal.rose;
  }

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            RulerPicker(
              value: draft.weightKg,
              onChanged: (v) => controller.update((d) => d.weightKg = v),
              min: 35,
              max: 200,
              step: 0.1,
              majorEvery: 10,
              unit: 'кг',
              fractionDigits: 1,
              buttonStep: 0.5,
              pixelsPerStep: 6,
              rulerExtent: 112,
              accent: _Zal.forest,
            ),
            const SizedBox(height: 28),
            _bmiCard(draft),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: _Zal.muted,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'BMI — ориентир, норма 18.5–25. '
                        'Цель по калориям увидишь на следующем шаге.',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _bmiCard(OnboardingDraft d) {
    final c = _bmiColor(d.bmi);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF344333).withOpacity(.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.withOpacity(.13),
              shape: BoxShape.circle,
              border: Border.all(color: c.withOpacity(.4)),
            ),
            child: Text(
              d.bmi.toStringAsFixed(1),
              style: GoogleFonts.manrope(
                color: c,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ИНДЕКС МАССЫ ТЕЛА',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  d.bmiZone,
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'при росте ${d.heightCm.round()} см',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _zoneScale(d.bmi, c),
        ],
      ),
    );
  }

  Widget _zoneScale(double bmi, Color c) {
    final t = ((bmi - 15) / 20).clamp(0.0, 1.0);
    return SizedBox(
      width: 74,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  gradient: const LinearGradient(
                    colors: [_Zal.blue, _Zal.sage, _Zal.yellow, _Zal.rose],
                    stops: [0, .3, .6, .9],
                  ),
                ),
              ),
              Positioned(
                left: t * 62,
                top: -3,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: c, width: 2.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '15',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 7,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '35',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 7,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
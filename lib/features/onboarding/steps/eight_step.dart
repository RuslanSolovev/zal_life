// features/onboarding/steps/height_step.dart
// Экран · Рост: крупная цифра + вертикальная линейка.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/ruler_picker.dart';

class _Zal {
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const line = Color(0xFFEBEDE6);
  static const forest = Color(0xFF2A3B2E);
  static const sage = Color(0xFF7BA184);
}

class HeightStep extends StatelessWidget {
  final OnboardingController controller;

  const HeightStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 20, 16, 24),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduce ? 0 : 420),
          curve: Curves.easeOutCubic,
          builder: (_, t, __) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 14 * (1 - t)),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  _HeightHero(
                    heightCm: draft.heightCm,
                    reduce: reduce,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      controller.update((d) => d.heightCm = v);
                    },
                  ),
                  const SizedBox(height: 40),
                  _HintCard(reduce: reduce),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeightHero extends StatelessWidget {
  final double heightCm;
  final bool reduce;
  final ValueChanged<double> onChanged;

  const _HeightHero({
    required this.heightCm,
    required this.reduce,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ТВОЙ РОСТ',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: heightCm),
                    duration: Duration(milliseconds: reduce ? 0 : 240),
                    curve: Curves.easeOutCubic,
                    builder: (_, val, __) => Text(
                      val.round().toString(),
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 88,
                        fontWeight: FontWeight.w800,
                        height: 0.85,
                        letterSpacing: -4.5,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16, left: 6),
                    child: Text(
                      'см',
                      style: GoogleFonts.manrope(
                        color: _Zal.muted,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.3,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(
          width: 120,
          height: 300,
          child: Stack(
            alignment: Alignment.centerRight,
            children: [
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 1,
                child: Container(color: _Zal.line),
              ),
              RulerPicker(
                value: heightCm,
                onChanged: onChanged,
                min: 120,
                max: 220,
                step: 1,
                majorEvery: 10,
                unit: 'см',
                fractionDigits: 0,
                orientation: RulerOrientation.vertical,
                buttonStep: 1,
                pixelsPerStep: 8,
                rulerExtent: 110,
                accent: _Zal.forest,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HintCard extends StatelessWidget {
  final bool reduce;

  const _HintCard({required this.reduce});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _Zal.sage.withOpacity(.10),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.straight_rounded,
              size: 15,
              color: _Zal.sage,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Зачем это нужно?',
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Рост участвует в формуле Mifflin-St Jeor для точного '
                      'расчёта базового обмена и индекса массы тела.',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 10.5,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
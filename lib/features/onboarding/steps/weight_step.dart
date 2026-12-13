// features/onboarding/steps/weight_step.dart
// Экран · Вес: горизонтальная линейка 0.1 кг + живая BMI-карточка.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/onboarding_draft.dart';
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
  static const blue = Color(0xFF8CA6C9);
  static const yellow = Color(0xFFC9A94E);
  static const rose = Color(0xFFD4878A);
}

class WeightStep extends StatelessWidget {
  final OnboardingController controller;

  const WeightStep({super.key, required this.controller});

  Color _bmiColor(double v) {
    if (v == 0) return _Zal.muted;
    if (v < 18.5) return _Zal.blue;
    if (v < 25) return _Zal.sage;
    if (v < 30) return _Zal.yellow;
    return _Zal.rose;
  }

  String _bmiZoneText(double v) {
    if (v == 0) return 'Укажите рост';
    if (v < 18.5) return 'Ниже нормы';
    if (v < 25) return 'В пределах нормы';
    if (v < 30) return 'Выше нормы';
    return 'Значительно выше нормы';
  }

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduce ? 0 : 420),
          curve: Curves.easeOutCubic,
          builder: (_, t, __) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - t)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const _SectionLabel('Вес'),
                  const SizedBox(height: 14),
                  RulerPicker(
                    value: draft.weightKg,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      controller.update((d) => d.weightKg = v);
                    },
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
                  const SizedBox(height: 32),
                  _BmiCard(
                    draft: draft,
                    reduce: reduce,
                    bmiColor: _bmiColor,
                    bmiZoneText: _bmiZoneText,
                  ),
                  const SizedBox(height: 22),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: _Zal.muted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'BMI — это ориентир. Норма 18.5–25. Точную '
                              'цель по калориям рассчитаем на следующем шаге.',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 10.5,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: GoogleFonts.inter(
      color: _Zal.muted,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.8,
    ),
  );
}

class _BmiCard extends StatelessWidget {
  final OnboardingDraft draft;
  final bool reduce;
  final Color Function(double) bmiColor;
  final String Function(double) bmiZoneText;

  const _BmiCard({
    required this.draft,
    required this.reduce,
    required this.bmiColor,
    required this.bmiZoneText,
  });

  @override
  Widget build(BuildContext context) {
    final c = bmiColor(draft.bmi);
    final dur = Duration(milliseconds: reduce ? 0 : 300);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: draft.bmi),
                duration: Duration(milliseconds: reduce ? 0 : 400),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: c.withOpacity(.10),
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    val == 0 ? '—' : val.toStringAsFixed(1),
                    style: GoogleFonts.manrope(
                      color: c,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      height: 1,
                      letterSpacing: -.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ИНДЕКС МАССЫ ТЕЛА',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    AnimatedSwitcher(
                      duration: dur,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: child,
                      ),
                      child: Text(
                        bmiZoneText(draft.bmi),
                        key: ValueKey(draft.bmiZone),
                        style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      draft.heightCm > 0
                          ? 'при росте ${draft.heightCm.round()} см'
                          : 'рост не указан',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          _ZoneScale(bmi: draft.bmi, color: c, reduce: reduce),
        ],
      ),
    );
  }
}

class _ZoneScale extends StatelessWidget {
  final double bmi;
  final Color color;
  final bool reduce;

  const _ZoneScale({
    required this.bmi,
    required this.color,
    required this.reduce,
  });

  @override
  Widget build(BuildContext context) {
    final t = ((bmi - 15) / 20).clamp(0.0, 1.0);
    final dur = Duration(milliseconds: reduce ? 0 : 300);

    return LayoutBuilder(builder: (ctx, cons) {
      final w = cons.maxWidth;
      final trackW = w - 20;
      final indicatorLeft = 10 + (t * trackW);

      return Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 10,
                right: 10,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: const LinearGradient(
                      colors: [_Zal.blue, _Zal.sage, _Zal.yellow, _Zal.rose],
                      stops: [0.0, 0.175, 0.5, 0.75],
                    ),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: dur,
                curve: Curves.easeOutCubic,
                left: indicatorLeft - 6,
                top: -3,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _scaleLabel('15'),
              _scaleLabel('25'),
              _scaleLabel('35'),
            ],
          ),
        ],
      );
    });
  }

  Widget _scaleLabel(String text) => Text(
    text,
    style: GoogleFonts.inter(
      color: _Zal.muted,
      fontSize: 9,
      fontWeight: FontWeight.w500,
    ),
  );
}
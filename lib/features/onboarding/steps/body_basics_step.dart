// features/onboarding/steps/body_basics_step.dart
// Экран 3 · Пол и возраст: уточняют BMR (Mifflin-St Jeor).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  static const peach = Color(0xFFC98760);
}

class BodyBasicsStep extends StatefulWidget {
  final OnboardingController controller;

  const BodyBasicsStep({super.key, required this.controller});

  @override
  State<BodyBasicsStep> createState() => _BodyBasicsStepState();
}

class _BodyBasicsStepState extends State<BodyBasicsStep> {
  @override
  void initState() {
    super.initState();
    // Линейке нужно число: если возраст не задан — ставим нейтральные 30.
    if (widget.controller.draft.age == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.controller.update((d) => d.age = 30);
        }
      });
    }
  }

  void _pickGender(OnboardingGender g) {
    HapticFeedback.selectionClick();
    widget.controller.update((d) {
      d.gender = d.gender == g ? null : g;
    });
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.controller.draft;
    return OnboardingScaffold(
      controller: widget.controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _genderCard(
                    OnboardingGender.male,
                    '♂',
                    'Мужской',
                    'поправка BMR +5',
                    _Zal.blue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _genderCard(
                    OnboardingGender.female,
                    '♀',
                    'Женский',
                    'поправка BMR −161',
                    _Zal.peach,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Text(
              'ВОЗРАСТ',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            RulerPicker(
              value: (draft.age ?? 30).toDouble(),
              onChanged: (v) =>
                  widget.controller.update((d) => d.age = v.round()),
              min: 14,
              max: 90,
              step: 1,
              majorEvery: 10,
              unit: 'лет',
              fractionDigits: 0,
              buttonStep: 1,
              pixelsPerStep: 9,
              rulerExtent: 104,
              accent: _Zal.forest,
            ),
            const SizedBox(height: 22),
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
                    'Пол и возраст уточняют базовый обмен. '
                        'Можно пропустить — возьмём среднюю поправку.',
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

  Widget _genderCard(
      OnboardingGender g,
      String symbol,
      String title,
      String sub,
      Color accent,
      ) {
    final selected = widget.controller.draft.gender == g;
    return GestureDetector(
      onTap: () => _pickGender(g),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(.12) : _Zal.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? accent : _Zal.line,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF344333).withOpacity(.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withOpacity(selected ? .2 : .1),
                shape: BoxShape.circle,
                border: Border.all(color: accent.withOpacity(.35)),
              ),
              child: Text(
                symbol,
                style: GoogleFonts.manrope(
                  color: accent,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              sub,
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 9.5,
              ),
            ),
            const SizedBox(height: 9),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: selected ? 1 : 0,
              child: Icon(
                Icons.check_circle_rounded,
                size: 17,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// features/onboarding/steps/goal_step.dart
// Экран 6 · Цель: сушка/поддержание/набор + тренировок в неделю + ккал.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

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

Color _goalAccent(OnboardingGoal g) {
  switch (g) {
    case OnboardingGoal.cut:
      return _Zal.peach;
    case OnboardingGoal.maintain:
      return _Zal.sage;
    case OnboardingGoal.bulk:
      return _Zal.blue;
  }
}

String _goalSub(OnboardingGoal g) {
  switch (g) {
    case OnboardingGoal.cut:
      return 'дефицит ≈ 15% · уходим в рельеф';
    case OnboardingGoal.maintain:
      return 'баланс · держим форму и энергию';
    case OnboardingGoal.bulk:
      return 'профицит ≈ 10% · растим мышцы';
  }
}

class GoalStep extends StatelessWidget {
  final OnboardingController controller;

  const GoalStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            for (final g in OnboardingGoal.values) ...[
              _goalCard(g),
              const SizedBox(height: 9),
            ],
            const SizedBox(height: 18),
            _label('ТРЕНИРОВОК В НЕДЕЛЮ'),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(8, (i) => _weekChip(i)),
            ),
            const SizedBox(height: 22),
            _kcalCard(context, d),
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
                    'Норма уедет в цели питания сразу после сборки дня',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10.5,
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

  Widget _label(String t) => Text(
    t,
    style: GoogleFonts.inter(
      color: _Zal.muted,
      fontSize: 9,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.4,
    ),
  );

  Widget _goalCard(OnboardingGoal g) {
    final selected = controller.draft.goal == g;
    final accent = _goalAccent(g);
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        controller.update((d) => d.goal = g);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(.10) : _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? accent : _Zal.line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withOpacity(.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                g.emoji,
                style: const TextStyle(fontSize: 19),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    g.title,
                    style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _goalSub(g),
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: selected ? 1 : 0,
              child: Icon(
                Icons.check_circle_rounded,
                color: accent,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _weekChip(int i) {
    final selected = controller.draft.workoutsPerWeek == i;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        controller.update((d) => d.workoutsPerWeek = i);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _Zal.forest : _Zal.paper,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? _Zal.forest : _Zal.line,
          ),
        ),
        child: Text(
          '$i',
          style: GoogleFonts.manrope(
            color: selected ? _Zal.canvas : _Zal.ink,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _kcalCard(BuildContext context, OnboardingDraft d) {
    final auto = d.kcalTarget == null;
    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                color: _Zal.peach,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'НОРМА КАЛОРИЙ',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
              Text(
                '${d.kcalGoal}',
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 26,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.2,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                'ккал',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'BMR ${d.bmr} × активность '
                '${d.activityFactor.toStringAsFixed(2)} × цель '
                '${d.goal.kcalMultiplier.toStringAsFixed(2)}',
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 9.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Авто-расчёт',
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Switch.adaptive(
                value: auto,
                activeColor: _Zal.sage,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  controller.update((d) => d.kcalTarget = null);
                },
              ),
            ],
          ),
          if (!auto)
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 7,
                ),
                overlayShape: const RoundSliderOverlayShape(
                  overlayRadius: 14,
                ),
              ),
              child: Slider(
                value: (d.kcalTarget ?? d.suggestedKcal)
                    .clamp(1200.0, 4000.0)
                    .toDouble(),
                min: 1200,
                max: 4000,
                divisions: 56,
                activeColor: _Zal.peach,
                inactiveColor: _Zal.line,
                onChanged: (v) => controller.update(
                      (d) => d.kcalTarget = v.round() ~/ 10 * 10,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
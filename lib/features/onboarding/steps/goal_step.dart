// features/onboarding/steps/goal_step.dart
// Экран · Цель: сушка/поддержание/набор + тренировки + ккал.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

class _Zal {
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const line = Color(0xFFEBEDE6);
  static const forest = Color(0xFF2A3B2E);
  static const lime = Color(0xFFD6E99E);
  static const sage = Color(0xFF7BA184);
  static const blue = Color(0xFF8CA6C9);
  static const peach = Color(0xFFC89272);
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
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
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
                  const _SectionLabel('Твоя цель'),
                  const SizedBox(height: 14),
                  for (final g in OnboardingGoal.values) ...[
                    _GoalCard(
                      goal: g,
                      selected: d.goal == g,
                      reduce: reduce,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.update((dd) => dd.goal = g);
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 28),
                  const _SectionLabel('Тренировок в неделю'),
                  const SizedBox(height: 14),
                  _WorkoutChips(
                    current: d.workoutsPerWeek,
                    reduce: reduce,
                    onTap: (i) {
                      HapticFeedback.selectionClick();
                      controller.update((dd) => dd.workoutsPerWeek = i);
                    },
                  ),
                  const SizedBox(height: 28),
                  _KcalCard(
                    draft: d,
                    reduce: reduce,
                    onToggleAuto: () {
                      HapticFeedback.selectionClick();
                      controller.update((dd) => dd.kcalTarget = null);
                    },
                    onSliderChange: (v) {
                      controller.update(
                            (dd) => dd.kcalTarget = (v.round() ~/ 50) * 50,
                      );
                    },
                  ),
                  const SizedBox(height: 20),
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

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.inter(
        color: _Zal.muted,
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.8,
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  final OnboardingGoal goal;
  final bool selected;
  final bool reduce;
  final VoidCallback onTap;

  const _GoalCard({
    required this.goal,
    required this.selected,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _goalAccent(goal);
    final dur = Duration(milliseconds: reduce ? 0 : 200);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? accent.withOpacity(.06) : _Zal.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? accent.withOpacity(.55) : _Zal.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withOpacity(.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(goal.emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _goalSub(goal),
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedScale(
                duration: dur,
                curve: Curves.easeOutCubic,
                scale: selected ? 1.0 : 0.0,
                child: Icon(
                  Icons.check_circle_rounded,
                  color: accent,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkoutChips extends StatelessWidget {
  final int current;
  final bool reduce;
  final ValueChanged<int> onTap;

  const _WorkoutChips({
    required this.current,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(8, (i) {
        final selected = current == i;
        final dur = Duration(milliseconds: reduce ? 0 : 160);
        return Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onTap(i),
            child: AnimatedContainer(
              duration: dur,
              curve: Curves.easeOutCubic,
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? _Zal.ink : _Zal.paper,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? _Zal.ink : _Zal.line,
                ),
              ),
              child: Text(
                '$i',
                style: GoogleFonts.manrope(
                  color: selected ? _Zal.lime : _Zal.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _KcalCard extends StatelessWidget {
  final OnboardingDraft draft;
  final bool reduce;
  final VoidCallback onToggleAuto;
  final ValueChanged<double> onSliderChange;

  const _KcalCard({
    required this.draft,
    required this.reduce,
    required this.onToggleAuto,
    required this.onSliderChange,
  });

  @override
  Widget build(BuildContext context) {
    final auto = draft.kcalTarget == null;
    final dur = Duration(milliseconds: reduce ? 0 : 240);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  'НОРМА КАЛОРИЙ',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: draft.kcalGoal.toDouble()),
                duration: Duration(milliseconds: reduce ? 0 : 400),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => Text(
                  '${val.round()}',
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 32,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.6,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  'ккал',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Авто-расчёт по формуле',
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Switch.adaptive(
                value: auto,
                activeColor: _Zal.sage,
                onChanged: (_) => onToggleAuto(),
              ),
            ],
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 8,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 14,
                    ),
                    activeTrackColor: _Zal.ink,
                    inactiveTrackColor: _Zal.line,
                    thumbColor: _Zal.paper,
                    overlayColor: _Zal.ink.withOpacity(.06),
                  ),
                  child: Slider(
                    value: (draft.kcalTarget ?? draft.suggestedKcal)
                        .clamp(1200.0, 4000.0)
                        .toDouble(),
                    min: 1200,
                    max: 4000,
                    divisions: 56,
                    onChanged: onSliderChange,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '1200',
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '4000',
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            crossFadeState:
            auto ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            duration: dur,
            sizeCurve: Curves.easeOutCubic,
          ),
        ],
      ),
    );
  }
}

class _HintCard extends StatelessWidget {
  final bool reduce;
  const _HintCard({required this.reduce});

  @override
  Widget build(BuildContext context) {
    return Row(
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
            'Эта норма уедет в цели питания и будет использована для '
                'расчёта макронутриентов сразу после сборки дня.',
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 10.5,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
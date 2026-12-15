// features/onboarding/steps/goal_step.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';

Color _goalAccent(OnboardingGoal g) {
  switch (g) {
    case OnboardingGoal.cut:      return ZalTokens.peach;
    case OnboardingGoal.maintain: return ZalTokens.sage;
    case OnboardingGoal.bulk:     return ZalTokens.blue;
  }
}

String _goalSub(OnboardingGoal g) {
  switch (g) {
    case OnboardingGoal.cut:      return 'дефицит ≈ 15% · уходим в рельеф';
    case OnboardingGoal.maintain: return 'баланс · держим форму и энергию';
    case OnboardingGoal.bulk:     return 'профицит ≈ 10% · растим мышцы';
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
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: GoogleFonts.inter(
      color: ZalTokens.muted,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.8,
    ),
  );
}

// ============================================================
// GOAL CARD — дышит
// ============================================================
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
    final dur = Duration(milliseconds: reduce ? 0 : 220);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          decoration: BoxDecoration(
            color: selected ? accent.withOpacity(.06) : ZalTokens.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? accent.withOpacity(.55)
                  : ZalTokens.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: dur,
                curve: Curves.easeOutCubic,
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withOpacity(selected ? .16 : .10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  goal.emoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: GoogleFonts.manrope(
                        color: ZalTokens.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _goalSub(goal),
                      style: GoogleFonts.inter(
                        color: ZalTokens.muted,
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
                  size: 22,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// WORKOUT CHIPS
// ============================================================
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
                color: selected ? ZalTokens.ink : ZalTokens.paper,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? ZalTokens.ink : ZalTokens.line,
                ),
              ),
              child: Text(
                '$i',
                style: GoogleFonts.manrope(
                  color: selected ? ZalTokens.lime : ZalTokens.ink,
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

// ============================================================
// KCAL CARD — крупная цифра
// ============================================================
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
        color: ZalTokens.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZalTokens.line),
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
                    color: ZalTokens.muted,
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
                    color: ZalTokens.ink,
                    fontSize: 42,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -2.0,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'ккал',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 12,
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
                    color: ZalTokens.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Switch.adaptive(
                value: auto,
                activeColor: ZalTokens.sage,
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
                    activeTrackColor: ZalTokens.ink,
                    inactiveTrackColor: ZalTokens.line,
                    thumbColor: ZalTokens.paper,
                    overlayColor: ZalTokens.ink.withOpacity(.06),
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
                          color: ZalTokens.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '4000',
                        style: GoogleFonts.inter(
                          color: ZalTokens.muted,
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
            color: ZalTokens.muted,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Эта норма уедет в цели питания и будет использована для '
                'расчёта макронутриентов сразу после сборки дня.',
            style: GoogleFonts.inter(
              color: ZalTokens.muted,
              fontSize: 10.5,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
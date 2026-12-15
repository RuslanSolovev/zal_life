// features/onboarding/steps/anchors_step.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/ui/widgets/day_time_picker.dart';
import '../../nutrition/models/nutrition_models.dart';
import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';

Color _mealColor(MealType m) {
  switch (m) {
    case MealType.breakfast: return ZalTokens.yellow;
    case MealType.snack1:    return ZalTokens.sage;
    case MealType.lunch:     return ZalTokens.peach;
    case MealType.snack2:    return ZalTokens.blue;
    case MealType.dinner:    return ZalTokens.rose;
    case MealType.other:     return ZalTokens.muted;
  }
}

class _RibbonMark {
  final String emoji;
  final double frac;
  final Color accent;
  final VoidCallback onTap;
  const _RibbonMark(this.emoji, this.frac, this.accent, this.onTap);
}

class AnchorsStep extends StatelessWidget {
  final OnboardingController controller;

  const AnchorsStep({super.key, required this.controller});

  String _fmt(int min) =>
      '${formatDayMinutes(min % 1440)}${min >= 1440 ? '⁺¹' : ''}';

  Future<void> _pickMeal(BuildContext context, MealType m) async {
    final d = controller.draft;
    HapticFeedback.selectionClick();
    final r = await showDayTimePicker(
      context,
      initialMin: d.mealAnchors[m] ?? OnboardingDraft.defaultAnchors[m]!,
      title: m.displayName,
    );
    if (r != null) {
      controller.update((dd) => dd.mealAnchors[m] = r);
    }
  }

  Future<void> _pickWorkout(BuildContext context) async {
    HapticFeedback.selectionClick();
    final r = await showDayTimePicker(
      context,
      initialMin: controller.draft.workoutAnchorMin,
      title: 'Тренировка',
    );
    if (r != null) {
      controller.update((dd) => dd.workoutAnchorMin = r.clamp(0, 1439));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    int mealVal(MealType m) =>
        d.mealAnchors[m] ?? OnboardingDraft.defaultAnchors[m]!;

    var changed = 0;
    for (final m in MealType.values) {
      if (mealVal(m) != OnboardingDraft.defaultAnchors[m]!) changed++;
    }
    if (d.workoutAnchorMin != 1080) changed++;

    var orderOk = true;
    var prev = -1;
    for (final m in MealType.values) {
      final v = mealVal(m);
      if (v < prev) { orderOk = false; break; }
      prev = v;
    }

    final marks = <_RibbonMark>[
      for (final m in MealType.values)
        _RibbonMark(
          m.emoji,
          (mealVal(m) / 1440).clamp(0.0, 1.0),
          _mealColor(m),
              () => _pickMeal(context, m),
        ),
      _RibbonMark(
        '🏋',
        (d.workoutAnchorMin / 1440).clamp(0.0, 1.0),
        ZalTokens.sage,
            () => _pickWorkout(context),
      ),
    ];

    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            const _SectionLabel('Твой ритм дня'),
            const SizedBox(height: 16),
            _DayRibbon(
              marks: marks,
              wakeMin: d.wakeMin,
              sleepMin: d.sleepMin,
              reduce: reduce,
            ),
            const SizedBox(height: 32),

            const _SectionLabel('Приёмы пищи'),
            const SizedBox(height: 14),
            for (final m in MealType.values) ...[
              _AnchorRow(
                emoji: m.emoji,
                title: m.displayName,
                value: mealVal(m),
                def: OnboardingDraft.defaultAnchors[m]!,
                accent: _mealColor(m),
                reduce: reduce,
                fmt: _fmt,
                onTap: () => _pickMeal(context, m),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 22),

            const _SectionLabel('Тренировка'),
            const SizedBox(height: 14),
            _AnchorRow(
              emoji: '🏋',
              title: 'Тренировка',
              value: d.workoutAnchorMin,
              def: 1080,
              accent: ZalTokens.sage,
              reduce: reduce,
              fmt: _fmt,
              onTap: () => _pickWorkout(context),
            ),

            if (!orderOk) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: ZalTokens.yellow.withOpacity(.06),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 1),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: ZalTokens.yellow,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Похоже, порядок приёмов пищи перепутан — проверь часы',
                        style: GoogleFonts.inter(
                          color: ZalTokens.ink,
                          fontSize: 11.5,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 28),

            _ResetButton(
              changed: changed,
              reduce: reduce,
              onTap: changed == 0
                  ? null
                  : () {
                HapticFeedback.mediumImpact();
                controller.update((dd) {
                  dd.mealAnchors = Map.of(OnboardingDraft.defaultAnchors);
                  dd.workoutAnchorMin = 1080;
                });
              },
            ),
            const SizedBox(height: 18),

            Row(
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
                    'Факт из дневника питания и журналов тренировок '
                        'встанет на таймлайн в эти часы',
                    style: GoogleFonts.inter(
                      color: ZalTokens.muted,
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
    );
  }
}

// ============================================================
// SECTION LABEL
// ============================================================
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
// ЛЕНТА СУТОК
// ============================================================
class _DayRibbon extends StatelessWidget {
  final List<_RibbonMark> marks;
  final int wakeMin;
  final int sleepMin;
  final bool reduce;

  const _DayRibbon({
    required this.marks,
    required this.wakeMin,
    required this.sleepMin,
    required this.reduce,
  });

  @override
  Widget build(BuildContext context) {
    const barTop = 46.0;
    const barH = 4.0;
    const H = 76.0;
    final dur = Duration(milliseconds: reduce ? 0 : 320);
    const curve = Curves.easeOutCubic;

    return LayoutBuilder(builder: (ctx, cons) {
      final W = cons.maxWidth;
      final wakeF = (wakeMin / 1440).clamp(0.0, 1.0);
      final sleepF = (sleepMin / 1440).clamp(0.0, 1.0);
      final sorted = [...marks]..sort((a, b) => a.frac.compareTo(b.frac));

      return SizedBox(
        height: H,
        width: W,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0, right: 0, top: barTop, height: barH,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: ZalTokens.sage.withOpacity(.08),
                      ),
                    ),
                    AnimatedPositioned(
                      duration: dur, curve: curve,
                      left: 0, top: 0, height: barH,
                      width: W * wakeF,
                      child: const ColoredBox(color: ZalTokens.line),
                    ),
                    AnimatedPositioned(
                      duration: dur, curve: curve,
                      left: W * sleepF, top: 0, height: barH,
                      width: W * (1 - sleepF),
                      child: const ColoredBox(color: ZalTokens.line),
                    ),
                  ],
                ),
              ),
            ),
            for (final h in [0, 6, 12, 18, 24])
              Positioned(
                left: (W - 16) * h / 24,
                top: barTop + barH + 8,
                child: Text(
                  h.toString().padLeft(2, '0'),
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .3,
                  ),
                ),
              ),
            for (var i = 0; i < sorted.length; i++)
              _marker(sorted[i], i, W, barTop, barH, dur, curve),
          ],
        ),
      );
    });
  }

  Widget _marker(
      _RibbonMark m,
      int i,
      double W,
      double barTop,
      double barH,
      Duration dur,
      Curve curve,
      ) {
    final x = (m.frac * W).clamp(10.0, W - 10.0);
    final bubbleTop = i.isEven ? 0.0 : 22.0;
    final stemH = barTop + barH / 2 - bubbleTop - 20;
    return AnimatedPositioned(
      duration: dur, curve: curve,
      left: x - 11, top: bubbleTop,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          m.onTap();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 22, height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ZalTokens.paper,
                shape: BoxShape.circle,
                border: Border.all(
                  color: m.accent.withOpacity(.5),
                  width: 1.2,
                ),
              ),
              child: Text(m.emoji, style: const TextStyle(fontSize: 10)),
            ),
            Container(
              width: 1,
              height: stemH.clamp(0.0, double.infinity),
              color: m.accent.withOpacity(.30),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// СТРОКА ЯКОРЯ
// ============================================================
class _AnchorRow extends StatelessWidget {
  final String emoji;
  final String title;
  final int value;
  final int def;
  final Color accent;
  final bool reduce;
  final String Function(int) fmt;
  final VoidCallback onTap;

  const _AnchorRow({
    required this.emoji,
    required this.title,
    required this.value,
    required this.def,
    required this.accent,
    required this.reduce,
    required this.fmt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final changed = value != def;
    final dur = Duration(milliseconds: reduce ? 0 : 220);
    return Material(
      color: ZalTokens.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ZalTokens.line),
          ),
          child: Row(
            children: [
              Container(
                width: 38, height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withOpacity(.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 17)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.manrope(
                        color: ZalTokens.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.2,
                      ),
                    ),
                    if (changed) ...[
                      const SizedBox(height: 3),
                      Text(
                        'стандарт ${fmt(def)}',
                        style: GoogleFonts.inter(
                          color: ZalTokens.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              AnimatedContainer(
                duration: dur,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: changed
                      ? ZalTokens.lime.withOpacity(.45)
                      : ZalTokens.canvas,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AnimatedSwitcher(
                  duration: dur,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: child,
                  ),
                  child: Text(
                    fmt(value),
                    key: ValueKey(value),
                    style: GoogleFonts.manrope(
                      color: ZalTokens.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.3,
                    ),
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

// ============================================================
// СБРОС
// ============================================================
class _ResetButton extends StatelessWidget {
  final int changed;
  final bool reduce;
  final VoidCallback? onTap;

  const _ResetButton({
    required this.changed,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return AnimatedOpacity(
      duration: Duration(milliseconds: reduce ? 0 : 200),
      opacity: enabled ? 1 : .4,
      child: Center(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16, vertical: 10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.restart_alt_rounded,
                    size: 14,
                    color: ZalTokens.muted,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Сбросить к стандартным',
                    style: GoogleFonts.inter(
                      color: ZalTokens.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .1,
                    ),
                  ),
                  if (changed > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: ZalTokens.lime,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$changed',
                        style: GoogleFonts.inter(
                          color: ZalTokens.forest,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
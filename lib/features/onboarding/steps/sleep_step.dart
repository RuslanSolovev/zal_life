// features/onboarding/steps/sleep_step.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/ui/widgets/day_time_picker.dart';
import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/mini_river_preview.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';

class SleepStep extends StatelessWidget {
  final OnboardingController controller;

  const SleepStep({super.key, required this.controller});

  int get _recommendedBedtime {
    final d = controller.draft;
    return (d.wakeMin + 1440 - d.sleepGoalMin).clamp(0, 1795);
  }

  String _fmt(int min) =>
      '${formatDayMinutes(min % 1440)}${min >= 1440 ? '⁺¹' : ''}';

  String _fmtDur(int min) {
    final h = min ~/ 60;
    final m = min % 60;
    return m == 0 ? '$h ч' : '$h ч $m мин';
  }

  int get _actualSleep {
    final d = controller.draft;
    return (d.wakeMin + 1440 - d.sleepMin) % 1440;
  }

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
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
                  const _SectionLabel('Ритм сна'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _TimeCard(
                          label: 'ПОДЪЁМ',
                          value: d.wakeMin,
                          icon: Icons.wb_sunny_rounded,
                          accent: ZalTokens.yellow,
                          reduce: reduce,
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            final r = await showDayTimePicker(
                              context,
                              initialMin: d.wakeMin,
                              title: 'Подъём',
                            );
                            if (r != null) {
                              controller.update((dd) => dd.wakeMin = r);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TimeCard(
                          label: 'ОТБОЙ',
                          value: d.sleepMin,
                          icon: Icons.bedtime_rounded,
                          accent: ZalTokens.blue,
                          reduce: reduce,
                          onTap: () async {
                            HapticFeedback.selectionClick();
                            final r = await showDayTimePicker(
                              context,
                              initialMin: d.sleepMin,
                              title: 'Отбой',
                            );
                            if (r != null) {
                              controller.update((dd) => dd.sleepMin = r);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _SleepGoalCard(
                    draft: d,
                    reduce: reduce,
                    actualSleep: _actualSleep,
                    fmtDur: _fmtDur,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      controller.update((dd) {
                        dd.sleepGoalMin = v.round();
                        dd.sleepMin =
                            (dd.wakeMin + 1440 - v.round()).clamp(0, 1795);
                      });
                    },
                  ),
                  if (d.sleepMin != _recommendedBedtime) ...[
                    const SizedBox(height: 14),
                    _RecommendedBedtimeCard(
                      recommended: _recommendedBedtime,
                      fmt: _fmt,
                      reduce: reduce,
                      onTap: () {
                        HapticFeedback.mediumImpact();
                        controller.update(
                              (dd) => dd.sleepMin = _recommendedBedtime,
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 26),
                  const _SectionLabel('Превью дня'),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: ZalTokens.paper,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: ZalTokens.line),
                    ),
                    child: MiniRiverPreview(draft: d, compact: true),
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
      color: ZalTokens.muted,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.8,
    ),
  );
}

class _TimeCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color accent;
  final bool reduce;
  final VoidCallback onTap;

  const _TimeCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.reduce,
    required this.onTap,
  });

  String _fmt(int min) =>
      '${formatDayMinutes(min % 1440)}${min >= 1440 ? '⁺¹' : ''}';

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZalTokens.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ZalTokens.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 14, color: accent),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      color: ZalTokens.muted,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween(end: value.toDouble()),
                duration: Duration(milliseconds: reduce ? 0 : 250),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => Text(
                  _fmt(val.round()),
                  style: GoogleFonts.manrope(
                    color: ZalTokens.ink,
                    fontSize: 26,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.edit_rounded,
                    size: 12,
                    color: ZalTokens.muted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    value >= 1440 ? 'следующий день' : 'изменить',
                    style: GoogleFonts.inter(
                      color: ZalTokens.muted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SleepGoalCard extends StatelessWidget {
  final OnboardingDraft draft;
  final bool reduce;
  final int actualSleep;
  final String Function(int) fmtDur;
  final ValueChanged<double> onChanged;

  const _SleepGoalCard({
    required this.draft,
    required this.reduce,
    required this.actualSleep,
    required this.fmtDur,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final goalHours = draft.sleepGoalMin / 60;
    final isDeficit = actualSleep < draft.sleepGoalMin;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ZalTokens.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZalTokens.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ZalTokens.blue.withOpacity(.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.nights_stay_rounded,
                  color: ZalTokens.blue,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'ЦЕЛЬ СНА',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: goalHours),
                duration: Duration(milliseconds: reduce ? 0 : 300),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => Text(
                  val == val.roundToDouble()
                      ? '${val.round()} ч'
                      : '${val.toStringAsFixed(1)} ч',
                  style: GoogleFonts.manrope(
                    color: ZalTokens.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    letterSpacing: -.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 5,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 9,
              ),
              overlayShape: const RoundSliderOverlayShape(
                overlayRadius: 16,
              ),
              activeTrackColor: ZalTokens.ink,
              inactiveTrackColor: ZalTokens.line,
              thumbColor: ZalTokens.paper,
              overlayColor: ZalTokens.ink.withOpacity(.06),
            ),
            child: Slider(
              value: draft.sleepGoalMin.clamp(360, 600).toDouble(),
              min: 360,
              max: 600,
              divisions: 8,
              onChanged: onChanged,
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '6 ч',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '8 ч',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '10 ч',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: ZalTokens.canvas,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  isDeficit
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_rounded,
                  size: 15,
                  color: isDeficit ? ZalTokens.yellow : ZalTokens.sage,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isDeficit
                        ? 'Фактически: ${fmtDur(actualSleep)} (недобор)'
                        : 'Фактически: ${fmtDur(actualSleep)}',
                    style: GoogleFonts.inter(
                      color: ZalTokens.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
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

// ============================================================
// РЕКОМЕНДУЕМЫЙ ОТБОЙ — actionable
// ============================================================
class _RecommendedBedtimeCard extends StatelessWidget {
  final int recommended;
  final String Function(int) fmt;
  final bool reduce;
  final VoidCallback onTap;

  const _RecommendedBedtimeCard({
    required this.recommended,
    required this.fmt,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZalTokens.blue.withOpacity(.05),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: ZalTokens.blue.withOpacity(.25),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ZalTokens.blue.withOpacity(.15),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: ZalTokens.blue,
                  size: 15,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Рекомендуемый отбой',
                      style: GoogleFonts.manrope(
                        color: ZalTokens.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'нажми, чтобы применить к цели сна',
                      style: GoogleFonts.inter(
                        color: ZalTokens.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                fmt(recommended),
                style: GoogleFonts.manrope(
                  color: ZalTokens.blue,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.3,
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: ZalTokens.blue,
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
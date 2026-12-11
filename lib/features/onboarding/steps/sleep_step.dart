// features/onboarding/steps/sleep_step.dart
// Экран 10 · Ритм сна: подъём, отбой, цель сна + рекомендуемый отбой.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/ui/widgets/day_time_picker.dart';
import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/mini_river_preview.dart';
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
  static const yellow = Color(0xFFC49B42);
}

class SleepStep extends StatelessWidget {
  final OnboardingController controller;

  const SleepStep({super.key, required this.controller});

  int get _recommendedBedtime {
    final d = controller.draft;
    return (d.wakeMin + 1440 - d.sleepGoalMin).clamp(0, 1795);
  }

  String _fmt(int min) =>
      '${formatDayMinutes(min % 1440)}${min >= 1440 ? '⁺¹' : ''}';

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
            Row(
              children: [
                Expanded(
                  child: _timeCard(
                    'ПОДЪЁМ',
                    d.wakeMin,
                    _Zal.yellow,
                    Icons.wb_sunny_rounded,
                        () async {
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
                const SizedBox(width: 10),
                Expanded(
                  child: _timeCard(
                    'ОТБОЙ',
                    d.sleepMin,
                    _Zal.blue,
                    Icons.bedtime_rounded,
                        () async {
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
            const SizedBox(height: 20),
            _goalCard(context, d),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                controller.update((dd) => dd.sleepMin = _recommendedBedtime);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: _Zal.blue.withOpacity(.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _Zal.blue.withOpacity(.25)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: _Zal.blue,
                      size: 17,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Рекомендуемый отбой · ${_fmt(_recommendedBedtime)}',
                        style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      'применить',
                      style: GoogleFonts.inter(
                        color: _Zal.blue,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            MiniRiverPreview(draft: d, compact: true),
          ],
        ),
      ),
    );
  }

  Widget _timeCard(
      String label,
      int value,
      Color accent,
      IconData icon,
      VoidCallback onTap,
      ) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _Zal.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 13, color: accent),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                _fmt(value),
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 25,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value >= 1440 ? 'следующий день' : 'изменить',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _goalCard(BuildContext context, OnboardingDraft d) {
    final hours = d.sleepGoalMin / 60;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.nights_stay_rounded,
                color: _Zal.blue,
                size: 18,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  'ЦЕЛЬ СНА',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
              Text(
                hours == hours.roundToDouble()
                    ? '${hours.round()} ч'
                    : '${hours.toStringAsFixed(1)} ч',
                style: GoogleFonts.manrope(
                  color: _Zal.blue,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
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
              value: d.sleepGoalMin.clamp(360, 600).toDouble(),
              min: 360,
              max: 600,
              divisions: 8,
              activeColor: _Zal.blue,
              inactiveColor: _Zal.line,
              onChanged: (v) {
                controller.update((dd) {
                  dd.sleepGoalMin = v.round();
                  // Отбой следует за целью: подъём + 24ч − цель.
                  dd.sleepMin =
                      (dd.wakeMin + 1440 - v.round()).clamp(0, 1795);
                });
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '6 часов',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                ),
              ),
              Text(
                '8 часов',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                ),
              ),
              Text(
                '10 часов',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
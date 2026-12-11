// features/onboarding/steps/anchors_step.dart
// Экран 11 · Часы дня: якоря приёмов пищи + тренировка.
// После коммита живут в DaySettings — едином источнике времени.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/ui/widgets/day_time_picker.dart';
import '../../nutrition/models/nutrition_models.dart';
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
  static const peach = Color(0xFFC98760);
}

class AnchorsStep extends StatelessWidget {
  final OnboardingController controller;

  const AnchorsStep({super.key, required this.controller});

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
            for (final m in MealType.values) ...[
              _row(
                m.emoji,
                m.displayName,
                d.mealAnchors[m] ?? OnboardingDraft.defaultAnchors[m]!,
                _Zal.peach,
                    () async {
                  final r = await showDayTimePicker(
                    context,
                    initialMin: d.mealAnchors[m] ??
                        OnboardingDraft.defaultAnchors[m]!,
                    title: m.displayName,
                  );
                  if (r != null) {
                    controller.update((dd) => dd.mealAnchors[m] = r);
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  'ТРЕНИРОВКА',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Container(height: 1, color: _Zal.line)),
              ],
            ),
            const SizedBox(height: 10),
            _row(
              '🏋',
              'Тренировка',
              d.workoutAnchorMin,
              _Zal.sage,
                  () async {
                final r = await showDayTimePicker(
                  context,
                  initialMin: d.workoutAnchorMin,
                  title: 'Тренировка',
                );
                if (r != null) {
                  controller.update(
                        (dd) => dd.workoutAnchorMin = r.clamp(0, 1439),
                  );
                }
              },
            ),
            const SizedBox(height: 14),
            Material(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  HapticFeedback.mediumImpact();
                  controller.update((dd) {
                    dd.mealAnchors =
                        Map.of(OnboardingDraft.defaultAnchors);
                    dd.workoutAnchorMin = 1080;
                  });
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Center(
                    child: Text(
                      'СБРОСИТЬ К СТАНДАРТНЫМ',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .6,
                      ),
                    ),
                  ),
                ),
              ),
            ),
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
                    'Факт из дневника питания и журналов тренировок '
                        'встанет на таймлайн в эти часы',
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

  Widget _row(
      String emoji,
      String title,
      int value,
      Color accent,
      VoidCallback onTap,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withOpacity(.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 17)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.inter(
                color: _Zal.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accent.withOpacity(.4)),
              ),
              child: Text(
                _fmt(value),
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
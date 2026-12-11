// features/onboarding/widgets/mini_river_preview.dart
// Живое превью дня из черновика онбординга: вертикальная «река» событий.
// Тот же источник сегментов использует финальный шаг и коммит в шаблоны.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../nutrition/models/nutrition_models.dart';
import '../models/onboarding_draft.dart';

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const blue = Color(0xFF7296C6);
  static const yellow = Color(0xFFC49B42);
  static const peach = Color(0xFFC98760);
}

enum PreviewKind { wake, commute, work, meal, workout, sleep }

class PreviewSegment {
  final PreviewKind kind;
  final int start;
  final int end;
  final String title;

  const PreviewSegment({
    required this.kind,
    required this.start,
    required this.end,
    required this.title,
  });

  Color get color {
    switch (kind) {
      case PreviewKind.wake:
        return _Zal.yellow;
      case PreviewKind.commute:
        return const Color(0xFF8EB8FF);
      case PreviewKind.work:
        return _Zal.forest;
      case PreviewKind.meal:
        return _Zal.peach;
      case PreviewKind.workout:
        return _Zal.sage;
      case PreviewKind.sleep:
        return _Zal.blue;
    }
  }

  String get emoji {
    switch (kind) {
      case PreviewKind.wake:
        return '🌅';
      case PreviewKind.commute:
        return '🚗';
      case PreviewKind.work:
        return '💼';
      case PreviewKind.meal:
        return '🍽';
      case PreviewKind.workout:
        return '💪';
      case PreviewKind.sleep:
        return '😴';
    }
  }
}

/// Собирает день из черновика: структура без контента программ.
/// Порядок и времена — ровно то, что уедет в шаблоны и якоря.
List<PreviewSegment> buildDayPreview(OnboardingDraft d) {
  final out = <PreviewSegment>[
    PreviewSegment(
      kind: PreviewKind.wake,
      start: d.wakeMin,
      end: d.wakeMin + 15,
      title: 'Подъём',
    ),
  ];

  final there = d.commuteThereMinutes;
  if (there > 0) {
    out.add(PreviewSegment(
      kind: PreviewKind.commute,
      start: d.workStartMin - there,
      end: d.workStartMin,
      title: 'Дорога туда',
    ));
  }

  out.add(PreviewSegment(
    kind: PreviewKind.work,
    start: d.workStartMin,
    end: d.workEndMin,
    title: 'Работа',
  ));

  const meals = [
    MealType.breakfast,
    MealType.snack1,
    MealType.lunch,
    MealType.snack2,
    MealType.dinner,
  ];
  for (final m in meals) {
    final a = d.mealAnchors[m] ?? OnboardingDraft.defaultAnchors[m]!;
    out.add(PreviewSegment(
      kind: PreviewKind.meal,
      start: a,
      end: a + 30,
      title: m.displayName,
    ));
  }

  if (d.workoutsPerWeek > 0) {
    out.add(PreviewSegment(
      kind: PreviewKind.workout,
      start: d.workoutAnchorMin,
      end: d.workoutAnchorMin + 60,
      title: 'Тренировка',
    ));
  }

  final back = d.commuteBackMinutes;
  if (back > 0) {
    out.add(PreviewSegment(
      kind: PreviewKind.commute,
      start: d.workEndMin,
      end: d.workEndMin + back,
      title: 'Дорога обратно',
    ));
  }

  out.add(PreviewSegment(
    kind: PreviewKind.sleep,
    start: d.sleepMin,
    end: d.wakeMin + 1440,
    title: 'Сон',
  ));

  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

class MiniRiverPreview extends StatelessWidget {
  final OnboardingDraft draft;

  /// compact — узкая полоска для шагов ритма, полная — для финала.
  final bool compact;

  const MiniRiverPreview({
    super.key,
    required this.draft,
    this.compact = false,
  });

  String _time(int min) =>
      '${formatDayMinutes(min)}${min >= 1440 ? '⁺¹' : ''}';

  Widget _row(PreviewSegment s) {
    final dur = s.end - s.start;
    final h = compact
        ? 30.0
        : (dur * 0.22).clamp(34.0, 96.0).toDouble();
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 4 : 6),
      child: SizedBox(
        height: h,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 38,
              child: Align(
                alignment: Alignment.center,
                child: Text(
                  _time(s.start),
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 9),
            Container(
              width: 7,
              decoration: BoxDecoration(
                color: s.color.withOpacity(.85),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: compact ? 8 : 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: s.color.withOpacity(.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: s.color.withOpacity(.28),
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      s.emoji,
                      style: TextStyle(fontSize: compact ? 11 : 13),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: compact ? 9.5 : 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!compact)
                      Text(
                        '${_time(s.start)}–${_time(s.end)}',
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final segs = buildDayPreview(draft);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        12,
        compact ? 10 : 16,
        12,
        compact ? 10 : 16,
      ),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(compact ? 18 : 24),
        border: Border.all(color: _Zal.line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF344333).withOpacity(.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in segs) _row(s),
        ],
      ),
    );
  }
}
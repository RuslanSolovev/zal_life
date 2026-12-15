// features/onboarding/widgets/mini_river_preview.dart
// Живое превью дня из черновика онбординга: вертикальная «река» событий.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../nutrition/models/nutrition_models.dart';
import '../models/onboarding_draft.dart';
import 'onboarding_theme.dart';

// ── Segment model (без изменений) ──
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
        return ZalTokens.yellow;
      case PreviewKind.commute:
        return const Color(0xFF8EB8FF);
      case PreviewKind.work:
        return ZalTokens.forest;
      case PreviewKind.meal:
        return ZalTokens.peach;
      case PreviewKind.workout:
        return ZalTokens.sage;
      case PreviewKind.sleep:
        return ZalTokens.blue;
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

/// Собирает день из черновика (без изменений).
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

// ── Widget ──
class MiniRiverPreview extends StatefulWidget {
  final OnboardingDraft draft;

  /// compact — узкая полоска для шагов ритма, полная — для финала.
  final bool compact;

  /// С анимацией появления (каскад fade+slide). Один раз при открытии.
  final bool animateIn;

  const MiniRiverPreview({
    super.key,
    required this.draft,
    this.compact = false,
    this.animateIn = false,
  });

  @override
  State<MiniRiverPreview> createState() => _MiniRiverPreviewState();
}

class _MiniRiverPreviewState extends State<MiniRiverPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final bool _reduce;

  @override
  void initState() {
    super.initState();
    final features = WidgetsBinding
        .instance.platformDispatcher.accessibilityFeatures;
    _reduce = features.disableAnimations;

    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: (widget.animateIn && !_reduce) ? 1000 : 0,
      ),
    );

    if (widget.animateIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ctrl.forward();
      });
    } else {
      _ctrl.value = 1.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _time(int min) =>
      '${formatDayMinutes(min)}${min >= 1440 ? '⁺¹' : ''}';

  Widget _buildRow(PreviewSegment s) {
    final dur = s.end - s.start;
    final compact = widget.compact;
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
                    color: ZalTokens.muted,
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
                          color: ZalTokens.ink,
                          fontSize: compact ? 9.5 : 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (!compact)
                      Text(
                        '${_time(s.start)}–${_time(s.end)}',
                        style: GoogleFonts.inter(
                          color: ZalTokens.muted,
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

  Widget _animatedRow(PreviewSegment s, int index, int total) {
    final row = _buildRow(s);
    if (!widget.animateIn) return row;

    final start = total > 1 ? (index / total) * 0.6 : 0.0;
    final end = (start + 0.35).clamp(0.0, 1.0);
    final anim = CurvedAnimation(
      parent: _ctrl,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .15),
          end: Offset.zero,
        ).animate(anim),
        child: row,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final segs = buildDayPreview(widget.draft);
    final compact = widget.compact;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        12,
        compact ? 10 : 16,
        12,
        compact ? 10 : 16,
      ),
      decoration: BoxDecoration(
        color: ZalTokens.paper,
        borderRadius: BorderRadius.circular(compact ? 18 : 24),
        border: Border.all(color: ZalTokens.line),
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
          for (var i = 0; i < segs.length; i++)
            _animatedRow(segs[i], i, segs.length),
        ],
      ),
    );
  }
}
// features/day_feed/screens/day_feed_screen.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zal_life/theme/zal_theme.dart';
import 'package:zal_life/theme/zal_theme_switch.dart';

import '../../fitness/models/enums.dart';
import '../../fitness/providers/fitness_provider.dart';
import '../../fitness/providers/pedometer_provider.dart';
import '../../ladder/providers/ladder_provider.dart';
import '../../ladder/ui/screens/ladder_setup_screen.dart';
import '../../nutrition/models/nutrition_models.dart';
import '../../nutrition/providers/nutrition_provider.dart';
import '../../nutrition/ui/screens/profile_screen.dart';
import '../../onboarding/onboarding_flow.dart';
import '../../onboarding/services/onboarding_commit.dart';
import '../../reminders/ui/reminder_burst.dart';
import '../models/day_feed_models.dart';
import '../providers/day_feed_provider.dart';
import '../services/day_coach.dart';
import '../services/day_energy.dart';
import '../services/day_settings.dart';
import '../services/day_alarm_service.dart';
import '../services/day_segment_meta.dart';
import '../ui/widgets/day_time_picker.dart';
import '../ui/widgets/segment_sheet.dart';
import '../ui/widgets/segment_details_sheet.dart';
import '../ui/widgets/day_receipt.dart';
import '../ui/widgets/fitness_links.dart';
import '../ui/widgets/work_profile_sheet.dart';
import '../ui/widgets/alarm_sheet.dart';
import '../ui/widgets/templates_sheet.dart';
import '../ui/widgets/day_analytics_sheet.dart';
import '../ui/widgets/rituals_sheet.dart';
import '../ui/widgets/day_debrief_sheet.dart';
import '../ui/widgets/meal_anchors_sheet.dart';

// ============================================================
// ZAL LIFE — EDITORIAL (RIVER & SEMICIRCLE SOCKET)
// Палитра берётся из глобального ZalThemeProvider через фасад Zal.
// ============================================================
class _Zal {
  static Color get canvas => Zal.canvas;
  static Color get paper => Zal.paper;
  static Color get paperAlt => Zal.paperAlt;
  static Color get ink => Zal.ink;
  static Color get muted => Zal.muted;
  static Color get line => Zal.line;
  static Color get forest => Zal.forest;
  static Color get lime => Zal.lime;
  static Color get sage => Zal.sage;
  static Color get sageSoft => Zal.sageSoft;
  static Color get rose => Zal.rose;
  static Color get blue => Zal.blue;
  static Color get yellow => Zal.yellow;
  static Color get peach => Zal.peach;
  static Color get track => Zal.track;
  static Color get dark => Zal.dark;
  static Color get gold => Zal.gold;
}

const _axisW = 52.0;
const _trackX = 58.0;
const _riverBaseW = 48.0;
const _riverNarrowW = 21.0;
const _gapRiver = 4.0;
const _scoopDepth = _riverBaseW - _riverNarrowW;
const _branchNormalX = _riverBaseW + _gapRiver;
const _branchNestedX = _riverNarrowW + _gapRiver;
const _photoH = 88.0;
const _cardInset = 3.0;
const _minCardH = 48.0;
const _mergeGap = 6.0;
const _cascadeGap = 4.0;
const _cardR = 24.0;
const _leftR = 8.0;
const _colGap = 10.0;
const _minCardW = 210.0;
const _heroH = 186.0;
const _heroGap = 10.0;
const _heroIdleMinW = 98.0;
const _stickerPhotoW = 52.0;
const _stickerPhotoH = 68.0;
const _stickerNoteSize = 38.0;

/// Диаграмма.
const _donutMaxD = 280.0;
const _donutLabelW = 66.0;
const _donutMinPct = 3;
const _miniDonutD = 68.0;
const _collapsedBarH = 92.0;

// ══════════════════════════════════════════════════════════════
//  ШАПКА — ПАНЕЛЬ НАСТРОЙКИ
// ══════════════════════════════════════════════════════════════
const double _zoneHeaderH = 76.0;
const double _zoneTopPad = 6.0;
const double _menuLift = 4.0;
const double _zoneBreathPhoto = 162.0;
const double _zoneBreathPlain = 30.0;
const double _logoRatio = 0.78;
const double _menuRatio = 0.55;
const double _wordmarkRatio = 0.42;
const double _taglineRatio = 0.10;

double get _logoSize => _zoneHeaderH * _logoRatio;
double get _menuBtn => _zoneHeaderH * _menuRatio;
double get _wordmarkSize => _zoneHeaderH * _wordmarkRatio;
double get _taglineSize => _zoneHeaderH * _taglineRatio;

const double _zoneWeekH = 62.0;
const double _zoneWeekCaptionH = 28.0;
const double _zoneBottomPad = 20.0;

// ══════════════════════════════════════════════════════════════
String _fmtDur(int min) {
  if (min < 60) return '$min мин';
  final h = min ~/ 60;
  final m = min % 60;
  return m == 0 ? '$h ч' : '$h ч $m мин';
}

String _plural(int n, String one, String few, String many) {
  final h = n % 100;
  final t = n % 10;
  if (h >= 11 && h <= 14) return many;
  if (t == 1) return one;
  if (t >= 2 && t <= 4) return few;
  return many;
}

String _fmtStepsShort(int n) {
  if (n <= 0) return '0';
  if (n < 1000) return '$n';
  final k = n / 1000;
  final s = k.toStringAsFixed(k < 10 ? 1 : 0).replaceAll('.', ',');
  return '${s}к';
}

String _fmtStepsFull(int n) {
  final s = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(' ');
    out.write(s[i]);
  }
  return out.toString();
}

String _fmtDecimal(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

/// Только плотная контактная тень под глифами.
List<Shadow> _glyphShadow() => [
  Shadow(
    color: Colors.black.withOpacity(.22),
    blurRadius: 3,
    offset: const Offset(0, 1),
  ),
];

Color _toneColor(InsightTone t) {
  switch (t) {
    case InsightTone.info:
      return _Zal.blue;
    case InsightTone.success:
      return _Zal.sage;
    case InsightTone.warning:
      return _Zal.yellow;
    case InsightTone.danger:
      return _Zal.rose;
  }
}

// ============================================================
// ФОНОВЫЕ ИЗОБРАЖЕНИЯ
// ============================================================
const List<String> _heroBackgrounds = [
  'assets/images/doroga.jpg',
  'assets/images/doroga2.jpg',
  'assets/images/doroga3.jpg',
  'assets/images/doroga4.jpg',
  'assets/images/doroga5.jpg',
  'assets/images/doroga6.jpg',
  'assets/images/doroga7.jpg',
  'assets/images/doroga8.jpg',
  'assets/images/doroga9.jpg',
  'assets/images/doroga10.jpg',
  'assets/images/doroga11.jpg',
  'assets/images/doroga12.jpg',
  'assets/images/doroga13.jpg',
  'assets/images/doroga14.jpg',
  'assets/images/doroga15.jpg',
  'assets/images/doroga16.jpg',
  'assets/images/doroga17.jpg',
];

const List<String> _backgroundNames = [
  'Дорога 1', 'Дорога 2', 'Дорога 3',
  'Дорога 4', 'Дорога 5', 'Дорога 6',
  'Дорога 7', 'Дорога 8', 'Дорога 9',
  'Дорога 10', 'Дорога 11', 'Дорога 12',
  'Дорога 13', 'Дорога 14', 'Дорога 15',
  'Дорога 16', 'Дорога 17',
];

// ============================================================
// TIMELINE MODEL
// ============================================================
class _TItem {
  final int start;
  final int end;
  final DaySegment? seg;
  final DayNote? note;
  final List<DayNote>? photoCluster;
  final PlanMeal? meal;
  int col;
  int maxCols;
  double vTop = 0;
  double vH = 0;
  _TItem? parent;

  _TItem({
    required this.start,
    required this.end,
    this.seg,
    this.note,
    this.photoCluster,
    this.meal,
    this.col = 0,
    this.maxCols = 1,
  });

  bool get isNote => note != null;
  bool get isPhotoCluster => photoCluster != null;
  bool get isJournal => isNote || isPhotoCluster;
  bool get hasPhoto =>
      isPhotoCluster ||
          (note?.photoPath != null && File(note!.photoPath!).existsSync());
}

class _SheetRow {
  final IconData icon;
  final String label;
  final String hint;
  final Color color;
  final VoidCallback onTap;

  const _SheetRow({
    required this.icon,
    required this.label,
    required this.hint,
    required this.color,
    required this.onTap,
  });
}

// ============================================================
// АНАЛИТИКА ВРЕМЕНИ
// ============================================================
enum _TimePeriod { day, week, month }

enum _TimeCat {
  sleep,
  work,
  meeting,
  focus,
  commute,
  meal,
  sport,
  rest,
  chores,
  other,
  free,
}

extension _TimeCatMeta on _TimeCat {
  String get label {
    switch (this) {
      case _TimeCat.sleep:
        return 'Сон';
      case _TimeCat.work:
        return 'Работа';
      case _TimeCat.meeting:
        return 'Встречи';
      case _TimeCat.focus:
        return 'Фокус';
      case _TimeCat.commute:
        return 'Дорога';
      case _TimeCat.meal:
        return 'Еда';
      case _TimeCat.sport:
        return 'Спорт';
      case _TimeCat.rest:
        return 'Отдых';
      case _TimeCat.chores:
        return 'Дела';
      case _TimeCat.other:
        return 'Другое';
      case _TimeCat.free:
        return 'Свободно';
    }
  }

  String get emoji {
    switch (this) {
      case _TimeCat.sleep:
        return '😴';
      case _TimeCat.work:
        return '💼';
      case _TimeCat.meeting:
        return '🤝';
      case _TimeCat.focus:
        return '🎯';
      case _TimeCat.commute:
        return '🚗';
      case _TimeCat.meal:
        return '🍽';
      case _TimeCat.sport:
        return '🏃';
      case _TimeCat.rest:
        return '🌿';
      case _TimeCat.chores:
        return '🧹';
      case _TimeCat.other:
        return '✨';
      case _TimeCat.free:
        return '☕';
    }
  }

  /// Цвета категорий подобраны под обе темы:
  /// на свету — приглушённые, в темноте — светящиеся.
  Color get color {
    final dark = Zal.isDark;
    switch (this) {
      case _TimeCat.sleep:
        return dark ? const Color(0xFF8EB8FF) : const Color(0xFF7296C6);
      case _TimeCat.work:
        return dark ? const Color(0xFF8CD9B4) : const Color(0xFF5C9975);
      case _TimeCat.meeting:
        return dark ? const Color(0xFFFFB17A) : const Color(0xFFC98760);
      case _TimeCat.focus:
        return dark ? const Color(0xFFB7A0FF) : const Color(0xFF24382B);
      case _TimeCat.commute:
        return dark ? const Color(0xFFF0D477) : const Color(0xFFC49B42);
      case _TimeCat.meal:
        return dark ? const Color(0xFFFFC49B) : const Color(0xFFE8A87C);
      case _TimeCat.sport:
        return dark ? const Color(0xFFD4FF83) : const Color(0xFF9BC95C);
      case _TimeCat.rest:
        return dark ? const Color(0xFF79C9D0) : const Color(0xFF6FBFA0);
      case _TimeCat.chores:
        return dark ? const Color(0xFFFF8F9B) : const Color(0xFFD77D82);
      case _TimeCat.other:
        return dark ? const Color(0xFF89938D) : const Color(0xFF858D83);
      case _TimeCat.free:
        return dark ? const Color(0xFF4A544C) : const Color(0xFFB8B8A8);
    }
  }
}

_TimeCat _catFor(SegmentType t) {
  final n = t.name.toLowerCase();
  if (n.contains('sleep')) return _TimeCat.sleep;
  if (n.contains('workout') ||
      n.contains('exercise') ||
      n.contains('sport') ||
      n.contains('gym') ||
      n.contains('run') ||
      n.contains('training')) return _TimeCat.sport;
  if (n.contains('work') && !n.contains('workout')) return _TimeCat.work;
  if (n.contains('meet') || n.contains('call')) return _TimeCat.meeting;
  if (n.contains('focus') || n.contains('study') || n.contains('read')) {
    return _TimeCat.focus;
  }
  if (n.contains('commut') ||
      n.contains('travel') ||
      n.contains('drive') ||
      n.contains('road')) return _TimeCat.commute;
  if (n.contains('meal') ||
      n.contains('food') ||
      n.contains('eat') ||
      n.contains('breakfast') ||
      n.contains('lunch') ||
      n.contains('dinner')) {
    return _TimeCat.meal;
  }
  if (n.contains('rest') ||
      n.contains('leisure') ||
      n.contains('relax') ||
      n.contains('hobby')) return _TimeCat.rest;
  if (n.contains('chore') ||
      n.contains('errand') ||
      n.contains('home') ||
      n.contains('clean') ||
      n.contains('shop')) {
    return _TimeCat.chores;
  }
  return _TimeCat.other;
}

class _TimeSlice {
  final _TimeCat cat;
  final int minutes;
  const _TimeSlice(this.cat, this.minutes);
}

Map<_TimeCat, int> _exclusiveMinutes(List<DaySegment> segments) {
  final intervals = <({int start, int end, _TimeCat cat})>[];
  final boundaries = <int>{};
  for (final segment in segments) {
    final start = segment.effectiveStartMin;
    final end = segment.effectiveEndMin;
    if (start == null || end == null || end <= start) continue;
    final a = start.clamp(0, 1440).toInt();
    final b = end.clamp(0, 1440).toInt();
    if (b <= a) continue;
    intervals.add((start: a, end: b, cat: _catFor(segment.type)));
    boundaries..add(a)..add(b);
  }
  final points = boundaries.toList()..sort();
  final totals = <_TimeCat, int>{};
  const priority = <_TimeCat>[
    _TimeCat.sleep,
    _TimeCat.sport,
    _TimeCat.meal,
    _TimeCat.meeting,
    _TimeCat.focus,
    _TimeCat.commute,
    _TimeCat.chores,
    _TimeCat.rest,
    _TimeCat.work,
    _TimeCat.other,
  ];
  for (var i = 0; i + 1 < points.length; i++) {
    final a = points[i];
    final b = points[i + 1];
    if (b <= a) continue;
    final active = intervals.where((v) => v.start < b && v.end > a).toList();
    if (active.isEmpty) continue;
    var chosen = active.first.cat;
    for (final category in priority) {
      if (active.any((v) => v.cat == category)) {
        chosen = category;
        break;
      }
    }
    totals[chosen] = (totals[chosen] ?? 0) + (b - a);
  }
  return totals;
}

class _DonutArc {
  final _TimeCat cat;
  final double f0;
  final double f1;
  const _DonutArc(this.cat, this.f0, this.f1);
}

class _DonutLabel {
  final _TimeCat cat;
  final int pct;
  final int minutes;
  final double angle;
  final bool right;
  final double anchorR;
  double y;
  _DonutLabel(this.cat, this.pct, this.minutes, this.angle, this.right,
      this.anchorR, this.y);
}

int? _sleepMinutes(int? start, int? end) {
  if (start == null || end == null) return null;
  var d = (end - start) % 1440;
  if (d < 0) d += 1440;
  if (d == 0 || d > 14 * 60) return null;
  return d;
}

List<int> _exactPcts(List<int> values, int total) {
  if (total <= 0 || values.isEmpty) return List.filled(values.length, 0);
  final base = values.map((v) => (v * 100) ~/ total).toList();
  var rem = 100 - base.fold<int>(0, (a, b) => a + b);
  final order = List.generate(values.length, (i) => i)
    ..sort((a, b) {
      final ra = (values[a] * 100) % total;
      final rb = (values[b] * 100) % total;
      return rb.compareTo(ra);
    });
  for (var k = 0; k < order.length && rem > 0; k++) {
    base[order[k]]++;
    rem--;
  }
  return base;
}

List<_TimeSlice> _prepareChart(List<_TimeSlice> slices,
    {int minPct = _donutMinPct}) {
  final nonFree = slices.where((s) => s.cat != _TimeCat.free).toList()
    ..sort((a, b) => b.minutes.compareTo(a.minutes));
  final total = nonFree.fold<int>(0, (a, b) => a + b.minutes);
  if (total <= 0) return nonFree;
  final keep = <_TimeSlice>[];
  var rest = 0;
  for (final s in nonFree) {
    final pct = (s.minutes * 100) / total;
    if (pct >= minPct || keep.length < 2) {
      keep.add(s);
    } else {
      rest += s.minutes;
    }
  }
  if (rest > 0) {
    final oi = keep.indexWhere((s) => s.cat == _TimeCat.other);
    if (oi >= 0) {
      keep[oi] = _TimeSlice(_TimeCat.other, keep[oi].minutes + rest);
    } else {
      keep.add(_TimeSlice(_TimeCat.other, rest));
    }
  }
  return keep..sort((a, b) => b.minutes.compareTo(a.minutes));
}

List<_DonutArc> _arcsOf(List<_TimeSlice> chart) {
  final total = chart.fold<int>(0, (a, b) => a + b.minutes);
  final denom = total == 0 ? 1 : total;
  final arcs = <_DonutArc>[];
  var acc = 0;
  for (final s in chart) {
    final f0 = acc / denom;
    acc += s.minutes;
    arcs.add(_DonutArc(s.cat, f0, acc / denom));
  }
  return arcs;
}

// ============================================================
// ДИАГРАММА
// ============================================================
class _TimeAnalyticsCard extends StatefulWidget {
  final DayFeedProvider feed;
  const _TimeAnalyticsCard({required this.feed});

  @override
  State<_TimeAnalyticsCard> createState() => _TimeAnalyticsCardState();
}

class _TimeAnalyticsCardState extends State<_TimeAnalyticsCard>
    with SingleTickerProviderStateMixin {
  _TimePeriod _period = _TimePeriod.day;
  Future<List<_TimeSlice>>? _future;
  List<_TimeSlice>? _lastData;
  _TimeCat? _selected;
  int _rev = -1;
  String _dayKey = '';
  bool _expanded = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat(reverse: true);
    _recompute();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _TimeAnalyticsCard old) {
    super.didUpdateWidget(old);
    if (!identical(old.feed, widget.feed) ||
        widget.feed.dataRevision != _rev ||
        widget.feed.selectedDayKey != _dayKey) {
      setState(_recompute);
    }
  }

  void _setPeriod(_TimePeriod p) {
    if (_period == p) return;
    HapticFeedback.selectionClick();
    setState(() {
      _period = p;
      _selected = null;
      _recompute();
    });
  }

  void _setExpanded(bool v) {
    if (_expanded == v) return;
    HapticFeedback.selectionClick();
    setState(() {
      _expanded = v;
      if (!v) _selected = null;
    });
  }

  void _recompute() {
    _rev = widget.feed.dataRevision;
    _dayKey = widget.feed.selectedDayKey;
    _future = _compute();
  }

  Future<List<_TimeSlice>> _compute() async {
    final feed = widget.feed;
    if (_period == _TimePeriod.day) {
      final r = _daySlices();
      _lastData = r;
      return r;
    }
    try {
      DateTime from, to;
      if (_period == _TimePeriod.week) {
        final monday = feed.selectedDate
            .subtract(Duration(days: feed.selectedDate.weekday - 1));
        from = monday;
        to = monday.add(const Duration(days: 6));
      } else {
        final d = feed.selectedDate;
        from = DateTime(d.year, d.month, 1);
        to = DateTime(d.year, d.month + 1, 0);
      }
      final segs = await feed.segmentsBetween(from, to);
      final plans = await feed.plansBetween(from, to);
      if (!mounted) return _lastData ?? const [];
      final byDay = <String, List<DaySegment>>{};
      final sleepSegDays = <String>{};
      for (final s in segs) {
        byDay.putIfAbsent(s.dayKey, () => <DaySegment>[]).add(s);
        final st = s.effectiveStartMin;
        final en = s.effectiveEndMin;
        if (_catFor(s.type) == _TimeCat.sleep &&
            st != null &&
            en != null &&
            en > st) {
          sleepSegDays.add(s.dayKey);
        }
      }
      final totals = <_TimeCat, int>{};
      for (final daySegments in byDay.values) {
        _exclusiveMinutes(daySegments).forEach((cat, minutes) {
          totals[cat] = (totals[cat] ?? 0) + minutes;
        });
      }
      plans.forEach((key, plan) {
        if (sleepSegDays.contains(key)) return;
        final m = _sleepMinutes(
          plan.sleepActualMin ?? plan.sleepPlannedMin,
          plan.wakeActualMin ?? plan.wakePlannedMin,
        );
        if (m != null && m > 0) {
          totals[_TimeCat.sleep] = (totals[_TimeCat.sleep] ?? 0) + m;
        }
      });
      final periodDays = to.difference(from).inDays + 1;
      if (periodDays <= 0 || totals.isEmpty) {
        _lastData = const [];
        return const [];
      }
      final avg = totals.entries
          .where((e) => e.value > 0)
          .map((e) => _TimeSlice(e.key, (e.value / periodDays).round()))
          .where((e) => e.minutes > 0)
          .toList()
        ..sort((a, b) => b.minutes.compareTo(a.minutes));
      final occupied = avg.fold<int>(0, (a, b) => a + b.minutes);
      final free = math.max(0, 1440 - occupied);
      if (free > 0) avg.add(_TimeSlice(_TimeCat.free, free));
      _lastData = avg;
      return avg;
    } catch (_) {
      _lastData = const [];
      return const [];
    }
  }

  List<_TimeSlice> _daySlices() {
    final totals = _exclusiveMinutes(widget.feed.segments);
    final plan = widget.feed.plan;
    if (plan != null) {
      final plannedSleep = _sleepMinutes(
        plan.sleepActualMin ?? plan.sleepPlannedMin,
        plan.wakeActualMin ?? plan.wakePlannedMin,
      );
      if (plannedSleep != null) {
        totals[_TimeCat.sleep] =
            math.max(totals[_TimeCat.sleep] ?? 0, plannedSleep);
      }
    }
    final occupied = totals.values.fold<int>(0, (a, b) => a + b);
    final free = math.max(0, 24 * 60 - occupied);
    if (free > 0) totals[_TimeCat.free] = free;
    return totals.entries
        .where((e) => e.value > 0)
        .map((e) => _TimeSlice(e.key, e.value))
        .toList()
      ..sort((a, b) => b.minutes.compareTo(a.minutes));
  }

  String _fmtHM(int minutes) {
    if (minutes < 60) return '${minutes}м';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}ч' : '${h}ч ${m}м';
  }

  String _periodLabel() {
    switch (_period) {
      case _TimePeriod.day:
        return 'СЕГОДНЯ';
      case _TimePeriod.week:
        return 'ЗА НЕДЕЛЮ · СРЕДНЕЕ';
      case _TimePeriod.month:
        return 'ЗА МЕСЯЦ · СРЕДНЕЕ';
    }
  }

  @override
  Widget build(BuildContext context) {
    // Подписка на глобальную тему — пересборка при переключении.
    context.watch<ZalThemeProvider>();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return FutureBuilder<List<_TimeSlice>>(
      future: _future,
      initialData: _lastData,
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return SizedBox(
            height: _expanded ? 300 : _collapsedBarH,
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: _Zal.sage),
              ),
            ),
          );
        }
        final slices = snap.data!;
        return AnimatedCrossFade(
          duration: Duration(milliseconds: reduce ? 0 : 340),
          sizeCurve: Curves.easeInOutCubic,
          firstCurve: Curves.easeOutCubic,
          secondCurve: Curves.easeOutCubic,
          crossFadeState:
          _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          firstChild: _collapsed(slices, reduce),
          secondChild: _expandedView(slices, reduce),
        );
      },
    );
  }

  Widget _collapsed(List<_TimeSlice> slices, bool reduce) {
    final chart = _prepareChart(slices);
    final arcs = _arcsOf(chart);
    final total = chart.fold<int>(0, (a, b) => a + b.minutes);
    return SizedBox(
      width: double.infinity,
      height: _collapsedBarH,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 20,
            top: 0,
            bottom: 0,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('КУДА УХОДИТ',
                      style: GoogleFonts.inter(
                          color: _Zal.sage,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.35,
                          height: 1.1)),
                  const SizedBox(height: 3),
                  Text('ВРЕМЯ',
                      style: GoogleFonts.inter(
                          color: _Zal.sage,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.35,
                          height: 1.1)),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.center,
            child: _miniDonut(arcs, total, reduce),
          ),
        ],
      ),
    );
  }

  Widget _miniDonut(List<_DonutArc> arcs, int total, bool reduce) {
    final centerText = total <= 0
        ? '—'
        : (total < 60 ? '${total}м' : '${total ~/ 60}ч');
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final t = reduce ? 0.5 : _pulse.value;
        return Transform.scale(
          scale: 1.0 + t * 0.035,
          child: Semantics(
            button: true,
            label: 'Развернуть диаграмму времени',
            value: total > 0 ? _fmtHM(total) : null,
            child: Tooltip(
              message: 'Открыть диаграмму',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _setExpanded(true),
                child: SizedBox(
                  width: _miniDonutD + 16,
                  height: _miniDonutD + 16,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: _miniDonutD,
                        height: _miniDonutD,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _Zal.sage.withOpacity(.16 + t * .26),
                              blurRadius: 14 + t * 16,
                              spreadRadius: 1 + t * 3,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: _miniDonutD,
                        height: _miniDonutD,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _Zal.paper,
                          border: Border.all(
                            color: _Zal.sage.withOpacity(.30 + t * .40),
                            width: 1.4,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: _miniDonutD,
                        height: _miniDonutD,
                        child: CustomPaint(
                          painter: _DonutPainter(
                            arcs: arcs,
                            progress: 1,
                            ringW: 10,
                            selected: null,
                            overlap: true,
                          ),
                        ),
                      ),
                      Text(centerText,
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.5,
                              height: 1)),
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _Zal.forest,
                            shape: BoxShape.circle,
                            border:
                            Border.all(color: _Zal.canvas, width: 2),
                          ),
                          child: Icon(Icons.open_in_full_rounded,
                              size: 9, color: _Zal.lime),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _expandedView(List<_TimeSlice> slices, bool reduce) {
    final onlyFree = slices.every((s) => s.cat == _TimeCat.free);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: _Zal.sage.withOpacity(.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(Icons.pie_chart_outline_rounded,
                    size: 15, color: _Zal.sage),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('КУДА УХОДИТ ВРЕМЯ',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: _Zal.sage,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.3)),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(_periodLabel(),
                          maxLines: 1,
                          style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.3)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _periodSwitcher(),
              const SizedBox(width: 8),
              _collapseButton(),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (slices.isEmpty || onlyFree)
          SizedBox(
            height: 150,
            child: Center(
              child: Text(
                'Пока нет данных — добавь события в ленту',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    color: _Zal.muted, fontSize: 11, height: 1.4),
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _content(slices, reduce),
          ),
      ],
    );
  }

  Widget _collapseButton() {
    return Tooltip(
      message: 'Свернуть',
      child: Material(
        color: _Zal.paper,
        shape: CircleBorder(side: BorderSide(color: _Zal.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _setExpanded(false),
          child: SizedBox(
            width: 30,
            height: 30,
            child: Icon(Icons.keyboard_arrow_up_rounded,
                size: 18, color: _Zal.sage),
          ),
        ),
      ),
    );
  }

  Widget _periodSwitcher() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _Zal.paperAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _periodBtn('Д', 'День', _TimePeriod.day),
          _periodBtn('Н', 'Неделя', _TimePeriod.week),
          _periodBtn('М', 'Месяц', _TimePeriod.month),
        ],
      ),
    );
  }

  Widget _periodBtn(String label, String hint, _TimePeriod p) {
    final active = _period == p;
    return Tooltip(
      message: hint,
      child: GestureDetector(
        onTap: () => _setPeriod(p),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? _Zal.forest : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(label,
              style: GoogleFonts.inter(
                  color: active ? _Zal.lime : _Zal.muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }

  Widget _content(List<_TimeSlice> slices, bool reduce) {
    final freeMin = slices
        .where((s) => s.cat == _TimeCat.free)
        .fold<int>(0, (a, b) => a + b.minutes);
    final chart = _prepareChart(slices);
    final chartTotal = chart.fold<int>(0, (a, b) => a + b.minutes);
    final pcts = _exactPcts(chart.map((e) => e.minutes).toList(), chartTotal);
    final sel = (_selected != null && chart.any((e) => e.cat == _selected))
        ? _selected
        : null;
    final arcs = _arcsOf(chart);

    return LayoutBuilder(builder: (ctx, cons) {
      final W = cons.maxWidth;
      final d =
      math.min(_donutMaxD, math.max(140.0, W - 2 * (_donutLabelW + 4)));
      final ringW = (d * 0.16).clamp(18.0, 34.0);
      final outerR = d / 2 - 2;
      final midR = outerR - ringW / 2;
      final sideAvail = (W - d) / 2;
      final labelW = math.max(44.0, math.min(_donutLabelW, sideAvail - 6));
      final sideGap = math.max(2.0, sideAvail - labelW - 2);
      final baseH = d + 84;
      final needH = chart.length * 38 + 40;
      final boxH = math.max(baseH, needH).toDouble();
      final cx = W / 2;
      final cy = boxH / 2;
      final edgeR = cx + outerR + sideGap;
      final edgeL = cx - outerR - sideGap;

      final labels = <_DonutLabel>[];
      for (var i = 0; i < arcs.length; i++) {
        final a = arcs[i];
        final mid = (a.f0 + a.f1) / 2;
        final rad = (-90 + 360 * mid) * math.pi / 180;
        final right = math.cos(rad) >= 0;
        final anchorR = outerR + 5 + (sel == a.cat ? 3 : 0);
        final y = cy + math.sin(rad) * (outerR + 14);
        labels.add(_DonutLabel(
            a.cat, pcts[i], chart[i].minutes, rad, right, anchorR, y));
      }
      const labelStep = 38.0;
      for (final side in [true, false]) {
        final list = labels.where((l) => l.right == side).toList()
          ..sort((a, b) => a.y.compareTo(b.y));
        var prev = -1e9;
        for (final l in list) {
          var y = l.y;
          if (y < 22) y = 22;
          if (y < prev + labelStep) y = prev + labelStep;
          l.y = y;
          prev = y;
        }
        var next = boxH - 22;
        for (var i = list.length - 1; i >= 0; i--) {
          if (list[i].y > next) list[i].y = next;
          next = list[i].y - labelStep;
        }
      }

      final centerW = (midR - ringW / 2) * 2 * 0.94;
      final selIdx = sel == null ? -1 : chart.indexWhere((e) => e.cat == sel);
      final selSlice = selIdx >= 0 ? chart[selIdx] : null;
      final selPct = selIdx >= 0 ? pcts[selIdx] : null;

      return Column(
        children: [
          SizedBox(
            width: W,
            height: boxH,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: cx - d / 2,
                  top: cy - d / 2,
                  width: d,
                  height: d,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (det) =>
                        _onDonutTap(det.localPosition, d, ringW, arcs),
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(_period),
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: reduce ? 0 : 700),
                      curve: Curves.easeOutCubic,
                      builder: (_, t, __) => CustomPaint(
                        painter: _DonutPainter(
                          arcs: arcs,
                          progress: t,
                          ringW: ringW,
                          selected: sel,
                          overlap: true,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _DonutLeadersPainter(
                        labels: labels,
                        cx: cx,
                        cy: cy,
                        edgeR: edgeR,
                        edgeL: edgeL,
                        selected: sel,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Center(
                    child: SizedBox(
                      width: centerW,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (sel != null) {
                            HapticFeedback.selectionClick();
                            setState(() => _selected = null);
                          }
                        },
                        child: _center(selSlice, chartTotal, selPct, reduce),
                      ),
                    ),
                  ),
                ),
                for (final l in labels)
                  Positioned(
                    left: l.right ? edgeR : edgeL - labelW,
                    top: l.y - 15,
                    width: labelW,
                    child: _labelRow(l, sel),
                  ),
              ],
            ),
          ),
          if (freeMin > 0) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('☕', style: TextStyle(fontSize: 11)),
                const SizedBox(width: 6),
                Text('Свободно · ${_fmtHM(freeMin)}',
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ],
      );
    });
  }

  void _onDonutTap(
      Offset local, double d, double ringW, List<_DonutArc> arcs) {
    final v = local - Offset(d / 2, d / 2);
    final r = v.distance;
    final midR = d / 2 - 2 - ringW / 2;
    if (r < midR - ringW / 2 - 4 || r > midR + ringW / 2 + 8) {
      if (_selected != null) setState(() => _selected = null);
      return;
    }
    var deg = math.atan2(v.dy, v.dx) * 180 / math.pi + 90;
    var a = deg % 360;
    if (a < 0) a += 360;
    final f = a / 360;
    _TimeCat? hit;
    for (final arc in arcs) {
      if (f >= arc.f0 && f < arc.f1) {
        hit = arc.cat;
        break;
      }
    }
    if (hit == null) return;
    HapticFeedback.selectionClick();
    setState(() => _selected = _selected == hit ? null : hit);
  }

  Widget _center(_TimeSlice? s, int chartTotal, int? selPct, bool reduce) {
    final big = s != null ? _fmtHM(s.minutes) : _fmtHM(chartTotal);
    final caption = s != null
        ? s.cat.label.toUpperCase()
        : (_period == _TimePeriod.day ? 'ЗАНЯТО' : 'В СРЕДНЕМ');
    return AnimatedSwitcher(
      duration: Duration(milliseconds: reduce ? 0 : 220),
      transitionBuilder: (c, a) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
          scale: Tween(begin: .92, end: 1.0).animate(a),
          child: c,
        ),
      ),
      child: Column(
        key: ValueKey(s?.cat.name ?? 'total'),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (s != null) Text(s.cat.emoji, style: const TextStyle(fontSize: 16)),
          if (s != null) const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(big,
                style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: s != null ? 30 : 34,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    letterSpacing: -1.4)),
          ),
          const SizedBox(height: 4),
          Text(caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2)),
          if (s != null && selPct != null) ...[
            const SizedBox(height: 3),
            Text('$selPct%',
                style: GoogleFonts.inter(
                    color: s.cat.color,
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
          ],
        ],
      ),
    );
  }

  Widget _labelRow(_DonutLabel l, _TimeCat? sel) {
    final selected = sel == l.cat;
    final dim = sel != null && !selected;
    final dot = Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: l.cat.color,
        shape: BoxShape.circle,
        border: selected ? Border.all(color: _Zal.ink, width: 1.5) : null,
      ),
    );
    final text = Expanded(
      child: Column(
        crossAxisAlignment:
        l.right ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Text(l.cat.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  color: _Zal.ink, fontSize: 10, fontWeight: FontWeight.w800)),
          const SizedBox(height: 1),
          Text('${_fmtHM(l.minutes)} · ${l.pct}%',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w700)),
        ],
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selected = selected ? null : l.cat);
      },
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: dim ? .40 : 1,
        child: Row(
          children: [
            if (l.right) dot,
            if (l.right) const SizedBox(width: 6),
            text,
            if (!l.right) const SizedBox(width: 6),
            if (!l.right) dot,
          ],
        ),
      ),
    );
  }
}

// ============================================================
// HERO PAIR — стекло
// ============================================================
class _HeroCards extends StatefulWidget {
  final DayFeedProvider feed;
  const _HeroCards({required this.feed});

  @override
  State<_HeroCards> createState() => _HeroCardsState();
}

class _HeroCardsState extends State<_HeroCards> {
  int _focus = 0;

  void _set(int v) {
    if (_focus == v) return;
    HapticFeedback.selectionClick();
    setState(() => _focus = v);
  }

  Color _energyAccent() {
    final b = widget.feed.battery;
    return b.isCritical ? _Zal.rose : (b.isLow ? _Zal.yellow : _Zal.sage);
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    return LayoutBuilder(builder: (ctx, cons) {
      final W = cons.maxWidth;
      final span = W - _heroGap;
      final idleW = math.max(_heroIdleMinW, span * 0.26);
      final mainW = span - idleW;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _card(
            index: 0,
            width: _focus == 0 ? mainW : idleW,
            accent: _Zal.sage,
            icon: Icons.play_circle_fill_rounded,
            onTap: () {
              if (_focus == 0) {
                final cur = widget.feed.currentSegment;
                if (cur != null) {
                  HapticFeedback.selectionClick();
                  showSegmentSheet(context, widget.feed, segment: cur);
                }
              } else {
                _set(0);
              }
            },
            main: _nowMain(),
            idle: _nowIdle(),
          ),
          const SizedBox(width: _heroGap),
          _card(
            index: 1,
            width: _focus == 1 ? mainW : idleW,
            accent: _energyAccent(),
            icon: Icons.bolt_rounded,
            onTap: () => _set(1),
            main: _energyMain(),
            idle: _energyIdle(),
          ),
        ],
      );
    });
  }

  Widget _card({
    required int index,
    required double width,
    required Color accent,
    required IconData icon,
    required VoidCallback onTap,
    required Widget main,
    required Widget idle,
  }) {
    final active = _focus == index;
    final dark = Zal.isDark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
      width: width,
      height: _heroH,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: dark
            ? _Zal.paper.withOpacity(active ? .95 : .70)
            : Colors.white.withOpacity(active ? 0.22 : 0.12),
        border: Border.all(
          color: active
              ? accent.withOpacity(0.55)
              : (dark ? _Zal.line : Colors.white.withOpacity(0.35)),
          width: active ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: dark
                ? Colors.black.withOpacity(active ? .28 : .18)
                : const Color(0xFF344333).withOpacity(active ? .10 : .06),
            blurRadius: active ? 20 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                    active ? 14 : 8, 12, active ? 14 : 8, 12),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: .94, end: 1).animate(anim),
                      child: child,
                    ),
                  ),
                  child: SizedBox(
                    key: ValueKey('hero$index-$active'),
                    width: double.infinity,
                    height: double.infinity,
                    child: active ? main : idle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _idleShell(Color accent, IconData icon, Widget value, String label) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: accent.withOpacity(.20),
            shape: BoxShape.circle,
            border: Border.all(color: accent.withOpacity(.40)),
          ),
          child: Icon(icon, size: 17, color: accent),
        ),
        const SizedBox(height: 9),
        value,
        const SizedBox(height: 3),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontSize: 7.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                color: accent)),
      ],
    );
  }

  Widget _nowIdle() {
    final cur = widget.feed.currentSegment;
    return _idleShell(
      _Zal.sage,
      Icons.play_circle_fill_rounded,
      Text(cur?.type.emoji ?? '🌿', style: const TextStyle(fontSize: 24)),
      'ДЕЛА',
    );
  }

  Widget _energyIdle() {
    final b = widget.feed.battery;
    return _idleShell(
      _energyAccent(),
      Icons.bolt_rounded,
      Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('${b.percent}',
              style: GoogleFonts.manrope(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: _Zal.ink,
                  height: 1,
                  letterSpacing: -1)),
          Padding(
            padding: const EdgeInsets.only(bottom: 2, left: 1),
            child: Text('%',
                style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: _Zal.muted)),
          ),
        ],
      ),
      'ЭНЕРГИЯ',
    );
  }

  Widget _nowMain() {
    final feed = widget.feed;
    final cur = feed.currentSegment;
    final next = feed.nextSegment;
    final title =
    cur != null ? (cur.title ?? cur.type.displayName) : 'Свободное время';
    double progress = 0;
    if (cur != null && cur.effectiveEndMin != null) {
      final st = cur.effectiveStartMin ?? feed.nowMinutes;
      final total = cur.effectiveEndMin! - st;
      if (total > 0) {
        progress = ((feed.nowMinutes - st) / total).clamp(0.0, 1.0);
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                  color: _Zal.sage.withOpacity(.20),
                  borderRadius: BorderRadius.circular(9)),
              child: Icon(Icons.play_circle_fill_rounded,
                  size: 15, color: _Zal.sage),
            ),
            const SizedBox(width: 8),
            Text('ДЕЛА',
                style: GoogleFonts.inter(
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                    color: _Zal.sage)),
          ],
        ),
        const SizedBox(height: 10),
        Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _Zal.ink,
                letterSpacing: -.4)),
        const SizedBox(height: 3),
        Text(
            cur != null
                ? '${formatDayMinutes(cur.effectiveStartMin ?? feed.nowMinutes)}'
                ' – ${formatDayMinutes(cur.effectiveEndMin ?? feed.nowMinutes)}'
                : 'Нет активных событий',
            style: GoogleFonts.inter(fontSize: 11, color: _Zal.muted)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: progress),
            duration: const Duration(milliseconds: 620),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => LinearProgressIndicator(
              value: v,
              minHeight: 5,
              backgroundColor: _Zal.track,
              valueColor: AlwaysStoppedAnimation<Color>(_Zal.sage),
            ),
          ),
        ),
        const Spacer(),
        Container(height: 1, color: _Zal.line),
        const SizedBox(height: 9),
        Text('ДАЛЕЕ',
            style: GoogleFonts.inter(
                fontSize: 8,
                fontWeight: FontWeight.w900,
                color: _Zal.muted,
                letterSpacing: 1.2)),
        const SizedBox(height: 5),
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                  color:
                  next != null ? segmentTypeColor(next.type) : _Zal.line,
                  shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                  next != null
                      ? (next.title ?? next.type.displayName)
                      : 'Дальше планов нет',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _Zal.ink)),
            ),
            if (next?.effectiveStartMin != null)
              Text(formatDayMinutes(next!.effectiveStartMin!),
                  style: GoogleFonts.manrope(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _Zal.sage)),
          ],
        ),
      ],
    );
  }

  Widget _energyMain() {
    final b = widget.feed.battery;
    final color = _energyAccent();
    final level = b.level.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                  color: color.withOpacity(.20),
                  borderRadius: BorderRadius.circular(9)),
              child: Icon(Icons.bolt_rounded, size: 15, color: color),
            ),
            const SizedBox(width: 8),
            Text('ЭНЕРГИЯ',
                style: GoogleFonts.inter(
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                    color: color)),
          ],
        ),
        const SizedBox(height: 11),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${b.percent}',
                style: GoogleFonts.manrope(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    color: _Zal.ink,
                    height: 1,
                    letterSpacing: -1.6)),
            Padding(
              padding: const EdgeInsets.only(bottom: 4, left: 2),
              child: Text('%',
                  style: GoogleFonts.manrope(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _Zal.muted)),
            ),
            const Spacer(),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: color.withOpacity(.20),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(
                  b.isCritical ? 'КРИТИЧНО' : (b.isLow ? 'НИЗКО' : 'НОРМА'),
                  style: GoogleFonts.inter(
                      fontSize: 7.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .8,
                      color: color)),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Row(
          children: List.generate(10, (i) {
            final filled = (i / 10) < level;
            return Expanded(
              child: AnimatedContainer(
                duration: Duration(milliseconds: 420 + i * 40),
                curve: Curves.easeOutCubic,
                height: 9,
                margin: EdgeInsets.only(right: i == 9 ? 0 : 2),
                decoration: BoxDecoration(
                  color: filled ? color : _Zal.track,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
        const Spacer(),
        Container(height: 1, color: _Zal.line),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _miniStat('ВОССТ.', '${b.charge.round()}%'),
            _miniStat('НАГРУЗКА', '${b.drain.round()}'),
            _miniStat('СОН', '${_fmtDecimal(b.sleepHours, 1)} ч'),
          ],
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 8, fontWeight: FontWeight.w600, color: _Zal.muted)),
        const SizedBox(height: 2),
        Text(value,
            style: GoogleFonts.inter(
                fontSize: 11.5, fontWeight: FontWeight.w800, color: _Zal.ink)),
      ],
    );
  }
}

// ============================================================
// ЭКРАН
// ============================================================
class DayFeedScreen extends StatefulWidget {
  final bool isDark;
  const DayFeedScreen({super.key, this.isDark = false});

  @override
  State<DayFeedScreen> createState() => _DayFeedScreenState();
}

class _DayFeedScreenState extends State<DayFeedScreen>
    with SingleTickerProviderStateMixin {
  static const _weekLabels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
  static const _weekdaysFull = [
    'Понедельник', 'Вторник', 'Среда', 'Четверг',
    'Пятница', 'Суббота', 'Воскресенье',
  ];
  static const _monthsGen = [
    'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
    'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
  ];

  late final AnimationController _pulse;
  final ScrollController _scroll = ScrollController();
  final ScrollController _hScroll = ScrollController();
  final ValueNotifier<bool> _sticky = ValueNotifier(false);

  bool _reduceMotion = false;
  double _scale = 2.0;
  bool _attached = false;
  bool _alarmReady = false;
  Map<String, List<Color>> _weekDots = {};
  String _dotsMondayKey = '';
  int _dotsRevision = -1;
  String? _background;
  String _profileName = 'Спортсмен';

  /// Кэш для сравнения — сам расчёт идёт в геттере ниже.
  bool _cachedLightIcons = true;

  /// Светлые системные надписи: поверх фото или в тёмной теме.
  bool get _lightStatusIcons {
    if (_sticky.value) return Zal.isDark;
    return _background != null || Zal.isDark;
  }

  Map<String, Set<String>> _trackerExclusions = {};

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _scroll.addListener(_onScroll);
    _loadScale();
    _loadPreferences();
    _loadTrackerExclusions();
    _initAlarm();
    DaySettings.instance.load();
    DaySettings.instance.addListener(_onDaySettingsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ReminderBurst.attach(() => context);
      ReminderBurst.maybeAutoShow(context);
    });
  }

  Future<void> _loadTrackerExclusions() async {
    final ex = await loadTrackerExclusions();
    if (!mounted) return;
    setState(() => _trackerExclusions = ex);
  }

  SegmentMeta? _metaFor(DayFeedProvider feed, DaySegment s) {
    NutritionProvider? n;
    FitnessProvider? f;
    try {
      n = context.read<NutritionProvider>();
    } catch (_) {}
    try {
      f = context.read<FitnessProvider>();
    } catch (_) {}
    return resolveSegmentMeta(
      feed: feed,
      segment: s,
      nutrition: n,
      fitness: f,
      exclusions: _trackerExclusions,
    );
  }

  Future<void> _openSegmentChooser(DayFeedProvider feed, DaySegment s) async {
    await showSegmentChooser(context, feed, s);
    if (mounted) _loadTrackerExclusions();
  }

  void _onDaySettingsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initAlarm() async {
    try {
      await DayAlarmService.instance.init();
      if (mounted) setState(() => _alarmReady = true);
    } catch (_) {}
  }

  void _syncStatusIcons() {
    final v = _lightStatusIcons;
    if (v != _cachedLightIcons && mounted) {
      setState(() => _cachedLightIcons = v);
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    _sticky.value = _scroll.position.pixels > 150;
    _syncStatusIcons();
  }

  Future<void> _loadScale() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _scale =
          (prefs.getDouble('day_feed_scale') ?? 2.0).clamp(1.0, 4.0).toDouble();
    });
  }

  Future<void> _setScale(double v) async {
    HapticFeedback.selectionClick();
    setState(() => _scale = v.clamp(1.0, 4.0).toDouble());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('day_feed_scale', _scale);
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _profileName = prefs.getString('profile_name') ?? 'Спортсмен';
      _background = prefs.getString('day_feed_bg_image');
      _cachedLightIcons = _lightStatusIcons;
    });
  }

  Future<void> _saveBackground(String? path) async {
    final prefs = await SharedPreferences.getInstance();
    if (path == null) {
      await prefs.remove('day_feed_bg_image');
    } else {
      await prefs.setString('day_feed_bg_image', path);
    }
    if (!mounted) return;
    setState(() {
      _background = path;
      _cachedLightIcons = _lightStatusIcons;
    });
    HapticFeedback.lightImpact();
  }

  Future<void> _loadWeekDots(DayFeedProvider feed, DateTime monday) async {
    try {
      final types = await feed.segmentTypesByDay(
          monday, monday.add(const Duration(days: 6)));
      if (!mounted) return;
      final map = <String, List<Color>>{};
      for (var i = 0; i < 7; i++) {
        final key = dayKeyOf(monday.add(Duration(days: i)));
        map[key] = (types[key] ?? const <SegmentType>[])
            .map(segmentTypeColor)
            .toList();
      }
      setState(() => _weekDots = map);
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Подписка на глобальную тему.
    context.watch<ZalThemeProvider>();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _pulse.stop();
      } else {
        _pulse.repeat(reverse: true);
      }
    }
    if (!_attached) {
      _attached = true;
      final feed = context.read<DayFeedProvider>();
      NutritionProvider? nutrition;
      FitnessProvider? fitness;
      try {
        nutrition = context.read<NutritionProvider>();
      } catch (_) {}
      try {
        fitness = context.read<FitnessProvider>();
      } catch (_) {}
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) feed.attachSources(nutrition: nutrition, fitness: fitness);
      });
    }
  }

  @override
  void dispose() {
    ReminderBurst.detach();
    DaySettings.instance.removeListener(_onDaySettingsChanged);
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _hScroll.dispose();
    _sticky.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Widget _pad(Widget child, {double l = 20, double r = 20}) =>
      Padding(padding: EdgeInsets.only(left: l, right: r), child: child);

  TextStyle _labelStyle({
    Color? color,
    double size = 9,
    double spacing = 1.4,
  }) =>
      GoogleFonts.inter(
          color: color ?? _Zal.muted,
          fontSize: size,
          fontWeight: FontWeight.w800,
          letterSpacing: spacing);

  BoxDecoration _surface({
    Color? color,
    double radius = 20,
    Color? borderColor,
  }) =>
      BoxDecoration(
        color: color ?? _Zal.paper,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? _Zal.line),
        boxShadow: [
          BoxShadow(
              color: Zal.cardShadow,
              blurRadius: 18,
              offset: const Offset(0, 7)),
        ],
      );

  Future<bool> _confirmDialog({
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Zal.paper,
        surfaceTintColor: Colors.transparent,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(title,
            style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                letterSpacing: -.4)),
        content: Text(message,
            style: GoogleFonts.inter(
                color: _Zal.muted, fontSize: 12.5, height: 1.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Отмена',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action,
                style: GoogleFonts.inter(
                    color: _Zal.sage,
                    fontSize: 13,
                    fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _openLadder(DayFeedProvider feed) async {
    HapticFeedback.mediumImpact();
    LadderProvider? ladder;
    try {
      ladder = context.read<LadderProvider>();
    } catch (_) {}
    if (ladder == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(
            'Модуль лесенки не подключён — добавь LadderProvider в main.dart',
            style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12),
          ),
          backgroundColor: _Zal.paper,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: _Zal.yellow.withOpacity(.4)),
          ),
        ));
      return;
    }
    FitnessProvider? fitness;
    try {
      fitness = context.read<FitnessProvider>();
    } catch (_) {}
    final lp = ladder;
    final fp = fitness;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            if (fp != null) ChangeNotifierProvider.value(value: fp),
            ChangeNotifierProvider.value(value: lp),
          ],
          child: const LadderSetupScreen(),
        ),
      ),
    );
    if (!mounted) return;
    await feed.syncNow();
    if (mounted) setState(() {});
  }

  Future<void> _copyPreviousDay(DayFeedProvider feed) async {
    HapticFeedback.selectionClick();
    final confirm = await _confirmDialog(
      title: 'Копия предыдущего дня',
      message: 'Плановые события этого дня будут заменены копией '
          'предыдущего. Ручные и автоматические записи, а также '
          'факты подъёма и отбоя останутся.',
      action: 'Копировать',
    );
    if (!confirm || !mounted) return;
    HapticFeedback.mediumImpact();
    await feed.copyFromPreviousDay(feed.selectedDate);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('День скопирован из предыдущего',
            style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12)),
        backgroundColor: _Zal.paper,
        behavior: SnackBarBehavior.floating,
        shape:
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ));
  }

  Future<String?> _pickPhoto(ImageSource source) async {
    try {
      final x = await ImagePicker()
          .pickImage(source: source, imageQuality: 85, maxWidth: 1600);
      if (x == null) return null;
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/day_feed_photos');
      if (!await folder.exists()) await folder.create(recursive: true);
      final name = '${DateTime.now().millisecondsSinceEpoch}_${x.name}';
      final saved = await File(x.path).copy('${folder.path}/$name');
      return saved.path;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Не удалось открыть камеру или галерею',
              style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12)),
          backgroundColor: _Zal.paper,
          behavior: SnackBarBehavior.floating,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ));
      }
      return null;
    }
  }

  // ============================================================
  // ФОТО / ЗАМЕТКИ
  // ============================================================
  Widget _photoImage(String path, {double height = _photoH}) {
    return Image.file(
      File(path),
      height: height,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => SizedBox(
        height: height,
        child: Icon(Icons.broken_image_rounded,
            color: _Zal.muted, size: 20),
      ),
    );
  }

  Future<void> _noteSheet(DayFeedProvider feed,
      {DayNote? note, String? initialPhoto}) async {
    HapticFeedback.selectionClick();
    final editing = note != null;
    final ctrl = TextEditingController(text: note?.text ?? '');
    var timeMin = note?.timeMin ?? feed.nowMinutes;
    String? photoPath = note?.photoPath ?? initialPhoto;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final viewInsets = MediaQuery.of(ctx).viewInsets.bottom;
          final screenH = MediaQuery.sizeOf(ctx).height;
          final sheetH =
          math.min(screenH * .78, math.max(300.0, screenH - viewInsets - 8));
          final canSave = ctrl.text.trim().isNotEmpty || photoPath != null;
          return Padding(
            padding: EdgeInsets.only(bottom: viewInsets),
            child: Container(
              height: sheetH,
              decoration: BoxDecoration(
                color: _Zal.canvas,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                          color: _Zal.line,
                          borderRadius: BorderRadius.circular(5)),
                    ),
                    const SizedBox(height: 17),
                    Row(
                      children: [
                        Expanded(
                          child: Text(editing ? 'Заметка' : 'Новая заметка',
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.6)),
                        ),
                        if (editing)
                          IconButton(
                            onPressed: () async {
                              final nav = Navigator.of(ctx);
                              HapticFeedback.mediumImpact();
                              await feed.deleteNote(note!.id);
                              nav.pop();
                            },
                            icon: Icon(Icons.delete_outline_rounded,
                                color: _Zal.rose, size: 20),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () async {
                                final r = await showDayTimePicker(ctx,
                                    initialMin: timeMin,
                                    title: 'Время заметки');
                                if (r != null) setSheet(() => timeMin = r);
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 13, vertical: 12),
                                decoration: _surface(radius: 14),
                                child: Row(
                                  children: [
                                    Icon(Icons.schedule_rounded,
                                        size: 16, color: _Zal.sage),
                                    const SizedBox(width: 9),
                                    Text(
                                        formatDayMinutes(timeMin) +
                                            (timeMin >= 1440 ? '⁺¹' : ''),
                                        style: GoogleFonts.manrope(
                                            color: _Zal.ink,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w800)),
                                    const Spacer(),
                                    Text('изменить',
                                        style: GoogleFonts.inter(
                                            color: _Zal.muted, fontSize: 10)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 13),
                            TextField(
                              controller: ctrl,
                              maxLines: 4,
                              onChanged: (_) => setSheet(() {}),
                              style: GoogleFonts.inter(
                                  color: _Zal.ink, fontSize: 14, height: 1.45),
                              decoration: InputDecoration(
                                hintText: 'Что важного происходит?',
                                hintStyle:
                                GoogleFonts.inter(color: _Zal.muted),
                                filled: true,
                                fillColor: _Zal.paper,
                                contentPadding: const EdgeInsets.all(15),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide.none),
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (photoPath != null)
                              Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(14),
                                    child: SizedBox(
                                      width: double.infinity,
                                      height: 160,
                                      child:
                                      _photoImage(photoPath!, height: 160),
                                    ),
                                  ),
                                  Positioned(
                                    right: 8,
                                    top: 8,
                                    child: GestureDetector(
                                      onTap: () =>
                                          setSheet(() => photoPath = null),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                            color: _Zal.ink.withOpacity(.75),
                                            shape: BoxShape.circle),
                                        child: Icon(Icons.close_rounded,
                                            size: 14, color: _Zal.canvas),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            if (photoPath != null) const SizedBox(height: 15),
                            Row(
                              children: [
                                Expanded(
                                  child: _sheetBtn(
                                      Icons.photo_library_rounded,
                                      'Галерея', () async {
                                    final p =
                                    await _pickPhoto(ImageSource.gallery);
                                    if (p != null) {
                                      setSheet(() => photoPath = p);
                                    }
                                  }),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: _sheetBtn(Icons.photo_camera_rounded,
                                      'Камера', () async {
                                        final p =
                                        await _pickPhoto(ImageSource.camera);
                                        if (p != null) {
                                          setSheet(() => photoPath = p);
                                        }
                                      }),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: canSave
                            ? () async {
                          final nav = Navigator.of(ctx);
                          final text = ctrl.text.trim();
                          HapticFeedback.lightImpact();
                          if (editing) {
                            await feed.updateNote(DayNote(
                              id: note!.id,
                              dayKey: note.dayKey,
                              timeMin: timeMin,
                              text: text,
                              photoPath: photoPath,
                              createdAt: note.createdAt,
                            ));
                          } else {
                            await feed.addNote(
                                text: text,
                                timeMin: timeMin,
                                photoPath: photoPath);
                          }
                          nav.pop();
                        }
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: _Zal.forest,
                          disabledBackgroundColor: _Zal.line,
                          foregroundColor: _Zal.lime,
                          disabledForegroundColor: _Zal.muted,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                        ),
                        child: Text('СОХРАНИТЬ ЗАМЕТКУ',
                            style: GoogleFonts.inter(
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                                fontSize: 11)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    ctrl.dispose();
  }

  Widget _sheetBtn(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _Zal.line),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: _Zal.sage),
              const SizedBox(width: 7),
              Text(label,
                  style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ПРИЁМЫ ПИЩИ
  // ============================================================
  Future<void> _toggleMeal(DayFeedProvider feed, PlanMeal meal) async {
    NutritionProvider? nutrition;
    try {
      nutrition = context.read<NutritionProvider>();
    } catch (_) {}
    if (nutrition == null) return;
    HapticFeedback.mediumImpact();
    final eaten = meal.isCompleted && meal.note != 'Пропущено';
    if (eaten) {
      await nutrition.unmarkMealAsCompleted(meal.id);
    } else {
      final raw = meal.portions;
      final portions = raw is num ? raw.toDouble() : 1.0;
      await nutrition.markMealAsCompleted(meal.id,
          portions: portions, date: feed.selectedDate);
    }
    await feed.syncNow();
    if (mounted) _loadTrackerExclusions();
  }

  Future<void> _toggleMealGroup(DayFeedProvider feed, MealMeta meal) async {
    NutritionProvider? nutrition;
    try {
      nutrition = context.read<NutritionProvider>();
    } catch (_) {}
    if (nutrition == null) return;
    HapticFeedback.mediumImpact();
    await setMealGroupEaten(
      nutrition: nutrition,
      meal: meal,
      date: feed.selectedDate,
      eaten: !meal.allEaten,
      exclusions: _trackerExclusions,
    );
    await feed.syncNow();
    if (mounted) _loadTrackerExclusions();
  }

  // ============================================================
  // КНОПКИ
  // ============================================================
  Widget _quickIcon({
    required IconData icon,
    required Color accent,
    required String tooltip,
    required VoidCallback onTap,
    double size = 46,
    bool onPhoto = false,
    bool filled = false,
    int badge = 0,
  }) {
    final button = Container(
      decoration: onPhoto && !filled
          ? BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
              color: _Zal.sage.withOpacity(.28),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      )
          : null,
      child: Material(
        color: filled ? null : _Zal.paper,
        shape: CircleBorder(
          side: BorderSide(
            color: filled
                ? Colors.white.withOpacity(.45)
                : accent.withOpacity(.32),
            width: filled ? 1.4 : 1,
          ),
        ),
        child: Ink(
          decoration: filled
              ? BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.sage],
            ),
            boxShadow: [
              BoxShadow(
                  color: _Zal.sage.withOpacity(.30),
                  blurRadius: 12,
                  offset: const Offset(0, 4)),
            ],
          )
              : null,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon,
                  size: size * .50, color: filled ? _Zal.lime : accent),
            ),
          ),
        ),
      ),
    );
    return Tooltip(
      message: tooltip,
      child: badge > 0
          ? Stack(
        clipBehavior: Clip.none,
        children: [
          button,
          Positioned(
            right: -2,
            top: -2,
            child: IgnorePointer(
              child: Container(
                constraints:
                const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _Zal.yellow,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: _Zal.canvas, width: 1.6),
                ),
                child: Text('$badge',
                    style: GoogleFonts.inter(
                        color: _Zal.forest,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        height: 1)),
              ),
            ),
          ),
        ],
      )
          : button,
    );
  }

  Widget _iosRow(_SheetRow row) {
    return InkWell(
      onTap: row.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                  color: row.color.withOpacity(.14),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(row.icon, size: 17, color: row.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(row.label,
                      style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(row.hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 10, height: 1.2)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: _Zal.muted),
          ],
        ),
      ),
    );
  }

  Widget _actionTile(_SheetRow row, {required bool wide}) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: row.onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Zal.line),
          ),
          child: wide
              ? Row(
            children: [
              _tileIcon(row),
              const SizedBox(width: 12),
              Expanded(child: _tileText(row)),
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: _Zal.muted),
            ],
          )
              : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _tileIcon(row),
              const SizedBox(height: 10),
              _tileText(row),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tileIcon(_SheetRow row) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
        color: row.color.withOpacity(.14),
        borderRadius: BorderRadius.circular(11)),
    child: Icon(row.icon, size: 18, color: row.color),
  );

  Widget _tileText(_SheetRow row) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(row.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
              color: _Zal.ink,
              fontSize: 12.5,
              fontWeight: FontWeight.w800)),
      const SizedBox(height: 2),
      Text(row.hint,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
              color: _Zal.muted, fontSize: 9.5, height: 1.25)),
    ],
  );

  Widget _sheetSection(
      String title, IconData icon, Color accent, String subtitle) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
              color: accent.withOpacity(.14),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 14, color: accent),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.inter(
                      color: accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4)),
              const SizedBox(height: 2),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 10, height: 1.2)),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ОБЪЕДИНЁННАЯ ШТОРКА
  // ============================================================
  Future<void> _actionsSheet(DayFeedProvider feed) async {
    HapticFeedback.selectionClick();
    final tools = <_SheetRow>[
      _SheetRow(
        icon: Icons.content_copy_rounded,
        label: 'Копия дня',
        hint: 'Перенести план вчера',
        color: _Zal.sage,
        onTap: () => _copyPreviousDay(feed),
      ),
      _SheetRow(
        icon: Icons.view_module_rounded,
        label: 'Шаблоны',
        hint: 'Готовые расклады дня',
        color: _Zal.blue,
        onTap: () => showTemplatesSheet(context, feed),
      ),
      _SheetRow(
        icon: _alarmReady && DayAlarmService.instance.wakeAlarm?.enabled == true
            ? Icons.alarm_on_rounded
            : Icons.alarm_rounded,
        label: 'Будильник',
        hint: 'Подъём без опозданий',
        color: _Zal.yellow,
        onTap: () async {
          await DayAlarmService.instance.loadDay(feed.selectedDayKey);
          if (!mounted) return;
          showAlarmSheet(context, feed);
        },
      ),
      _SheetRow(
        icon: Icons.stairs_rounded,
        label: 'Лесенка',
        hint: 'Турник, брусья, отжимания — до отказа',
        color: _Zal.sage,
        onTap: () => _openLadder(feed),
      ),
      _SheetRow(
        icon: Icons.photo_camera_rounded,
        label: 'Фото',
        hint: 'Снимок в ленту дня',
        color: _Zal.peach,
        onTap: () async {
          final p = await _pickPhoto(ImageSource.gallery);
          if (p != null && mounted) _noteSheet(feed, initialPhoto: p);
        },
      ),
      _SheetRow(
        icon: Icons.edit_note_rounded,
        label: 'Заметка',
        hint: 'Мысль, событие, итог — с временем и фото',
        color: _Zal.rose,
        onTap: () => _noteSheet(feed),
      ),
    ];
    final modules = <_SheetRow>[
      _SheetRow(
        icon: Icons.insights_rounded,
        label: 'Аналитика',
        hint: 'Куда уходит время и энергия',
        color: _Zal.blue,
        onTap: () => showDayAnalyticsSheet(context, feed),
      ),
      _SheetRow(
        icon: Icons.wb_sunny_rounded,
        label: 'Ритуалы',
        hint: 'Утро и вечер по шагам',
        color: _Zal.yellow,
        onTap: () => showRitualsSheet(context, feed),
      ),
      _SheetRow(
        icon: Icons.nightlight_round,
        label: 'Итог дня',
        hint: 'Что получилось, что перенести',
        color: _Zal.peach,
        onTap: () => showDayDebriefSheet(context, feed),
      ),
      _SheetRow(
        icon: Icons.schedule_rounded,
        label: 'Часы дня',
        hint: 'Якоря приёмов пищи и тренировки',
        color: _Zal.sage,
        onTap: () => showMealAnchorsSheet(context, feed),
      ),
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(.32),
      builder: (ctx) {
        final maxH = MediaQuery.sizeOf(ctx).height * 0.86;
        return ClipRRect(
          borderRadius:
          const BorderRadius.vertical(top: Radius.circular(30)),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              constraints: BoxConstraints(maxHeight: maxH),
              color: _Zal.canvas.withOpacity(.93),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 10),
                    const _SheetHandle(),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(13),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [_Zal.forest, _Zal.sage],
                              ),
                              boxShadow: [
                                BoxShadow(
                                    color: _Zal.sage.withOpacity(.28),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4)),
                              ],
                            ),
                            child: Icon(Icons.dashboard_customize_rounded,
                                size: 20, color: _Zal.lime),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Действия дня',
                                    style: GoogleFonts.manrope(
                                        color: _Zal.ink,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -.5)),
                                const SizedBox(height: 2),
                                Text('Инструменты и модули — в одном месте',
                                    style: GoogleFonts.inter(
                                        color: _Zal.muted, fontSize: 10.5)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Flexible(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _sheetSection(
                                'ИНСТРУМЕНТЫ',
                                Icons.construction_rounded,
                                _Zal.sage,
                                'Быстрые действия с этим днём'),
                            const SizedBox(height: 11),
                            LayoutBuilder(builder: (_, c) {
                              final half = (c.maxWidth - 10) / 2;
                              return Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (var i = 0; i < tools.length; i++)
                                    SizedBox(
                                      width: (i == tools.length - 1 &&
                                          tools.length.isOdd)
                                          ? c.maxWidth
                                          : half,
                                      child: _actionTile(tools[i],
                                          wide: i == tools.length - 1 &&
                                              tools.length.isOdd),
                                    ),
                                ],
                              );
                            }),
                            const SizedBox(height: 22),
                            _sheetSection(
                                'МОДУЛИ ДНЯ',
                                Icons.widgets_rounded,
                                _Zal.blue,
                                'Разборы, ритуалы и ритм суток'),
                            const SizedBox(height: 11),
                            Container(
                              decoration: BoxDecoration(
                                  color: _Zal.paper,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: _Zal.line)),
                              child: Column(
                                children: [
                                  for (var i = 0; i < modules.length; i++) ...[
                                    if (i > 0)
                                      Padding(
                                        padding:
                                        const EdgeInsets.only(left: 60),
                                        child: Container(
                                            height: .8, color: _Zal.line),
                                      ),
                                    _iosRow(modules[i]),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                      child: Material(
                        color: _Zal.paper,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            width: double.infinity,
                            height: 50,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _Zal.line),
                            ),
                            child: Text('Закрыть',
                                style: GoogleFonts.inter(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: _Zal.muted)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _tipsSheet(DayFeedProvider feed) async {
    HapticFeedback.selectionClick();
    final insights = feed.insights;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(.30),
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: Container(
            color: _Zal.canvas.withOpacity(.86),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                              color: _Zal.yellow.withOpacity(.15),
                              borderRadius: BorderRadius.circular(10)),
                          child: Icon(Icons.lightbulb_outline_rounded,
                              size: 17, color: _Zal.yellow),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Идеи на сегодня',
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.3)),
                        ),
                        if (insights.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(
                                color: _Zal.yellow.withOpacity(.16),
                                borderRadius: BorderRadius.circular(20)),
                            child: Text('${insights.length}',
                                style: GoogleFonts.inter(
                                    color: _Zal.gold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (insights.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        children: [
                          Icon(Icons.check_circle_outline_rounded,
                              size: 36, color: _Zal.sage),
                          const SizedBox(height: 12),
                          Text('Всё отлично!',
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text('Сейчас нет идей — продолжай в том же духе.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 11,
                                  height: 1.4)),
                        ],
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        children: [
                          for (var i = 0; i < insights.length; i++) ...[
                            if (i > 0)
                              Padding(
                                padding: const EdgeInsets.only(left: 58),
                                child:
                                Container(height: .8, color: _Zal.line),
                              ),
                            _insightRow(feed, insights[i]),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  Material(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.pop(ctx),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: Center(
                          child: Text('Закрыть',
                              style: GoogleFonts.inter(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: _Zal.muted)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _insightRow(DayFeedProvider feed, DayInsight i) {
    final c = _toneColor(i.tone);
    return InkWell(
      onTap: i.action == 'note' ? () => _noteSheet(feed) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                  color: c.withOpacity(.12),
                  borderRadius: BorderRadius.circular(9)),
              child: Icon(
                  i.tone == InsightTone.success
                      ? Icons.verified_rounded
                      : (i.tone == InsightTone.danger
                      ? Icons.priority_high_rounded
                      : (i.tone == InsightTone.warning
                      ? Icons.warning_amber_rounded
                      : Icons.lightbulb_rounded)),
                  size: 15,
                  color: c),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(i.title,
                      style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(i.message,
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 10.5, height: 1.35)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // НАСТРОЙКИ (меню)
  // ============================================================
  Future<void> _openSettings() async {
    HapticFeedback.mediumImpact();
    final bgLabel = _background == null
        ? 'Не задан'
        : _backgroundNames[_heroBackgrounds
        .indexOf(_background!)
        .clamp(0, _heroBackgrounds.length - 1)];
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _SettingsSheet(
        profileName: _profileName,
        backgroundName: bgLabel,
        hasBackground: _background != null,
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'zal_theme':
        await showZalThemeSheet(context);
        break;
      case 'profile':
        await _openProfileScreen();
        break;
      case 'background':
        await _chooseBackground();
        break;
      case 'clear_background':
        await _saveBackground(null);
        break;
      case 'redo_onboarding':
        await _redoOnboarding();
        break;
    }
  }

  Future<void> _openProfileScreen() async {
    HapticFeedback.mediumImpact();
    FitnessProvider? fitness;
    try {
      fitness = context.read<FitnessProvider>();
    } catch (_) {}
    final stats = fitness?.getStats() ?? <String, dynamic>{};
    int statInt(String key) {
      final v = stats[key];
      return v is num ? v.toInt() : 0;
    }

    double statDouble(String key) {
      final v = stats[key];
      return v is num ? v.toDouble() : 0;
    }

    final result = await Navigator.push<ProfileResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          initialName: _profileName,
          initialEmoji: '💪',
          initialImagePath: '',
          level: 1 + (statInt('totalWorkouts') ~/ 3),
          streak: statInt('currentStreak'),
          totalWorkouts: statInt('totalWorkouts'),
          totalVolume: statDouble('totalVolume'),
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() => _profileName = result.name);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', result.name);
    HapticFeedback.lightImpact();
  }

  Future<void> _chooseBackground() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _BackgroundPickerSheet(
        selected: _background,
        backgrounds: _heroBackgrounds,
        labels: _backgroundNames,
      ),
    );
    if (!mounted || selected == null) return;
    await _saveBackground(selected);
  }

  Future<void> _redoOnboarding() async {
    HapticFeedback.mediumImpact();
    final draft = await OnboardingCommit.draftFromCurrent(context);
    if (!mounted) return;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(
                value: context.read<FitnessProvider>()),
            ChangeNotifierProvider.value(
                value: context.read<NutritionProvider>()),
            ChangeNotifierProvider.value(
                value: context.read<PedometerProvider>()),
            ChangeNotifierProvider.value(
                value: context.read<DayFeedProvider>()),
          ],
          child: OnboardingFlow(initialDraft: draft),
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      await _loadPreferences();
      HapticFeedback.lightImpact();
    }
  }

  // ============================================================
  // ВЕРХНЯЯ ЗОНА
  // ============================================================
  Widget _topZone({
    required DayFeedProvider feed,
    required double topInset,
    required DateTime monday,
    required String todayKey,
  }) {
    final onPhoto = _background != null;
    final topPad = topInset + _zoneTopPad;
    final breath = onPhoto ? _zoneBreathPhoto : _zoneBreathPlain;
    final zoneH = topPad +
        _zoneHeaderH +
        breath +
        _zoneWeekH +
        _zoneWeekCaptionH +
        _zoneBottomPad;
    final weekStart = topPad + _zoneHeaderH + breath;
    final fadeEnd = (weekStart / zoneH).clamp(0.05, 0.99);
    final fadeStart = math.min(0.46, fadeEnd - 0.04);
    final d = math.max(0.001, fadeEnd - fadeStart);

    return Stack(
      children: [
        if (onPhoto)
          Positioned.fill(
            child: ClipRect(
              child: Image.asset(
                _background!,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (_, __, ___) =>
                    ColoredBox(color: _Zal.sageSoft),
              ),
            ),
          ),
        if (onPhoto)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _Zal.canvas.withOpacity(0),
                      _Zal.canvas.withOpacity(0),
                      _Zal.canvas.withOpacity(0.26),
                      _Zal.canvas.withOpacity(0.66),
                      _Zal.canvas.withOpacity(0.93),
                      _Zal.canvas,
                      _Zal.canvas,
                    ],
                    stops: [
                      0.0,
                      fadeStart.clamp(0.0, 0.90),
                      (fadeStart + d * 0.30).clamp(0.0, 0.96),
                      (fadeStart + d * 0.58).clamp(0.0, 0.97),
                      (fadeStart + d * 0.82).clamp(0.0, 0.98),
                      fadeEnd,
                      1.0,
                    ],
                  ),
                ),
              ),
            ),
          ),
        Column(
          children: [
            SizedBox(height: topPad),
            SizedBox(
              height: _zoneHeaderH,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _brandLockup(onPhoto: onPhoto)),
                    const SizedBox(width: 8),
                    ReminderBurstIcon(
                      size: _menuBtn,
                      onPhoto: onPhoto,
                      anchorPriority: 0,
                    ),
                    const SizedBox(width: 8),
                    // 🆕 Глобальный переключатель темы.
                    Transform.translate(
                      offset: const Offset(0, -_menuLift),
                      child: ZalThemeToggle(
                        size: _menuBtn,
                        onPhoto: onPhoto,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Transform.translate(
                      offset: const Offset(0, -_menuLift),
                      child: _quickIcon(
                        icon: Icons.tune_rounded,
                        accent: _Zal.forest,
                        tooltip: 'Меню',
                        size: _menuBtn,
                        onPhoto: onPhoto,
                        onTap: _openSettings,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: breath),
            SizedBox(
              height: _zoneWeekH,
              child: _weekSelector(feed, monday, todayKey),
            ),
            SizedBox(
              height: _zoneWeekCaptionH,
              child: _weekdayCaption(feed),
            ),
            const SizedBox(height: _zoneBottomPad),
          ],
        ),
      ],
    );
  }

  Widget _brandLockup({required bool onPhoto}) {
    final logo = Text(
      'ZalLife',
      maxLines: 1,
      style: GoogleFonts.ruslanDisplay(
        color: onPhoto ? Colors.white : _Zal.forest,
        fontSize: _wordmarkSize,
        height: 1.06,
        letterSpacing: .4,
        shadows: onPhoto ? _glyphShadow() : null,
      ),
    );
    final ornamentColor =
    onPhoto ? Colors.white.withOpacity(.85) : _Zal.sage.withOpacity(.75);
    final diamondColor = onPhoto ? _Zal.lime : _Zal.gold;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: _logoSize,
          height: _logoSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.sage],
            ),
            border: Border.all(
              color: onPhoto
                  ? Colors.white.withOpacity(.82)
                  : _Zal.sage.withOpacity(.45),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: _Zal.sage.withOpacity(onPhoto ? .30 : .22),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/nature_hero21.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Center(
                child: Text('Z',
                    style: GoogleFonts.ruslanDisplay(
                        color: Colors.white, fontSize: _logoSize * .42)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: onPhoto
                    ? logo
                    : ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_Zal.forest, _Zal.sage, _Zal.gold],
                    stops: const [0.0, 0.62, 1.0],
                  ).createShader(bounds),
                  child: logo,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 14, height: 1, color: ornamentColor),
                    const SizedBox(width: 6),
                    Transform.rotate(
                      angle: math.pi / 4,
                      child:
                      Container(width: 5, height: 5, color: diamondColor),
                    ),
                    const SizedBox(width: 6),
                    Text('ОСИЛИТ ДОРОГУ ИДУЩИЙ',
                        style: GoogleFonts.inter(
                            color: onPhoto
                                ? Colors.white.withOpacity(.95)
                                : _Zal.sage,
                            fontSize: _taglineSize,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2.4,
                            shadows: onPhoto ? _glyphShadow() : null)),
                    const SizedBox(width: 6),
                    Transform.rotate(
                      angle: math.pi / 4,
                      child:
                      Container(width: 5, height: 5, color: diamondColor),
                    ),
                    const SizedBox(width: 6),
                    Container(width: 14, height: 1, color: ornamentColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _weekdayCaption(DayFeedProvider feed) {
    final d = feed.selectedDate;
    final weekday = _weekdaysFull[d.weekday - 1];
    final date = '${d.day} ${_monthsGen[d.month - 1]}';
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 18, height: 1, color: _Zal.line),
          const SizedBox(width: 9),
          Text(weekday,
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.2)),
          const SizedBox(width: 7),
          Container(
            width: 4,
            height: 4,
            decoration:
            BoxDecoration(color: _Zal.sage, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(date,
              style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600)),
          const SizedBox(width: 9),
          Container(width: 18, height: 1, color: _Zal.line),
        ],
      ),
    );
  }

  // ============================================================
  // ЛИПКАЯ ПАНЕЛЬ
  // ============================================================
  Widget _stickyBar(DayFeedProvider feed) {
    final cur = feed.currentSegment;
    final next = feed.nextSegment;
    final curLabel = cur == null
        ? 'Свободное время'
        : '${cur.type.emoji} '
        '${(cur.title?.trim().isNotEmpty ?? false) ? cur.title! : cur.type.displayName}';
    final nextLabel = next == null
        ? 'Дальше планов нет'
        : '${next.type.emoji} '
        '${(next.title?.trim().isNotEmpty ?? false) ? next.title! : next.type.displayName}';
    return ValueListenableBuilder<bool>(
      valueListenable: _sticky,
      builder: (_, visible, __) => IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, -1),
          duration: Duration(milliseconds: _reduceMotion ? 0 : 240),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: Duration(milliseconds: _reduceMotion ? 0 : 200),
            child: ClipRect(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  decoration: BoxDecoration(
                    color: _Zal.canvas.withOpacity(.94),
                    border: Border(bottom: BorderSide(color: _Zal.line)),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: SizedBox(
                      height: 70,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      _pulsingDot(_Zal.sage, 6),
                                      const SizedBox(width: 7),
                                      Text(formatDayMinutes(feed.nowMinutes),
                                          style: GoogleFonts.manrope(
                                              color: _Zal.sage,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w900)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(curLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                                color: _Zal.ink,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Icon(Icons.arrow_forward_rounded,
                                          size: 11, color: _Zal.muted),
                                      const SizedBox(width: 6),
                                      Text(
                                          next?.effectiveStartMin != null
                                              ? formatDayMinutes(
                                              next!.effectiveStartMin!)
                                              : '--:--',
                                          style: GoogleFonts.manrope(
                                              color: _Zal.blue,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800)),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(nextLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                                color: _Zal.muted,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ZalThemeToggle(size: 36),
                            const SizedBox(width: 6),
                            _quickIcon(
                                icon: Icons.tune_rounded,
                                accent: _Zal.forest,
                                tooltip: 'Меню',
                                size: 36,
                                onTap: _openSettings),
                            const SizedBox(width: 6),
                            const ReminderBurstIcon(
                              size: 36,
                              anchorPriority: 1,
                            ),
                            const SizedBox(width: 6),
                            _quickIcon(
                                icon: Icons.dashboard_customize_rounded,
                                accent: _Zal.sage,
                                tooltip: 'Инструменты и модули дня',
                                size: 36,
                                filled: true,
                                onTap: () => _actionsSheet(feed)),
                            const SizedBox(width: 6),
                            _quickIcon(
                                icon: Icons.lightbulb_outline_rounded,
                                accent: _Zal.yellow,
                                tooltip: 'Идеи на сегодня',
                                size: 36,
                                badge: feed.insights.length,
                                onTap: () => _tipsSheet(feed)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ПОДЪЁМ / ОТБОЙ
  // ============================================================
  Widget _anchorChip(String label, int? value, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _Zal.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: _labelStyle(size: 6.5, spacing: .8)),
            const SizedBox(height: 2),
            Text(
                value == null
                    ? '—'
                    : '${formatDayMinutes(value)}${value >= 1440 ? '⁺¹' : ''}',
                style: GoogleFonts.manrope(
                    color: value == null ? _Zal.muted : _Zal.ink,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }

  Widget _anchorRow(DayFeedProvider feed, {required bool isWake}) {
    final color = isWake ? _Zal.yellow : _Zal.blue;
    final planned =
    isWake ? feed.plan?.wakePlannedMin : feed.plan?.sleepPlannedMin;
    final actual = isWake ? feed.plan?.wakeActualMin : feed.plan?.sleepActualMin;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
                color: color.withOpacity(.12), shape: BoxShape.circle),
            child: Icon(
                isWake ? Icons.wb_sunny_rounded : Icons.bedtime_rounded,
                color: color,
                size: 15),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isWake ? 'Подъём' : 'Отбой',
                    style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800)),
                Text(
                    isWake
                        ? 'начало дня'
                        : 'цель сна ${(feed.plan?.sleepGoalMin ?? 480) ~/ 60} ч',
                    style:
                    GoogleFonts.inter(color: _Zal.muted, fontSize: 9.5)),
              ],
            ),
          ),
          _anchorChip('ПЛАН', planned, () async {
            final r = await showDayTimePicker(context,
                initialMin: planned ?? (isWake ? 420 : 1380),
                title: isWake ? 'Подъём · план' : 'Отбой · план');
            if (r == null) return;
            isWake ? feed.setWakePlanned(r) : feed.setSleepPlanned(r);
          }),
          const SizedBox(width: 6),
          _anchorChip('ФАКТ', actual, () async {
            final r = await showDayTimePicker(context,
                initialMin: actual ?? planned ?? feed.nowMinutes,
                title: isWake ? 'Подъём · факт' : 'Отбой · факт');
            if (r == null) return;
            isWake ? feed.setWakeActual(r) : feed.setSleepActual(r);
          }),
        ],
      ),
    );
  }

  Widget _pulsingDot(Color color, double size) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, __) {
        final t = _reduceMotion ? .5 : _pulse.value;
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                  color: color.withOpacity(.18 + .2 * t),
                  blurRadius: 4 + 5 * t,
                  spreadRadius: .5 + t),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // ШАГИ + ЧЕК ДНЯ
  // ============================================================
  Widget _hourSpark(Map<int, int> hourly) {
    final hours = List.generate(24, (h) => hourly[h] ?? 0);
    final maxV = hours.fold<int>(0, math.max);
    if (maxV <= 0) return const SizedBox.shrink();
    return SizedBox(
      width: 92,
      height: 32,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var h = 0; h < 24; h++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: .6),
                child: Container(
                    height: 4 + 28 * (hours[h] / maxV),
                    decoration: BoxDecoration(
                        color: _Zal.sage.withOpacity(hours[h] > 0 ? .8 : .16),
                        borderRadius: BorderRadius.circular(1.5))),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dayCloseBand(DayFeedProvider feed, PedometerProvider? pedo) {
    final today = feed.isTodaySelected;
    final total = feed.steps;
    final km = (pedo != null && today) ? pedo.distanceKm : 0.0;
    NutritionProvider? n;
    FitnessProvider? f;
    try {
      n = context.read<NutritionProvider>();
    } catch (_) {}
    try {
      f = context.read<FitnessProvider>();
    } catch (_) {}
    return Container(
      width: double.infinity,
      color: _Zal.paper,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        children: [
          _anchorRow(feed, isWake: false),
          Container(height: 1, color: _Zal.line),
          const SizedBox(height: 14),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _Zal.sageSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.sage.withOpacity(.30)),
                ),
                child: Icon(Icons.directions_walk_rounded,
                    size: 20, color: _Zal.sage),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(today ? 'ЧЕК ДНЯ · ШАГИ' : 'ШАГИ ЗА ЭТОТ ДЕНЬ',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2)),
                    const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(_fmtStepsFull(total),
                                style: GoogleFonts.manrope(
                                    color: _Zal.ink,
                                    fontSize: 27,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.4,
                                    height: 1)),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 2),
                          child: Text('👣', style: TextStyle(fontSize: 16)),
                        ),
                        const SizedBox(width: 4),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(_plural(total, 'шаг', 'шага', 'шагов'),
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600)),
                        ),
                        if (today && km > 0) ...[
                          const SizedBox(width: 9),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text('· ${_fmtDecimal(km, 2)} км',
                                style: GoogleFonts.inter(
                                    color: _Zal.sage,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              _hourSpark(feed.hourlySteps),
            ],
          ),
          DayReceiptExtras(feed: feed, nutrition: n, fitness: f),
        ],
      ),
    );
  }

  // ============================================================
  // КАРТОЧКИ СОБЫТИЙ
  // ============================================================
  BoxDecoration _insertFrame(Color color, double h,
      {bool faded = false, bool isCurrent = false}) {
    final c = color.withOpacity(faded ? .30 : (isCurrent ? .95 : .62));
    return BoxDecoration(
      color: Colors.transparent,
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(_leftR),
        bottomLeft: const Radius.circular(_leftR),
        topRight: Radius.circular(math.min(_cardR, h / 2)),
        bottomRight: Radius.circular(math.min(_cardR, h / 2)),
      ),
      border: Border.all(color: c, width: isCurrent ? 2.0 : 1.4),
    );
  }

  Widget _scoopShape({
    required _RiverProfile profile,
    required double top,
    required Color color,
    required bool isCurrent,
    required bool faded,
    required Widget child,
  }) {
    final borderColor = color.withOpacity(faded ? .30 : (isCurrent ? .95 : .62));
    return CustomPaint(
      foregroundPainter: _ScoopBorderPainter(
          profile: profile,
          top: top,
          color: borderColor,
          width: isCurrent ? 2.0 : 1.4),
      child: ClipPath(
        clipper: _ScoopClipper(profile: profile, top: top),
        child: child,
      ),
    );
  }

  Widget _eventCard(
      DayFeedProvider feed,
      _TItem it,
      double h,
      double w, {
        required bool isCurrent,
        required VoidCallback onCheck,
        _RiverProfile? profile,
        double topInParent = 0,
        SegmentMeta? meta,
      }) {
    final s = it.seg!;
    final color = segmentTypeColor(s.type);
    final meal = meta?.meal;
    final workout = meta?.workout;
    final done = meal != null
        ? meal.allEaten
        : (workout != null ? workout.isDone : s.isDone);
    final skipped =
        s.status == SegmentStatus.skipped || (workout?.isSkipped ?? false);
    final faded = done || skipped;
    final leftPad = profile == null
        ? 14.0
        : math.max(
        14.0, profile.rightAt(topInParent + h / 2) - _riverNarrowW + 10);
    final timeStr =
        '${formatDayMinutes(it.start)} – ${formatDayMinutes(it.end)}';

    Widget content;
    if (meal != null && meal.dishes.isNotEmpty) {
      content = SizedBox(
        width: w,
        height: h,
        child: _MealCardCarousel(
          meal: meal,
          height: h,
          width: w,
          leftPad: leftPad,
          color: color,
          faded: faded,
          timeLabel: timeStr,
          check: _roundCheck(
              done: done, skipped: skipped, color: color, onTap: onCheck),
        ),
      );
    } else if (workout != null) {
      content = SizedBox(
        width: w,
        height: h,
        child: _WorkoutCardFace(
          meta: workout,
          height: h,
          leftPad: leftPad,
          faded: faded,
          timeLabel: timeStr,
          onOpenProgram: () =>
              openActiveProgram(context, programId: workout.programId),
          check: _roundCheck(
              done: done, skipped: skipped, color: color, onTap: onCheck),
        ),
      );
    } else {
      final title = meta?.titleOverride ??
          ((s.title?.trim().isNotEmpty ?? false)
              ? s.title!
              : s.type.displayName);
      final extra = meta?.subtitleExtra;
      final subtitle = extra != null
          ? '$timeStr · $extra'
          : timeStr + (s.comment != null ? ' · ${s.comment}' : '');
      final cover = meta?.coverPath;
      content = Container(
        width: w,
        height: h,
        padding: EdgeInsets.fromLTRB(leftPad, 0, 9, 0),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(
                    color: color.withOpacity(faded ? .25 : .55), width: 1.2),
              ),
              child: ClipOval(
                child: cover != null
                    ? DayMetaImage(
                  path: cover,
                  width: 28,
                  height: 28,
                  memCacheWidth: 84,
                  fallback: Center(
                      child: Text(s.type.emoji,
                          style: const TextStyle(fontSize: 13))),
                )
                    : Center(
                    child: Text(s.type.emoji,
                        style: const TextStyle(fontSize: 13))),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: faded ? _Zal.muted : _Zal.ink,
                          decoration:
                          faded ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 1),
                  Text(subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          fontSize: 9.5, color: _Zal.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _roundCheck(
                done: done, skipped: skipped, color: color, onTap: onCheck),
          ],
        ),
      );
    }

    final framed = profile == null
        ? DecoratedBox(
      decoration:
      _insertFrame(color, h, faded: faded, isCurrent: isCurrent),
      child: content,
    )
        : content;

    final card = profile == null
        ? framed
        : _scoopShape(
      profile: profile,
      top: topInParent,
      color: color,
      isCurrent: isCurrent,
      faded: faded,
      child: framed,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openSegmentChooser(feed, s),
      child: card,
    );
  }

  Widget _roundCheck({
    required bool done,
    required bool skipped,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 34,
        height: 34,
        child: Center(
          child: AnimatedContainer(
            duration: Duration(milliseconds: _reduceMotion ? 0 : 220),
            curve: Curves.easeOutBack,
            width: 27,
            height: 27,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? color : _Zal.paper,
              border: Border.all(
                  color: done ? color : color.withOpacity(.45), width: 1.7),
              boxShadow: [
                BoxShadow(
                    color: done ? color.withOpacity(.38) : Zal.cardShadow,
                    blurRadius: done ? 10 : 5,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: done
                ? const Icon(Icons.check_rounded,
                size: 17, color: Colors.white)
                : skipped
                ? Icon(Icons.close_rounded, size: 15, color: _Zal.muted)
                : null,
          ),
        ),
      ),
    );
  }

  Widget _riverHeader(
      DayFeedProvider feed, _TItem it, double w, bool overlapped,
      {SegmentMeta? meta}) {
    final s = it.seg!;
    final meal = meta?.meal;
    final workout = meta?.workout;
    final done = meal != null
        ? meal.allEaten
        : (workout != null ? workout.isDone : s.isDone);
    final title = meta?.titleOverride ??
        ((s.title?.trim().isNotEmpty ?? false)
            ? s.title!
            : s.type.displayName);
    final extra = meta?.subtitleExtra;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openSegmentChooser(feed, s),
      child: Container(
        width: w,
        padding: overlapped
            ? const EdgeInsets.fromLTRB(10, 6, 10, 6)
            : EdgeInsets.zero,
        decoration: overlapped
            ? BoxDecoration(
            color: _Zal.canvas.withOpacity(.95),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _Zal.line))
            : null,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: done ? _Zal.muted : _Zal.ink,
                          decoration:
                          done ? TextDecoration.lineThrough : null)),
                  const SizedBox(height: 2),
                  Text(
                      '${formatDayMinutes(it.start)} – ${formatDayMinutes(it.end)}'
                          '${extra != null ? ' · $extra' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          fontSize: 10, color: _Zal.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                  color: done ? _Zal.line : _Zal.lime,
                  borderRadius: BorderRadius.circular(8)),
              child: Text(_fmtDur(it.end - it.start),
                  style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: done ? _Zal.muted : _Zal.forest)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _journalSticker(DayFeedProvider feed, _TItem it, double centerX) {
    final cluster = it.photoCluster;
    final n = it.note;
    final path = cluster != null ? cluster.first.photoPath : n!.photoPath;
    final hasPhoto = path != null && File(path).existsSync();
    final extra = cluster != null ? cluster.length - 1 : 0;
    final w = hasPhoto ? _stickerPhotoW : _stickerNoteSize;
    final h = hasPhoto ? _stickerPhotoH : _stickerNoteSize;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _noteSheet(feed, note: cluster != null ? cluster.first : n),
      child: Transform.rotate(
        angle: hasPhoto ? -0.05 : 0.04,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: hasPhoto ? null : _Zal.sageSoft,
                borderRadius: hasPhoto ? BorderRadius.circular(10) : null,
                shape: hasPhoto ? BoxShape.rectangle : BoxShape.circle,
                border:
                hasPhoto ? null : Border.all(color: _Zal.line, width: 2),
                boxShadow: [
                  BoxShadow(
                      color: (hasPhoto ? _Zal.ink : _Zal.sage).withOpacity(.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: hasPhoto
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  File(path!),
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => Container(
                    color: _Zal.sageSoft,
                    child: Icon(Icons.broken_image_rounded,
                        size: 16, color: _Zal.muted),
                  ),
                ),
              )
                  : Icon(Icons.edit_note_rounded, size: 17, color: _Zal.sage),
            ),
            if (extra > 0)
              Positioned(
                right: -6,
                bottom: -6,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                      color: _Zal.forest,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: _Zal.canvas, width: 1.4)),
                  child: Text('+$extra',
                      style: GoogleFonts.inter(
                          color: _Zal.lime,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  double _stickerHeight(_TItem it) =>
      it.hasPhoto ? _stickerPhotoH : _stickerNoteSize;
  double _stickerWidth(_TItem it) =>
      it.hasPhoto ? _stickerPhotoW : _stickerNoteSize;

  // ============================================================
  // КОЛОНКИ + КАСКАД
  // ============================================================
  void _assignColumns(List<_TItem> items) {
    final list = [...items]..sort((a, b) => a.start.compareTo(b.start));
    int i = 0;
    while (i < list.length) {
      final cluster = <_TItem>[list[i]];
      double maxEnd = list[i].end.toDouble();
      int j = i + 1;
      while (j < list.length && list[j].start < maxEnd) {
        cluster.add(list[j]);
        maxEnd = math.max(maxEnd, list[j].end.toDouble());
        j++;
      }
      final colsEnd = <double>[];
      for (final it in cluster) {
        int c = 0;
        while (c < colsEnd.length && colsEnd[c] > it.start) c++;
        if (c == colsEnd.length) {
          colsEnd.add(it.end.toDouble());
        } else {
          colsEnd[c] = it.end.toDouble();
        }
        it.col = c;
      }
      for (final it in cluster) it.maxCols = colsEnd.length;
      i = j;
    }
  }

  void _cascadeVisual(List<_TItem> group,
      {Set<_TItem> fixed = const <_TItem>{}}) {
    final byCol = <int, List<_TItem>>{};
    for (final it in group) byCol.putIfAbsent(it.col, () => []).add(it);
    for (final list in byCol.values) {
      list.sort((a, b) => a.vTop.compareTo(b.vTop));
      _TItem? prev;
      var bottom = -1e9;
      for (final it in list) {
        if (it.vTop < bottom) {
          if (fixed.contains(it)) {
            if (prev != null && !fixed.contains(prev)) {
              prev.vH = math.max(34.0, it.vTop - prev.vTop);
            }
          } else {
            it.vTop = bottom + _cascadeGap;
          }
        }
        final b = it.vTop + it.vH;
        if (b > bottom) bottom = b;
        prev = it;
      }
    }
  }

  // ============================================================
  // ТАЙМЛАЙН
  // ============================================================
  Widget _timelineCanvas(DayFeedProvider feed, PedometerProvider? pedo) {
    final items = <_TItem>[];
    final metaById = <String, SegmentMeta?>{};
    final seenMealTypes = <MealType>{};

    for (final s in feed.segments) {
      final st = s.effectiveStartMin;
      if (st == null) continue;
      final meta = _metaFor(feed, s);
      final meal = meta?.meal;
      if (meal != null && !seenMealTypes.add(meal.mealType)) continue;
      metaById[s.id] = meta;
      items.add(_TItem(
        start: st,
        end: s.effectiveEndMin ?? st + 30,
        seg: s,
        meal: feed.planMealFor(s),
      ));
    }

    final notes = feed.notes.toList()
      ..sort((a, b) => a.timeMin.compareTo(b.timeMin));
    var i = 0;
    while (i < notes.length) {
      final n = notes[i];
      final hasPhoto = n.photoPath != null && File(n.photoPath!).existsSync();
      if (hasPhoto) {
        final cluster = <DayNote>[n];
        var j = i + 1;
        while (j < notes.length &&
            notes[j].photoPath != null &&
            File(notes[j].photoPath!).existsSync() &&
            notes[j].timeMin - cluster.last.timeMin <= 60) {
          cluster.add(notes[j]);
          j++;
        }
        if (cluster.length > 1) {
          items.add(_TItem(
              start: cluster.first.timeMin,
              end: cluster.last.timeMin,
              photoCluster: cluster));
          i = j;
          continue;
        }
      }
      items.add(_TItem(start: n.timeMin, end: n.timeMin, note: n));
      i++;
    }

    if (items.isEmpty) return const SizedBox.shrink();
    items.sort((a, b) => a.start.compareTo(b.start));

    final wake = feed.plan?.wakeActualMin ?? feed.plan?.wakePlannedMin;
    final sleep = feed.plan?.sleepActualMin ?? feed.plan?.sleepPlannedMin;
    final firstStart = items.first.start;
    final lastEnd = items.map((e) => e.end).reduce(math.max);
    final dayStart = math.min(wake ?? firstStart, firstStart) ~/ 60 * 60;
    final dayEnd = (math.max(sleep ?? lastEnd, lastEnd) + 59) ~/ 60 * 60;
    final span = math.max(dayEnd - dayStart, 120);
    final nowMin = feed.nowMinutes;
    final showNow =
        feed.isTodaySelected && nowMin >= dayStart && nowMin <= dayEnd;

    double y(int min) => (min - dayStart) * _scale;
    for (final it in items) {
      it.vTop = y(it.start);
      it.vH = math.max((it.end - it.start) * _scale, _minCardH);
    }

    final journals = items.where((e) => e.isJournal).toList()
      ..sort((a, b) => a.vTop.compareTo(b.vTop));
    items.removeWhere((e) => e.isJournal);

    final stickerTops = <_TItem, double>{};
    final stickerBands = <Offset>[];
    var stickerBottom = -1e9;
    for (final j in journals) {
      final hgt = _stickerHeight(j);
      var top = j.vTop - hgt / 2;
      if (top < stickerBottom + 6) top = stickerBottom + 6;
      stickerTops[j] = top;
      stickerBottom = top + hgt;
      stickerBands.add(Offset(top, top + hgt));
    }

    bool contains(_TItem a, _TItem b) =>
        a.start <= b.start &&
            a.end >= b.end &&
            (a.end - a.start) > (b.end - b.start);

    for (final it in items) {
      _TItem? best;
      for (final o in items) {
        if (identical(o, it)) continue;
        if (contains(o, it) &&
            (best == null || (o.end - o.start) < (best.end - best.start))) {
          best = o;
        }
      }
      it.parent = best;
    }

    final roots = items.where((e) => e.parent == null).toList()
      ..sort((a, b) {
        final d = (b.end - b.start) - (a.end - a.start);
        return d != 0 ? d : a.start.compareTo(b.start);
      });
    for (var a = 0; a < roots.length; a++) {
      for (var b = a + 1; b < roots.length; b++) {
        final x = roots[a];
        final z = roots[b];
        if (z.parent != null) continue;
        if (x.start < z.end && z.start < x.end) z.parent = x;
      }
    }

    _TItem? rootOf(_TItem it) {
      var p = it.parent;
      while (p != null && p.parent != null) p = p.parent;
      return p;
    }

    final rivers = <_TItem>[];
    final childrenOf = <_TItem, List<_TItem>>{};
    for (final it in items) {
      final root = rootOf(it);
      if (root == null) continue;
      if (!childrenOf.containsKey(root)) {
        childrenOf[root] = [];
        rivers.add(root);
      }
      childrenOf[root]!.add(it);
    }

    final topLevel = items.where((e) => rootOf(e) == null).toList();
    _assignColumns(topLevel);
    for (final r in rivers) {
      _assignColumns(childrenOf[r]!);
      _cascadeVisual(childrenOf[r]!);
    }

    final riverRealH = <_TItem, double>{};
    for (final r in rivers) {
      riverRealH[r] = r.vH;
      var bottom = r.vTop + r.vH;
      for (final c in childrenOf[r]!) bottom = math.max(bottom, c.vTop + c.vH);
      r.vH = bottom - r.vTop;
    }
    _cascadeVisual(topLevel, fixed: rivers.toSet());

    final riverDrawH = <_TItem, double>{};
    for (final r in rivers) {
      riverDrawH[r] = math.min(riverRealH[r]!, r.vH);
    }

    final profiles = <_TItem, _RiverProfile>{};
    for (final r in rivers) {
      final dh = riverDrawH[r]!;
      final spans = childrenOf[r]!
          .map((c) => Offset(c.vTop - r.vTop, c.vTop + c.vH - r.vTop))
          .toList()
        ..sort((a, b) => a.dx.compareTo(b.dx));
      final merged = <Offset>[];
      for (final s in spans) {
        final ns = math.max(0.0, math.min(s.dx, dh));
        final ne = math.max(0.0, math.min(s.dy, dh));
        if (merged.isNotEmpty && ns <= merged.last.dy + _mergeGap) {
          merged[merged.length - 1] =
              Offset(merged.last.dx, math.max(merged.last.dy, ne));
        } else {
          merged.add(Offset(ns, ne));
        }
      }
      profiles[r] = _RiverProfile.build(height: dh, scoops: merged);
    }

    _TItem? riverAt(double gy) {
      for (final r in rivers) {
        if (gy >= r.vTop && gy <= r.vTop + r.vH) return r;
      }
      return null;
    }

    final maxCols = items.fold<int>(1, (m, e) => math.max(m, e.maxCols));

    return LayoutBuilder(builder: (context, cons) {
      final W = cons.maxWidth;
      const nestedLeft = _trackX + _branchNestedX;
      const normalLeft = _trackX + _branchNormalX;
      const centerX = _trackX + _riverBaseW / 2;
      const laneShift = normalLeft - nestedLeft;
      final cardW = math.max(_minCardW, W - normalLeft - 14);
      final stride = cardW + _colGap;
      final contentW =
      math.max(W - nestedLeft, laneShift + maxCols * stride + 16);
      final totalW = nestedLeft + contentW;

      final fixed = <Widget>[];
      final scroll = <Widget>[];
      final axis = <Widget>[];
      double maxBottom = 0;

      for (final r in rivers) {
        final s = r.seg!;
        final color = segmentTypeColor(s.type);
        final prof = profiles[r]!;
        fixed.add(Positioned(
          left: _trackX,
          top: r.vTop,
          width: _riverBaseW,
          height: riverDrawH[r]!,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openSegmentChooser(feed, s),
            child: CustomPaint(
              painter:
              _RiverPainter(prof, color.withOpacity(s.isDone ? .4 : .85)),
            ),
          ),
        ));
        maxBottom = math.max(maxBottom, r.vTop + r.vH);
        final firstKidTop = childrenOf[r]!.isEmpty
            ? double.infinity
            : childrenOf[r]!.map((c) => c.vTop).reduce(math.min);
        final headerTop = r.vTop + 2;
        fixed.add(Positioned(
          left: normalLeft,
          top: headerTop,
          width: W - normalLeft - 8,
          child: _riverHeader(
              feed, r, W - normalLeft - 8, firstKidTop < headerTop + 36,
              meta: metaById[s.id]),
        ));
      }

      for (final j in journals) {
        final top = stickerTops[j]!;
        final w = _stickerWidth(j);
        fixed.add(Positioned(
          left: centerX - w / 2,
          top: top,
          child: _journalSticker(feed, j, centerX),
        ));
        maxBottom = math.max(maxBottom, top + _stickerHeight(j));
      }

      void checkAction(_TItem it) {
        final s = it.seg!;
        final meal = metaById[s.id]?.meal;
        if (meal != null) {
          _toggleMealGroup(feed, meal);
          return;
        }
        if (it.meal != null) {
          _toggleMeal(feed, it.meal!);
          return;
        }
        HapticFeedback.mediumImpact();
        (s.isDone || s.status == SegmentStatus.skipped)
            ? feed.resetSegment(s.id)
            : feed.markSegmentDone(s.id);
      }

      for (final r in rivers) {
        final prof = profiles[r]!;
        for (final it in childrenOf[r]!) {
          final left = nestedLeft + it.col * stride;
          final top = it.vTop + _cardInset;
          final h = math.max(it.vH - _cardInset * 2, 34.0);
          final scoop = it.col == 0 ? prof : null;
          final s = it.seg!;
          final isCur = showNow &&
              !s.isDone &&
              s.status != SegmentStatus.skipped &&
              nowMin >= it.start &&
              nowMin < it.end;
          scroll.add(Positioned(
            left: left,
            top: top,
            width: cardW,
            height: h,
            child: _eventCard(feed, it, h, cardW,
                isCurrent: isCur,
                onCheck: () => checkAction(it),
                profile: scoop,
                topInParent: top - r.vTop,
                meta: metaById[s.id]),
          ));
          maxBottom = math.max(maxBottom, top + h);
        }
      }

      for (final it in topLevel) {
        if (rivers.contains(it)) continue;
        final color = segmentTypeColor(it.seg!.type);
        final left = nestedLeft + laneShift + it.col * stride;
        final top = it.vTop + _cardInset;
        final h = math.max(it.vH - _cardInset * 2, 34.0);
        final done = it.seg!.isDone;
        if (it.col == 0) {
          fixed.add(Positioned(
            left: _trackX,
            top: it.vTop,
            width: _riverBaseW,
            height: it.vH,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openSegmentChooser(feed, it.seg!),
              child: Container(
                decoration: BoxDecoration(
                    color: color.withOpacity(done ? .35 : .85),
                    borderRadius: BorderRadius.circular(_riverBaseW / 2)),
              ),
            ),
          ));
        }
        final s = it.seg!;
        final isCur = showNow &&
            !s.isDone &&
            s.status != SegmentStatus.skipped &&
            nowMin >= it.start &&
            nowMin < it.end;
        scroll.add(Positioned(
          left: left,
          top: top,
          width: cardW,
          height: h,
          child: _eventCard(feed, it, h, cardW,
              isCurrent: isCur,
              onCheck: () => checkAction(it),
              meta: metaById[s.id]),
        ));
        maxBottom = math.max(maxBottom, top + h);
      }

      final flow = [...rivers, ...topLevel.where((e) => !rivers.contains(e))]
        ..sort((a, b) => a.vTop.compareTo(b.vTop));

      if (flow.isNotEmpty) {
        final firstTop = flow.first.vTop;
        if (firstTop > 8) {
          fixed.add(Positioned(
            left: centerX - 0.5,
            top: 4,
            width: 1,
            height: firstTop - 6,
            child: CustomPaint(
              painter:
              _VerticalDashedPainter(color: _Zal.muted.withOpacity(.35)),
            ),
          ));
          fixed.add(Positioned(
            left: centerX - 3,
            top: 0,
            child: Container(
              width: 6,
              height: 6,
              decoration:
              BoxDecoration(color: _Zal.yellow, shape: BoxShape.circle),
            ),
          ));
          final mornMin = flow.first.start - dayStart;
          if (mornMin >= 45) {
            fixed.add(Positioned(
              left: normalLeft,
              top: firstTop / 2 - 8,
              child: Text('Утро · ${_fmtDur(mornMin)}',
                  style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500)),
            ));
          }
        }
        final lastBottom = flow.last.vTop + flow.last.vH;
        final tailEnd = y(dayEnd);
        if (tailEnd - lastBottom > 8) {
          fixed.add(Positioned(
            left: centerX - 0.5,
            top: lastBottom + 3,
            width: 1,
            height: tailEnd - lastBottom - 6,
            child: CustomPaint(
              painter:
              _VerticalDashedPainter(color: _Zal.muted.withOpacity(.35)),
            ),
          ));
          fixed.add(Positioned(
            left: centerX - 3,
            top: tailEnd - 6,
            child: Container(
              width: 6,
              height: 6,
              decoration:
              BoxDecoration(color: _Zal.blue, shape: BoxShape.circle),
            ),
          ));
          final eveMin = dayEnd - flow.last.end;
          if (eveMin >= 45) {
            fixed.add(Positioned(
              left: normalLeft,
              top: (lastBottom + tailEnd) / 2 - 8,
              child: Text('Вечер · ${_fmtDur(eveMin)}',
                  style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500)),
            ));
          }
        }
      }

      for (var k = 0; k + 1 < flow.length; k++) {
        final a = flow[k];
        final b = flow[k + 1];
        final gy = a.vTop + a.vH;
        final gh = b.vTop - gy;
        if (gh <= 6) continue;
        fixed.add(Positioned(
          left: centerX - 0.5,
          top: gy + 3,
          width: 1,
          height: gh - 6,
          child: CustomPaint(
            painter:
            _VerticalDashedPainter(color: _Zal.muted.withOpacity(.35)),
          ),
        ));
        final gapMin = b.start - a.end;
        if (gapMin >= 45) {
          final mid = gy + gh / 2;
          fixed.add(Positioned(
            left: centerX - 11,
            top: mid - 11,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                  color: _Zal.paper,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.line)),
              child: Icon(Icons.free_breakfast_rounded,
                  size: 12, color: _Zal.muted),
            ),
          ));
          fixed.add(Positioned(
            left: normalLeft,
            top: mid - 8,
            child: Text('Свободное время · ${_fmtDur(gapMin)}',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 10,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w500)),
          ));
        }
      }

      final hourly = feed.hourlySteps;
      double lastMark = -100;
      for (var m = dayStart; m <= dayEnd; m += 60) {
        final yy = y(m);
        if (yy - lastMark < 32) continue;
        final blocked =
        stickerBands.any((b) => yy + 22 > b.dx && yy - 18 < b.dy);
        if (blocked) continue;
        lastMark = yy;
        final hour = (m ~/ 60) % 24;
        final hs = m >= 1440 ? 0 : (hourly[hour] ?? 0);
        final estimated =
            feed.isTodaySelected && (pedo?.isHourCorrected(hour) ?? false);
        axis.add(Positioned(
          left: 0,
          top: yy - 13,
          width: _axisW,
          child: Transform.rotate(
            angle: -15 * math.pi / 180,
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${formatDayMinutes(m)}${m >= 1440 ? '⁺¹' : ''}',
                    textAlign: TextAlign.right,
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w600)),
                if (hs > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('👣', style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 3),
                        Text((estimated ? '~' : '') + _fmtStepsShort(hs),
                            style: GoogleFonts.inter(
                                color: _Zal.sage,
                                fontSize: 12,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ));
      }

      if (showNow) {
        final ny = y(nowMin);
        final river = riverAt(ny);
        final rw = river != null
            ? profiles[river]!.rightAt(ny - river.vTop)
            : _riverBaseW;
        final cx = _trackX + rw / 2;
        fixed.add(Positioned(
          left: cx - 5,
          right: 0,
          top: ny - 8,
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                    color: _Zal.paper,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Zal.ink, width: 2)),
              ),
              Expanded(
                  child:
                  Container(height: 1, color: _Zal.ink.withOpacity(.45))),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                    color: _Zal.ink,
                    borderRadius: BorderRadius.circular(10)),
                child: Text(formatDayMinutes(nowMin),
                    style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: _Zal.canvas)),
              ),
            ],
          ),
        ));
      }

      final height = math.max(span * _scale, maxBottom) + 40;
      return SizedBox(
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: RawScrollbar(
                controller: _hScroll,
                thumbVisibility: maxCols > 1,
                thickness: 5,
                radius: const Radius.circular(8),
                thumbColor: _Zal.sage.withOpacity(.55),
                child: SingleChildScrollView(
                  controller: _hScroll,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: totalW,
                    height: height,
                    child: Stack(clipBehavior: Clip.none, children: scroll),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: _trackX,
              child: ColoredBox(color: _Zal.canvas),
            ),
            ...fixed,
            ...axis,
            if (maxCols > 1) ...[
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 26,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        _Zal.canvas.withOpacity(0),
                        _Zal.canvas,
                      ]),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 6,
                top: 2,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: _Zal.forest,
                        borderRadius: BorderRadius.circular(9)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.swipe_left_rounded,
                            size: 11, color: _Zal.lime),
                        const SizedBox(width: 4),
                        Text(
                            '$maxCols ${_plural(maxCols, 'ряд', 'ряда', 'рядов')}',
                            style: GoogleFonts.inter(
                                color: _Zal.lime,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  // ============================================================
  // НЕДЕЛЯ
  // ============================================================
  Widget _weekSelector(DayFeedProvider feed, DateTime monday, String todayKey) {
    return _pad(Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final date = monday.add(Duration(days: i));
        final key = dayKeyOf(date);
        final selected = key == feed.selectedDayKey;
        final isToday = key == todayKey;
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            feed.selectDate(date);
          },
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_weekLabels[i],
                  style: GoogleFonts.inter(
                      color: selected ? _Zal.ink : _Zal.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .5)),
              const SizedBox(height: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? _Zal.lime : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: isToday && !selected
                          ? _Zal.sage.withOpacity(0.35)
                          : Colors.transparent),
                  boxShadow: selected
                      ? [
                    BoxShadow(
                        color: _Zal.lime.withOpacity(.45),
                        blurRadius: 12,
                        offset: const Offset(0, 3)),
                  ]
                      : null,
                ),
                child: Text('${date.day}',
                    style: GoogleFonts.manrope(
                        color: selected ? _Zal.forest : _Zal.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 4,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: (_weekDots[key] ?? []).take(3).map((c) {
                    return Container(
                      width: 3,
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration:
                      BoxDecoration(color: c, shape: BoxShape.circle),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      }),
    ));
  }

  Widget _zoomBtn(IconData icon, String hint, VoidCallback onTap) {
    return Tooltip(
      message: hint,
      child: Material(
        color: _Zal.paper,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, size: 14, color: _Zal.muted),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // СБОРКА ЭКРАНА
  // ============================================================
  @override
  Widget build(BuildContext context) {
    // Подписка на глобальную тему — весь экран пересобирается.
    context.watch<ZalThemeProvider>();
    final feed = context.watch<DayFeedProvider>();
    PedometerProvider? pedo;
    try {
      pedo = context.watch<PedometerProvider>();
    } catch (_) {
      pedo = null;
    }

    final topInset = MediaQuery.paddingOf(context).top;
    final monday =
    feed.selectedDate.subtract(Duration(days: feed.selectedDate.weekday - 1));
    final mondayKey = dayKeyOf(monday);
    if (_dotsMondayKey != mondayKey || _dotsRevision != feed.dataRevision) {
      _dotsMondayKey = mondayKey;
      _dotsRevision = feed.dataRevision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadWeekDots(feed, monday);
      });
    }
    final todayKey = dayKeyOf(DateTime.now());
    final untimed =
    feed.segments.where((s) => s.effectiveStartMin == null).toList();

    var pendingSources = false;
    try {
      final n = context.read<NutritionProvider>();
      pendingSources = n
          .getMealsForDay(feed.selectedDate)
          .any((m) => (m.templateId ?? '').isNotEmpty);
    } catch (_) {}
    try {
      final f = context.read<FitnessProvider>();
      if (f.getLogsForDate(feed.selectedDate).isNotEmpty) pendingSources = true;
    } catch (_) {}

    final hasTimed = feed.segments.any((s) => s.effectiveStartMin != null) ||
        feed.notes.isNotEmpty ||
        pendingSources;
    final hasContent = feed.segments.isNotEmpty ||
        feed.plan != null ||
        feed.notes.isNotEmpty ||
        pendingSources;

    final lightIcons = _lightStatusIcons;
    _cachedLightIcons = lightIcons;

    final overlay = (lightIcons
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness:
      lightIcons ? Brightness.light : Brightness.dark,
      statusBarBrightness: lightIcons ? Brightness.dark : Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarDividerColor: Colors.transparent,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        backgroundColor: _Zal.canvas,
        extendBodyBehindAppBar: true,
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 96),
          child: FloatingActionButton(
            onPressed: () => showSegmentSheet(context, feed),
            backgroundColor: _Zal.forest,
            foregroundColor: _Zal.lime,
            elevation: 3,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
            child: const Icon(Icons.add_rounded, size: 27),
          ),
        ),
        body: Stack(
          children: [
            SafeArea(
              top: false,
              bottom: false,
              child: ListView(
                controller: _scroll,
                physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 132),
                children: [
                  _topZone(
                    feed: feed,
                    topInset: topInset,
                    monday: monday,
                    todayKey: todayKey,
                  ),
                  const SizedBox(height: 14),
                  if (hasContent) _TimeAnalyticsCard(feed: feed),
                  if (hasContent) const SizedBox(height: 20),
                  if (hasContent) _pad(_HeroCards(feed: feed)),
                  if (hasContent) const SizedBox(height: 20),
                  if (feed.workProfile == null)
                    _pad(Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Material(
                        color: _Zal.sageSoft,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => showWorkProfileSheet(context, feed),
                          child: Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: _Zal.sage.withOpacity(.2))),
                            child: Row(
                              children: [
                                Icon(Icons.work_outline_rounded,
                                    color: _Zal.sage, size: 19),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                      'Настрой профиль работы — '
                                          'энергия дня будет считаться точнее',
                                      style: GoogleFonts.inter(
                                          color: _Zal.ink,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          height: 1.35)),
                                ),
                                Icon(Icons.chevron_right_rounded,
                                    color: _Zal.sage, size: 18),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )),
                  _pad(Row(
                    children: [
                      Text('Timeline',
                          style: GoogleFonts.manrope(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _Zal.ink)),
                      const SizedBox(width: 10),
                      Expanded(child: Container(height: 1, color: _Zal.line)),
                      if (feed.segments.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                              color: _Zal.sageSoft,
                              borderRadius: BorderRadius.circular(8)),
                          child: Text(
                              'по плану ${(feed.adherence * 100).round()}%',
                              style: GoogleFonts.inter(
                                  color: _Zal.sage,
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ],
                      const SizedBox(width: 8),
                      _zoomBtn(Icons.remove_rounded, 'Мельче',
                              () => _setScale(_scale - .25)),
                      const SizedBox(width: 6),
                      _zoomBtn(Icons.add_rounded, 'Крупнее',
                              () => _setScale(_scale + .25)),
                    ],
                  )),
                  const SizedBox(height: 12),
                  _pad(_anchorRow(feed, isWake: true)),
                  const SizedBox(height: 7),
                  if (!hasTimed)
                    _pad(Padding(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      child: Material(
                        color: _Zal.paper,
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => showSegmentSheet(context, feed),
                          child: CustomPaint(
                            painter: _DashedBorderPainter(
                                color: _Zal.sage.withOpacity(.55), radius: 18),
                            child: Padding(
                              padding: const EdgeInsets.all(17),
                              child: Row(
                                children: [
                                  Icon(Icons.add_circle_outline_rounded,
                                      color: _Zal.sage, size: 19),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text('День ещё не написан',
                                            style: GoogleFonts.inter(
                                                color: _Zal.ink,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800)),
                                        const SizedBox(height: 3),
                                        Text(
                                            'Еда и тренировки подтянутся сами. '
                                                'Добавь работу и дорогу.',
                                            style: GoogleFonts.inter(
                                                color: _Zal.muted,
                                                fontSize: 10,
                                                height: 1.4)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ))
                  else
                    Padding(
                      padding: const EdgeInsets.only(left: 4, right: 16),
                      child: _timelineCanvas(feed, pedo),
                    ),
                  if (hasTimed) ...[
                    const SizedBox(height: 12),
                    _dayCloseBand(feed, pedo),
                  ],
                  if (!hasTimed) _pad(_anchorRow(feed, isWake: false)),
                  if (untimed.isNotEmpty) ...[
                    const SizedBox(height: 17),
                    _pad(Text('БЕЗ ВРЕМЕНИ · ${untimed.length}',
                        style: _labelStyle(
                            color: _Zal.muted, size: 9, spacing: 1.4))),
                    const SizedBox(height: 10),
                    _pad(Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: untimed.map((s) {
                        return GestureDetector(
                          onTap: () => _openSegmentChooser(feed, s),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: _Zal.line)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(s.type.emoji,
                                    style: const TextStyle(fontSize: 14)),
                                const SizedBox(width: 8),
                                Text(s.title ?? s.type.displayName,
                                    style: GoogleFonts.inter(
                                        color: _Zal.ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    )),
                  ],
                ],
              ),
            ),
            Positioned(top: 0, left: 0, right: 0, child: _stickyBar(feed)),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ШТОРКА НАСТРОЕК
// ============================================================
class _SettingsSheet extends StatelessWidget {
  final String profileName;
  final String backgroundName;
  final bool hasBackground;

  const _SettingsSheet({
    required this.profileName,
    required this.backgroundName,
    required this.hasBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _Zal.canvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 10, 19, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: _SheetHandle()),
              const SizedBox(height: 18),
              Text('Меню',
                  style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 21,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Тема, профиль, фон шапки и онбординг',
                  style:
                  GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
              const SizedBox(height: 20),
              // 🆕 Пункт глобальной темы — влияет на всё приложение.
              const ZalThemeSheetTile(),
              const SizedBox(height: 9),
              _action(
                Icons.person_rounded,
                'Профиль',
                profileName,
                    () => Navigator.pop(context, 'profile'),
              ),
              const SizedBox(height: 9),
              _action(
                Icons.landscape_rounded,
                'Фон шапки',
                backgroundName,
                    () => Navigator.pop(context, 'background'),
              ),
              if (hasBackground) ...[
                const SizedBox(height: 9),
                _action(
                  Icons.hide_image_rounded,
                  'Убрать фон',
                  'Оставить канву без картинки',
                      () => Navigator.pop(context, 'clear_background'),
                  destructive: true,
                ),
              ],
              const SizedBox(height: 9),
              _action(
                Icons.replay_rounded,
                'Пройти настройку заново',
                'Изменить профиль, ритм и график',
                    () => Navigator.pop(context, 'redo_onboarding'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(
      IconData icon,
      String title,
      String subtitle,
      VoidCallback onTap, {
        bool destructive = false,
      }) {
    final accent = destructive ? _Zal.rose : _Zal.sage;
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                    color: accent.withOpacity(.12),
                    borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: accent, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: _Zal.muted, fontSize: 10)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 4,
    decoration: BoxDecoration(
        color: _Zal.line, borderRadius: BorderRadius.circular(5)),
  );
}

// ============================================================
// ПИКЕР ФОНА
// ============================================================
class _BackgroundPickerSheet extends StatelessWidget {
  final String? selected;
  final List<String> backgrounds;
  final List<String> labels;

  const _BackgroundPickerSheet({
    required this.selected,
    required this.backgrounds,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.84,
      decoration: BoxDecoration(
        color: _Zal.canvas,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 10, 19, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: _SheetHandle()),
              const SizedBox(height: 16),
              Text('Фон шапки',
                  style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 21,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('${backgrounds.length} сюжетов · растворение к канве',
                  style:
                  GoogleFonts.inter(color: _Zal.muted, fontSize: 10.5)),
              const SizedBox(height: 15),
              Expanded(
                child: GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 18),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 9,
                    crossAxisSpacing: 9,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: backgrounds.length,
                  itemBuilder: (context, index) {
                    final path = backgrounds[index];
                    final isSelected = path == selected;
                    return InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(context, path);
                      },
                      borderRadius: BorderRadius.circular(15),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              path,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  ColoredBox(color: _Zal.forest),
                            ),
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Color(0xB9000000),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 8,
                              right: 6,
                              bottom: 8,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(labels[index],
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                  if (isSelected)
                                    Icon(Icons.check_circle_rounded,
                                        color: _Zal.lime, size: 15),
                                ],
                              ),
                            ),
                            if (isSelected)
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                        color: _Zal.lime, width: 3),
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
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
// ПОНЧИК + ВЫНОСКИ
// ============================================================
class _DonutPainter extends CustomPainter {
  final List<_DonutArc> arcs;
  final double progress;
  final double ringW;
  final _TimeCat? selected;
  final bool overlap;
  final Color trackSnapshot = Zal.track;

  _DonutPainter({
    required this.arcs,
    required this.progress,
    required this.ringW,
    required this.selected,
    this.overlap = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outerR = size.width / 2 - 2;
    final midR = outerR - ringW / 2;
    if (midR <= 0) return;
    final rect = Rect.fromCircle(center: c, radius: midR);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = _Zal.track
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringW,
    );
    if (arcs.isEmpty || progress <= 0) return;
    final capDeg = (ringW / 2) / midR * 180 / math.pi;
    final gap = arcs.length > 1 ? (overlap ? -4.0 : capDeg * 2 + 2.0) : 0.0;
    final limit = 360 * progress;
    for (final a in arcs) {
      var a0 = a.f0 * 360;
      var a1 = a.f1 * 360;
      if (a0 >= limit) continue;
      a1 = math.min(a1, limit);
      var sweep = a1 - a0;
      var start = a0;
      if (sweep > gap + 0.4) {
        start += gap / 2;
        sweep -= gap;
      }
      if (sweep <= 0) continue;
      final isSel = selected == a.cat;
      final w = isSel ? ringW + 6 : ringW;
      final alpha = (selected != null && !isSel) ? .34 : 1.0;
      canvas.drawArc(
        rect,
        (start - 90) * math.pi / 180,
        sweep * math.pi / 180,
        false,
        Paint()
          ..color = a.cat.color.withOpacity(alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress ||
          old.ringW != ringW ||
          old.selected != selected ||
          old.overlap != overlap ||
          old.trackSnapshot != Zal.track ||
          !identical(old.arcs, arcs);
}

class _DonutLeadersPainter extends CustomPainter {
  final List<_DonutLabel> labels;
  final double cx;
  final double cy;
  final double edgeR;
  final double edgeL;
  final _TimeCat? selected;

  _DonutLeadersPainter({
    required this.labels,
    required this.cx,
    required this.cy,
    required this.edgeR,
    required this.edgeL,
    required this.selected,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final l in labels) {
      final dim = selected != null && selected != l.cat;
      final col = l.cat.color.withOpacity(dim ? .18 : .60);
      final p1 = Offset(
        cx + math.cos(l.angle) * (l.anchorR - 3),
        cy + math.sin(l.angle) * (l.anchorR - 3),
      );
      final p2 = Offset(
        cx + math.cos(l.angle) * (l.anchorR + 7),
        cy + math.sin(l.angle) * (l.anchorR + 7),
      );
      final p3 = Offset(l.right ? edgeR - 5 : edgeL + 5, l.y);
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..lineTo(p3.dx, p3.dy);
      canvas.drawPath(
        path,
        Paint()
          ..color = col
          ..strokeWidth = 1.1
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawCircle(
          p1, 2.3, Paint()..color = l.cat.color.withOpacity(dim ? .30 : 1));
    }
  }

  @override
  bool shouldRepaint(_DonutLeadersPainter old) =>
      old.labels != labels ||
          old.cx != cx ||
          old.cy != cy ||
          old.edgeR != edgeR ||
          old.edgeL != edgeL ||
          old.selected != selected;
}

// ============================================================
// ПУНКТИРЫ
// ============================================================
class _VerticalDashedPainter extends CustomPainter {
  final Color color;
  _VerticalDashedPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const dashH = 4.0;
    const gapH = 4.0;
    double y = 0;
    while (y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(0, y + dashH), paint);
      y += dashH + gapH;
    }
  }

  @override
  bool shouldRepaint(_VerticalDashedPainter old) => color != old.color;
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dash;
  final double gap;

  _DashedBorderPainter({
    required this.color,
    required this.radius,
    this.dash = 6,
    this.gap = 4,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          Radius.circular(radius)));
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final length = math.min(dash, metric.length - distance);
        canvas.drawPath(metric.extractPath(distance, distance + length), paint);
        distance += length + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}

// ============================================================
// ПРОФИЛЬ РЕКИ
// ============================================================
class _RiverProfile {
  final double height;
  final double baseW;
  final double neckW;
  final List<Offset> _scoops;

  _RiverProfile._(this.height, this.baseW, this.neckW, this._scoops);

  factory _RiverProfile.build({
    required double height,
    required List<Offset> scoops,
    double baseW = _riverBaseW,
    double neckW = _riverNarrowW,
  }) {
    final adj = <Offset>[];
    for (final s in scoops) {
      final ct = math.max(0.0, s.dx + _cardInset);
      final cb = math.min(height, s.dy - _cardInset);
      if (cb - ct < 8) continue;
      adj.add(Offset(ct, cb));
    }
    return _RiverProfile._(height, baseW, neckW, adj);
  }

  double rightAt(double y) {
    var w = baseW;
    for (final s in _scoops) {
      final ct = s.dx;
      final cb = s.dy;
      if (y < ct || y > cb) continue;
      final ry = (cb - ct) / 2;
      final mid = (ct + cb) / 2;
      final t = ((y - mid) / ry).clamp(-1.0, 1.0);
      final arc = math.sqrt(math.max(0.0, 1 - t * t));
      w = math.min(w, baseW - _scoopDepth * arc);
    }
    return w;
  }

  Path buildPath() {
    final w0 = rightAt(0.01);
    final w1 = rightAt(height - 0.01);
    final ry0 = math.min(w0 / 2, 14.0);
    final ry1 = math.min(w1 / 2, 14.0);
    final p = Path()..moveTo(0, ry0);
    p.arcTo(Rect.fromLTWH(0, 0, w0, ry0 * 2), math.pi, math.pi, false);
    for (double yy = ry0; yy < height - ry1; yy += 1.5) {
      p.lineTo(rightAt(yy), yy);
    }
    p.lineTo(w1, height - ry1);
    p.arcTo(Rect.fromLTWH(0, height - ry1 * 2, w1, ry1 * 2), 0, math.pi, false);
    p.close();
    return p;
  }
}

class _RiverPainter extends CustomPainter {
  final _RiverProfile profile;
  final Color color;
  _RiverPainter(this.profile, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = profile.buildPath();
    canvas.drawShadow(
        path,
        Zal.isDark ? const Color(0xFF000000) : const Color(0xFF344333),
        1.2,
        false);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RiverPainter old) =>
      old.color != color || old.profile != profile;
}

Path _scoopPath(Size size, _RiverProfile profile, double top) {
  double left(double y) =>
      math.max(0.0, profile.rightAt(top + y) - _riverNarrowW);
  final w = size.width;
  final h = size.height;
  final r = math.min(_cardR, h / 2);
  final p = Path()..moveTo(left(0), 0);
  p.lineTo(w - r, 0);
  p.arcTo(Rect.fromLTWH(w - 2 * r, 0, 2 * r, 2 * r), -math.pi / 2, math.pi / 2,
      false);
  p.lineTo(w, h - r);
  p.arcTo(
      Rect.fromLTWH(w - 2 * r, h - 2 * r, 2 * r, 2 * r), 0, math.pi / 2, false);
  p.lineTo(left(h), h);
  for (double yy = h; yy > 0; yy -= 1.5) {
    p.lineTo(left(yy), yy);
  }
  p.close();
  return p;
}

class _ScoopClipper extends CustomClipper<Path> {
  final _RiverProfile profile;
  final double top;
  _ScoopClipper({required this.profile, required this.top});

  @override
  Path getClip(Size size) => _scoopPath(size, profile, top);

  @override
  bool shouldReclip(_ScoopClipper old) =>
      old.profile != profile || old.top != top;
}

class _ScoopBorderPainter extends CustomPainter {
  final _RiverProfile profile;
  final double top;
  final Color color;
  final double width;

  _ScoopBorderPainter({
    required this.profile,
    required this.top,
    required this.color,
    required this.width,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _scoopPath(size, profile, top),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ScoopBorderPainter old) =>
      old.profile != profile ||
          old.top != top ||
          old.color != color ||
          old.width != width;
}

// ============================================================
// КАРТОЧКА ПРИЁМА ПИЩИ
// ============================================================
class _MealCardCarousel extends StatefulWidget {
  final MealMeta meal;
  final double height;
  final double width;
  final double leftPad;
  final Color color;
  final bool faded;
  final String timeLabel;
  final Widget check;

  const _MealCardCarousel({
    required this.meal,
    required this.height,
    required this.width,
    required this.leftPad,
    required this.color,
    required this.faded,
    required this.timeLabel,
    required this.check,
  });

  @override
  State<_MealCardCarousel> createState() => _MealCardCarouselState();
}

class _MealCardCarouselState extends State<_MealCardCarousel> {
  final PageController _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  double get _avatarSize {
    final byHeight = math.max(26.0, widget.height - 10);
    final byWidth = widget.width * 0.42;
    return math.min(math.min(byHeight, 124.0), byWidth);
  }

  Widget _circle(String? path, String emoji, double size,
      {double opacity = 1}) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: _Zal.paper,
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.color.withOpacity(widget.faded ? .22 : .52),
            width: 1.2,
          ),
        ),
        child: ClipOval(
          child: DayMetaImage(
            path: path,
            width: size,
            height: size,
            memCacheWidth: (size * 3).round().clamp(48, 420),
            fallback: Center(
              child: Text(emoji,
                  style: TextStyle(fontSize: (size * .42).clamp(11.0, 40.0))),
            ),
          ),
        ),
      ),
    );
  }

  Widget _avatar(MealDishMeta dish, MealDishMeta? next, double d) {
    final path = dish.imageUrl ?? widget.meal.coverPath;
    if (next == null) return _circle(path, dish.emoji, d);
    final nextPath = next.imageUrl ?? widget.meal.coverPath;
    return SizedBox(
      width: d + 10,
      height: d,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 10,
            top: d * .09,
            child: _circle(nextPath, next.emoji, d * .82, opacity: .42),
          ),
          Positioned(left: 0, top: 0, child: _circle(path, dish.emoji, d)),
          Positioned(
            left: d - 14,
            top: -3,
            child: Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: _Zal.forest,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: _Zal.canvas, width: 1.3),
              ),
              child: Text(
                '${_index + 1}/${widget.meal.dishes.length}',
                style: GoogleFonts.inter(
                  color: _Zal.lime,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dots(int n) {
    final count = n > 6 ? 6 : n;
    final active = _index >= count ? count - 1 : _index;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (i) {
        final on = i == active;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(right: 3),
          width: on ? 12 : 4,
          height: 4,
          decoration: BoxDecoration(
            color: on
                ? widget.color
                : widget.color.withOpacity(widget.faded ? .18 : .30),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dishes = widget.meal.dishes;
    final multi = dishes.length > 1;
    final d = _avatarSize;
    final compact = widget.height < 62;
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: Row(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: dishes.length,
              physics: multi
                  ? const BouncingScrollPhysics()
                  : const NeverScrollableScrollPhysics(),
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _index = i);
              },
              itemBuilder: (_, i) {
                final dish = dishes[i];
                final next = multi ? dishes[(i + 1) % dishes.length] : null;
                return Padding(
                  padding: EdgeInsets.fromLTRB(widget.leftPad, 4, 2, 4),
                  child: Row(
                    children: [
                      _avatar(dish, next, d),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dish.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                fontSize: compact ? 12.5 : 13.5,
                                height: 1.05,
                                fontWeight: FontWeight.w800,
                                color: widget.faded ? _Zal.muted : _Zal.ink,
                                decoration: widget.faded
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${widget.timeLabel} · ${dish.kcal.round()} ккал',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: compact ? 9 : 9.5,
                                height: 1.0,
                                color: _Zal.muted,
                              ),
                            ),
                            if (multi && !compact) ...[
                              const SizedBox(height: 5),
                              _dots(dishes.length),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 5),
            child: widget.check,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ТРЕНИРОВКА В ЛЕНТЕ
// ============================================================
class _WorkoutCardFace extends StatelessWidget {
  final WorkoutMeta meta;
  final double height;
  final double leftPad;
  final bool faded;
  final String timeLabel;
  final VoidCallback onOpenProgram;
  final Widget check;

  const _WorkoutCardFace({
    required this.meta,
    required this.height,
    required this.leftPad,
    required this.faded,
    required this.timeLabel,
    required this.onOpenProgram,
    required this.check,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = math.min(56.0, math.max(30.0, height - 8));
    final showChips = height >= 76;
    final metric = primaryMetricLabel(meta.metrics);
    return Padding(
      padding: EdgeInsets.fromLTRB(leftPad, 4, 6, 4),
      child: Row(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onOpenProgram,
            child: _ProgramAvatar(
              size: avatar,
              path: meta.coverOrFirstImage,
              emoji: meta.emoji,
              accent: meta.accent,
              faded: faded,
              planned: meta.isPlanned,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  meta.programName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    fontSize: 13.5,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.2,
                    color: faded ? _Zal.muted : _Zal.ink,
                    decoration: faded ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  timeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      fontSize: 9.5, height: 1.0, color: _Zal.muted),
                ),
                if (showChips) ...[
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      if (meta.isPlanned)
                        _chip('ПО ПЛАНУ', _Zal.blue,
                            _Zal.blue.withOpacity(.14))
                      else if (metric != null)
                        _chip(metric, _Zal.forest, _Zal.lime),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          '${meta.exerciseCount} '
                              '${_plural(meta.exerciseCount, 'упражнение', 'упражнения', 'упражнений')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                              fontSize: 9,
                              height: 1.0,
                              color: _Zal.muted,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          check,
        ],
      ),
    );
  }

  Widget _chip(String label, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration:
      BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 8,
          height: 1.1,
          fontWeight: FontWeight.w900,
          letterSpacing: .5,
        ),
      ),
    );
  }
}

class _ProgramAvatar extends StatelessWidget {
  final double size;
  final String? path;
  final String emoji;
  final Color accent;
  final bool faded;
  final bool planned;

  const _ProgramAvatar({
    required this.size,
    required this.path,
    required this.emoji,
    required this.accent,
    required this.faded,
    required this.planned,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = path != null && path!.isNotEmpty;
    final badge = math.max(16.0, size * .34);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: _Zal.paper,
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withOpacity(faded ? .28 : .62),
                width: 1.6,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withOpacity(faded ? .08 : .20),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(
              child: DayMetaImage(
                path: path,
                width: size,
                height: size,
                memCacheWidth: (size * 3).round().clamp(60, 420),
                fallback: Center(
                  child: Text(
                    emoji,
                    style: TextStyle(
                        fontSize: (size * .42).clamp(13.0, 26.0), height: 1),
                  ),
                ),
              ),
            ),
          ),
          if (hasImage)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                width: badge,
                height: badge,
                decoration: BoxDecoration(
                  color: _Zal.paper,
                  shape: BoxShape.circle,
                  border:
                  Border.all(color: accent.withOpacity(.55), width: 1.2),
                ),
                child: Center(
                  child: Text(emoji,
                      style: TextStyle(
                          fontSize: (badge * .58).clamp(8.0, 13.0),
                          height: 1)),
                ),
              ),
            ),
          if (planned)
            Positioned(
              left: -2,
              top: -2,
              child: Container(
                width: badge * .82,
                height: badge * .82,
                decoration: BoxDecoration(
                  color: _Zal.blue,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.canvas, width: 1.4),
                ),
                child: Icon(Icons.schedule_rounded,
                    size: (badge * .48).clamp(7.0, 11.0), color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
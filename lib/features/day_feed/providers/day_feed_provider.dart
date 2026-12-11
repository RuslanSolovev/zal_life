// features/day_feed/providers/day_feed_provider.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:uuid/uuid.dart';

import '../../fitness/models/enums.dart';
import '../../fitness/providers/fitness_provider.dart';
import '../../fitness/providers/pedometer_provider.dart';
import '../../nutrition/models/nutrition_models.dart';
import '../../nutrition/providers/nutrition_provider.dart';
import '../database/day_feed_database.dart';
import '../models/day_feed_models.dart';
import '../models/day_template.dart';
import '../models/work_profile.dart';
import '../services/day_coach.dart';
import '../services/day_energy.dart';
import '../services/day_settings.dart';

class DayFeedProvider extends ChangeNotifier with WidgetsBindingObserver {
  final DayFeedDatabase _db = DayFeedDatabase();
  final Uuid _uuid = const Uuid();

  DateTime _selectedDate = _dateOnly(DateTime.now());
  DayPlan? _plan;
  List<DaySegment> _segments = [];
  List<DayNote> _notes = [];
  WorkProfile? _workProfile;
  List<DayTemplate> _templates = [];
  Map<int, int> _hourly = {};

  PedometerProvider? _pedometer;
  NutritionProvider? _nutrition;
  FitnessProvider? _fitness;

  DayBattery _battery = DayBattery.empty;
  List<DayInsight> _insights = const [];
  double _adherence = 0;
  double _kcalEaten = 0;
  double _kcalGoal = 2000;
  double _waterMl = 0;
  double _waterGoal = 2000;
  int _steps = 0;
  int _stepGoal = 10000;
  double _weight = 72;

  DateTime? _lastArchive;
  DateTime? _lastDerivedNotify;
  String _lastSeenTodayKey = '';
  bool _initialized = false;
  bool _sourcesAttached = false;
  bool _syncing = false;
  Timer? _syncDebounce;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime get selectedDate => _selectedDate;
  String get selectedDayKey => dayKeyOf(_selectedDate);
  bool get isTodaySelected => selectedDayKey == dayKeyOf(DateTime.now());
  DayPlan? get plan => _plan;
  List<DaySegment> get segments => List.unmodifiable(_segments);
  List<DayNote> get notes => List.unmodifiable(_notes);
  WorkProfile? get workProfile => _workProfile;
  List<DayTemplate> get templates => List.unmodifiable(_templates);
  int get nowMinutes => minutesOfDay(DateTime.now());

  DayBattery get battery => _battery;
  List<DayInsight> get insights => _insights;
  double get adherence => _adherence;
  double get kcalEaten => _kcalEaten;
  double get kcalGoal => _kcalGoal;
  double get waterMl => _waterMl;
  double get waterGoal => _waterGoal;
  int get steps => _steps;
  int get stepGoal => _stepGoal;
  double get weightKg => _weight;

  double? get dayProgress {
    if (_segments.isEmpty) return null;
    return _segments.where((s) => s.isDone).length / _segments.length;
  }

  DaySegment? get currentSegment {
    if (!isTodaySelected) return null;
    final now = nowMinutes;
    for (final s in _segments) {
      if (s.isDone || s.status == SegmentStatus.skipped) continue;
      final st = s.effectiveStartMin;
      final en = s.effectiveEndMin;
      if (st != null && en != null && now >= st && now < en) return s;
    }
    return null;
  }

  DaySegment? get nextSegment {
    if (!isTodaySelected) return null;
    final now = nowMinutes;
    for (final s in _segments) {
      if (s.isDone || s.status == SegmentStatus.skipped) continue;
      final st = s.effectiveStartMin;
      if (st != null && st > now) return s;
    }
    return null;
  }

  int stepsInWindow(int start, int end) {
    if (end <= start || _hourly.isEmpty) return 0;
    var total = 0.0;
    for (var h = start ~/ 60; h <= (end - 1) ~/ 60; h++) {
      final from = h * 60;
      final to = from + 60;
      final overlap = (end < to ? end : to) - (start > from ? start : from);
      if (overlap <= 0) continue;
      total += (_hourly[h] ?? 0) * overlap / 60.0;
    }
    return total.round();
  }

  Future<void> init({PedometerProvider? pedometer}) async {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    _pedometer = pedometer;
    pedometer?.addListener(_onPedometerUpdate);
    _lastSeenTodayKey = dayKeyOf(DateTime.now());
    await DaySettings.instance.load();
    await _loadWorkProfile();
    await _loadTemplates();
    await _loadDay();
    await _archiveSteps(force: true);
    notifyListeners();
  }

  void attachSources({NutritionProvider? nutrition, FitnessProvider? fitness}) {
    if (_sourcesAttached &&
        identical(_nutrition, nutrition) &&
        identical(_fitness, fitness)) {
      return;
    }
    _nutrition?.removeListener(_onSourceUpdate);
    _fitness?.removeListener(_onSourceUpdate);
    _nutrition = nutrition;
    _fitness = fitness;
    nutrition?.addListener(_onSourceUpdate);
    fitness?.addListener(_onSourceUpdate);
    _sourcesAttached = true;
    _recompute();
    notifyListeners();
    _scheduleSync(Duration.zero);
  }

  void _onSourceUpdate() {
    _recompute();
    notifyListeners();
    _scheduleSync(const Duration(milliseconds: 1200));
  }

  void _scheduleSync(Duration delay) {
    _syncDebounce?.cancel();
    if (delay == Duration.zero) {
      _syncAuto();
    } else {
      _syncDebounce = Timer(delay, _syncAuto);
    }
  }

  Future<void> selectDate(DateTime date) async {
    _selectedDate = _dateOnly(date);
    await _loadDay();
    notifyListeners();
    await _syncAuto();
  }

  Future<void> _loadWorkProfile() async {
    final rows = await _db.query('work_profiles', limit: 1);
    _workProfile = rows.isEmpty ? null : WorkProfile.fromMap(rows.first);
  }

  Future<void> saveWorkProfile(WorkProfile profile) async {
    await _db.insert('work_profiles', profile.toMap());
    _workProfile = profile;
    notifyListeners();
  }

  Future<void> _loadTemplates() async {
    final rows = await _db.query('day_templates', orderBy: 'createdAt ASC');
    _templates = rows.map(DayTemplate.fromMap).toList();
  }

  Future<void> addTemplate(DayTemplate template) async {
    await _db.insert('day_templates', template.toMap());
    _templates.add(template);
    notifyListeners();
  }

  Future<void> updateTemplate(DayTemplate template) async {
    await _db.update('day_templates', template.toMap(),
        where: 'id = ?', whereArgs: [template.id]);
    final i = _templates.indexWhere((t) => t.id == template.id);
    if (i != -1) _templates[i] = template;
    notifyListeners();
  }

  Future<void> deleteTemplate(String id) async {
    await _db.delete('day_templates', where: 'id = ?', whereArgs: [id]);
    _templates.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  /// Удаляет плановые сегменты дня (чтобы повторное применение не дублировало).
  Future<void> _clearPlanSegments(String dayKey, bool isCurrent) async {
    final rows = await _db.query('day_segments',
        where: 'dayKey = ? AND source = ?',
        whereArgs: [dayKey, SegmentSource.plan.name]);
    for (final row in rows) {
      await _db.delete('day_segments', where: 'id = ?', whereArgs: [row['id']]);
    }
    if (isCurrent) {
      _segments.removeWhere((s) => s.source == SegmentSource.plan);
    }
  }

  Future<void> applyTemplate(DayTemplate template, DateTime date) async {
    final dayKey = dayKeyOf(date);
    final isCurrent = dayKey == selectedDayKey;

    await _clearPlanSegments(dayKey, isCurrent);
    await _savePlan(DayPlan(
      dayKey: dayKey,
      templateId: template.id,
      wakePlannedMin: template.wakePlannedMin,
      sleepPlannedMin: template.sleepPlannedMin,
      sleepGoalMin: template.sleepGoalMin,
    ));

    for (final seg in template.segments) {
      final newSeg = DaySegment(
        id: _uuid.v4(),
        dayKey: dayKey,
        type: seg.type,
        source: SegmentSource.plan,
        status: SegmentStatus.planned,
        title: seg.title,
        plannedStartMin: seg.plannedStartMin,
        plannedEndMin: seg.plannedEndMin,
        met: seg.met,
        extra: seg.extra,
      );
      await _db.insert('day_segments', newSeg.toMap());
      if (isCurrent) _segments.add(newSeg);
    }

    if (isCurrent) {
      _sortSegments();
      _recompute();
      notifyListeners();
    }
  }

  Future<void> copyFromPreviousDay(DateTime targetDate) async {
    final previous = targetDate.subtract(const Duration(days: 1));
    final prevKey = dayKeyOf(previous);
    final targetKey = dayKeyOf(targetDate);
    final isCurrent = targetKey == selectedDayKey;

    await _clearPlanSegments(targetKey, isCurrent);

    final planRows = await _db.query('day_plans',
        where: 'dayKey = ?', whereArgs: [prevKey], limit: 1);
    if (planRows.isNotEmpty) {
      final prevPlan = DayPlan.fromMap(planRows.first);
      await _savePlan(DayPlan(
        dayKey: targetKey,
        wakePlannedMin: prevPlan.wakePlannedMin,
        sleepPlannedMin: prevPlan.sleepPlannedMin,
        sleepGoalMin: prevPlan.sleepGoalMin,
      ));
    }

    final segRows = await _db.query('day_segments',
        where: 'dayKey = ?', whereArgs: [prevKey]);
    for (final row in segRows) {
      final seg = DaySegment.fromMap(row);
      final newSeg = DaySegment(
        id: _uuid.v4(),
        dayKey: targetKey,
        type: seg.type,
        source: SegmentSource.plan,
        status: SegmentStatus.planned,
        title: seg.title,
        plannedStartMin: seg.plannedStartMin,
        plannedEndMin: seg.plannedEndMin,
        met: seg.met,
        extra: seg.extra,
      );
      await _db.insert('day_segments', newSeg.toMap());
      if (isCurrent) _segments.add(newSeg);
    }

    if (isCurrent) {
      _sortSegments();
      _recompute();
      notifyListeners();
    }
  }

  Future<void> applyWorkSchedule(
      WorkSchedule schedule,
      DayTemplate? workTemplate,
      DayTemplate? weekendTemplate,
      DateTime weekStart,
      ) async {
    for (int i = 0; i < 7; i++) {
      final date = weekStart.add(Duration(days: i));
      final weekday = date.weekday;
      final template = schedule.workdays.contains(weekday)
          ? workTemplate
          : weekendTemplate;
      if (template != null) {
        await applyTemplate(template, date);
      }
    }
    notifyListeners();
  }

  Future<void> _loadDay() async {
    final key = selectedDayKey;
    final planRows =
    await _db.query('day_plans', where: 'dayKey = ?', whereArgs: [key], limit: 1);
    _plan = planRows.isEmpty ? null : DayPlan.fromMap(planRows.first);

    final segRows =
    await _db.query('day_segments', where: 'dayKey = ?', whereArgs: [key]);
    _segments = segRows.map(DaySegment.fromMap).toList();
    _sortSegments();

    final noteRows = await _db.query('day_notes',
        where: 'dayKey = ?', whereArgs: [key], orderBy: 'timeMin ASC');
    _notes = noteRows.map(DayNote.fromMap).toList();

    if (isTodaySelected && _pedometer != null) {
      _hourly = Map<int, int>.from(_pedometer!.hourlySteps);
    } else {
      final rows = await _db.query('day_steps_hourly',
          where: 'dayKey = ?', whereArgs: [key]);
      _hourly = {
        for (final r in rows)
          (r['hour'] as num).toInt(): (r['steps'] as num?)?.toInt() ?? 0
      };
    }
    _recompute();
  }

  void _sortSegments() {
    _segments.sort((a, b) {
      final av = a.effectiveStartMin ?? 99999;
      final bv = b.effectiveStartMin ?? 99999;
      final c = av.compareTo(bv);
      return c != 0 ? c : a.orderIndex.compareTo(b.orderIndex);
    });
  }

  void _recompute() {
    final nutrition = _nutrition;
    final fitness = _fitness;
    final pedometer = _pedometer;

    _weight = DayEnergy.resolveWeight(
      nutritionWeight: nutrition?.userProfile?.weight,
      fitnessWeight: fitness?.profile?.currentWeight,
      pedometerWeight: pedometer?.weightKg,
    );

    if (nutrition != null) {
      _kcalEaten = nutrition.getSummaryForDate(_selectedDate).calories;
      final goals = nutrition.getGoalsForDate(_selectedDate);
      _kcalGoal = goals.calories;
      _waterMl = nutrition.getWaterForDate(_selectedDate).toDouble();
      _waterGoal = goals.waterMl.toDouble();
    } else {
      _kcalEaten = 0;
      _waterMl = 0;
    }

    if (isTodaySelected) {
      _steps = pedometer?.steps ?? _hourly.values.fold(0, (a, b) => a + b);
    } else {
      _steps = _hourly.values.fold(0, (a, b) => a + b);
    }
    _stepGoal = pedometer?.goal ?? 10000;

    final upto = isTodaySelected ? nowMinutes : 1800;
    _battery = DayEnergy.compute(
      segments: _segments,
      plan: _plan,
      weightKg: _weight,
      uptoMinutes: upto,
      kcalEaten: _kcalEaten,
      stepsIn: stepsInWindow,
    );

    var onTime = 0, withPlan = 0, done = 0;
    for (final s in _segments) {
      if (s.isDone) done++;
      final p = s.plannedStartMin;
      if (p == null) continue;
      withPlan++;
      final a = s.actualStartMin;
      if (s.isDone && a != null && (a - p).abs() <= 15) onTime++;
    }
    _adherence = withPlan > 0
        ? onTime / withPlan
        : (_segments.isEmpty ? 0 : done / _segments.length);

    _insights = DayCoach.evaluate(DayCoachContext(
      nowMinutes: nowMinutes,
      isToday: isTodaySelected,
      segments: _segments,
      plan: _plan,
      battery: _battery.level,
      waterMl: _waterMl,
      waterGoal: _waterGoal,
      kcalEaten: _kcalEaten,
      steps: _steps,
      stepGoal: _stepGoal,
      adherence: _adherence,
      doneCount: done,
    ));
  }

  // Якоря приёмов теперь настраиваемые (DaySettings).
  int _mealAnchor(MealType m) => DaySettings.instance.anchorFor(m);

  /// Переставляет плановые времена авто-приёмов под новые якоря.
  Future<void> applyMealAnchors() async {
    var changed = false;
    final autos = _segments
        .where((s) =>
    s.source == SegmentSource.auto && s.link == SegmentLink.mealEntry)
        .toList();
    for (final s in autos) {
      final meal = MealType.values.firstWhere(
            (m) => m.name == s.linkId,
        orElse: () => MealType.other,
      );
      final anchor = DaySettings.instance.anchorFor(meal);
      if (s.plannedStartMin == anchor) continue;
      final dur = (s.plannedStartMin != null && s.plannedEndMin != null)
          ? s.plannedEndMin! - s.plannedStartMin!
          : ((meal == MealType.snack1 || meal == MealType.snack2) ? 15 : 30);
      final updated = s.copyWith(
        plannedStartMin: anchor,
        plannedEndMin: anchor + dur,
      );
      await _db.update('day_segments', updated.toMap(),
          where: 'id = ?', whereArgs: [s.id]);
      final i = _segments.indexWhere((x) => x.id == s.id);
      if (i != -1) _segments[i] = updated;
      changed = true;
    }
    if (changed) {
      _sortSegments();
      _recompute();
      notifyListeners();
    }
  }

  Future<void> _syncAuto() async {
    if (_syncing) return;
    final nutrition = _nutrition;
    final fitness = _fitness;
    if (nutrition == null && fitness == null) return;
    _syncing = true;
    final key = selectedDayKey;

    try {
      final desired = <DaySegment>[];

      if (nutrition != null) {
        final entries = nutrition.getEntriesForDate(_selectedDate);
        final grouped = <MealType, List<FoodDiaryEntry>>{};
        for (final e in entries) {
          grouped.putIfAbsent(e.mealType, () => []).add(e);
        }
        for (final entry in grouped.entries) {
          final meal = entry.key;
          final items = entry.value;
          final times = items
              .map((e) => DateTime.tryParse(e.time ?? ''))
              .whereType<DateTime>()
              .map(minutesOfDay)
              .toList();
          final start = times.isEmpty
              ? _mealAnchor(meal)
              : times.reduce((a, b) => a < b ? a : b);
          final dur = (meal == MealType.snack1 || meal == MealType.snack2) ? 15 : 30;
          final kcal = items.fold<double>(0, (s, e) => s + e.calories);
          final tpl = items.first.templateName;
          final title = (tpl != null && tpl.trim().isNotEmpty && items.length <= 3)
              ? tpl
              : meal.displayName;
          desired.add(DaySegment(
            id: _uuid.v4(),
            dayKey: key,
            type: SegmentType.meal,
            source: SegmentSource.auto,
            status: SegmentStatus.done,
            title: title,
            plannedStartMin: _mealAnchor(meal),
            plannedEndMin: _mealAnchor(meal) + dur,
            actualStartMin: start,
            actualEndMin: start + dur,
            link: SegmentLink.mealEntry,
            linkId: meal.name,
            extra: {'kcal': kcal.round(), 'items': items.length},
          ));
        }
      }

      var logsCount = 0;
      if (fitness != null) {
        final logs = fitness.getLogsForDate(_selectedDate);
        logsCount = logs.length;
        for (final log in logs) {
          if (log.status == WorkoutDayStatus.pending) continue;
          final start = minutesOfDay(log.startTime ?? log.date);
          var end = log.endTime != null ? minutesOfDay(log.endTime!) : start + 60;
          if (end <= start) end = start + 45;
          String title = 'Тренировка';
          final pid = log.programId;
          if (pid != null) {
            for (final p in fitness.programs) {
              if (p.id == pid) {
                title = p.name;
                break;
              }
            }
          }
          desired.add(DaySegment(
            id: _uuid.v4(),
            dayKey: key,
            type: SegmentType.workout,
            source: SegmentSource.auto,
            status: log.status == WorkoutDayStatus.skipped
                ? SegmentStatus.skipped
                : SegmentStatus.done,
            title: title,
            plannedStartMin: start,
            plannedEndMin: end,
            actualStartMin: start,
            actualEndMin: end,
            met: 3.5 + (log.avgRpe ?? 5) * 0.4,
            link: SegmentLink.workoutLog,
            linkId: log.id,
            comment: log.comment,
            extra: {
              'volume': (log.totalVolume ?? 0).round(),
              'rpe': log.avgRpe ?? 0,
            },
          ));
        }

        final session = fitness.activeSession;
        if (session != null && logsCount == 0 && !isPastSelected) {
          WorkoutProgramRef? ref;
          for (final p in fitness.programs) {
            if (p.id == session.programId) {
              ref = WorkoutProgramRef(p.name, p.days, p.sessionDurationMinutes);
              break;
            }
          }
          if (ref != null &&
              session.currentDayIndex >= 0 &&
              session.currentDayIndex < ref.days.length) {
            final day = ref.days[session.currentDayIndex];
            if (!day.isRestDay) {
              final start = DaySettings.instance.workoutAnchor;
              final end = start + ref.duration;
              desired.add(DaySegment(
                id: _uuid.v4(),
                dayKey: key,
                type: SegmentType.workout,
                source: SegmentSource.auto,
                status: SegmentStatus.planned,
                title: ref.name,
                plannedStartMin: start,
                plannedEndMin: end,
                met: 5.0,
                link: SegmentLink.programDay,
                linkId: day.id,
                extra: {'planned': true, 'exercises': day.exercises.length},
              ));
            }
          }
        }
      }

      if (key != selectedDayKey) {
        _syncing = false;
        return;
      }

      var changed = false;
      final desiredKeys =
      desired.map((d) => '${d.link?.name}:${d.linkId}').toSet();

      for (final old
      in _segments.where((s) => s.source == SegmentSource.auto).toList()) {
        final k = '${old.link?.name}:${old.linkId}';
        if (!desiredKeys.contains(k)) {
          await _db.delete('day_segments', where: 'id = ?', whereArgs: [old.id]);
          changed = true;
        }
      }

      for (final d in desired) {
        final i = _segments.indexWhere((s) =>
        s.source == SegmentSource.auto &&
            s.link == d.link &&
            s.linkId == d.linkId);
        if (i == -1) {
          await _db.insert('day_segments', d.toMap());
          changed = true;
          continue;
        }
        final old = _segments[i];
        final merged = old.copyWith(
          type: d.type,
          source: d.source,
          status: d.status,
          title: d.title,
          plannedStartMin: old.plannedStartMin ?? d.plannedStartMin,
          plannedEndMin: old.plannedEndMin ?? d.plannedEndMin,
          actualStartMin: d.actualStartMin,
          actualEndMin: d.actualEndMin,
          met: d.met,
          link: d.link,
          linkId: d.linkId,
          rating: old.rating,
          comment: old.comment ?? d.comment,
          photos: old.photos,
          extra: d.extra,
        );
        if (!_sameAuto(old, merged)) {
          await _db.update('day_segments', merged.toMap(),
              where: 'id = ?', whereArgs: [old.id]);
          changed = true;
        }
      }

      if (changed) {
        await _loadDay();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('⚠️ day_feed auto-sync: $e');
    } finally {
      _syncing = false;
    }
  }

  bool get isPastSelected => _selectedDate.isBefore(_dateOnly(DateTime.now()));

  bool _sameAuto(DaySegment a, DaySegment b) =>
      a.actualStartMin == b.actualStartMin &&
          a.actualEndMin == b.actualEndMin &&
          a.plannedStartMin == b.plannedStartMin &&
          a.plannedEndMin == b.plannedEndMin &&
          a.title == b.title &&
          a.status == b.status &&
          a.met == b.met &&
          a.comment == b.comment &&
          a.extra['kcal'] == b.extra['kcal'] &&
          a.extra['volume'] == b.extra['volume'];

  Future<void> _savePlan(DayPlan updated) async {
    await _db.insert('day_plans', updated.toMap());
    if (updated.dayKey == selectedDayKey) {
      _plan = updated;
      _recompute();
      notifyListeners();
    }
  }

  DayPlan get _planOrNew => _plan ?? DayPlan(dayKey: selectedDayKey);

  Future<void> setWakePlanned(int m) =>
      _savePlan(_planOrNew.copyWith(wakePlannedMin: m));
  Future<void> setWakeActual(int m) =>
      _savePlan(_planOrNew.copyWith(wakeActualMin: m));
  Future<void> setSleepPlanned(int m) =>
      _savePlan(_planOrNew.copyWith(sleepPlannedMin: m));
  Future<void> setSleepActual(int m) =>
      _savePlan(_planOrNew.copyWith(sleepActualMin: m));
  Future<void> setSleepGoal(int m) =>
      _savePlan(_planOrNew.copyWith(sleepGoalMin: m));

  Future<DaySegment> addSegment({
    required SegmentType type,
    String? title,
    int? plannedStartMin,
    int? plannedEndMin,
    SegmentSource source = SegmentSource.manual,
    SegmentLink? link,
    String? linkId,
    double? met,
  }) async {
    final segment = DaySegment(
      id: _uuid.v4(),
      dayKey: selectedDayKey,
      type: type,
      title: title,
      plannedStartMin: plannedStartMin,
      plannedEndMin: plannedEndMin,
      source: source,
      link: link,
      linkId: linkId,
      met: met,
      orderIndex: _segments.length,
    );
    await _db.insert('day_segments', segment.toMap());
    _segments.add(segment);
    _sortSegments();
    _recompute();
    notifyListeners();
    return segment;
  }

  Future<void> updateSegment(DaySegment segment) async {
    await _db.update('day_segments', segment.toMap(),
        where: 'id = ?', whereArgs: [segment.id]);
    final i = _segments.indexWhere((s) => s.id == segment.id);
    if (i != -1) _segments[i] = segment;
    _sortSegments();
    _recompute();
    notifyListeners();
  }

  Future<void> markSegmentDone(String id,
      {int? actualStartMin, int? actualEndMin}) async {
    final i = _segments.indexWhere((s) => s.id == id);
    if (i == -1) return;
    await updateSegment(_segments[i].copyWith(
      status: SegmentStatus.done,
      actualStartMin: actualStartMin,
      actualEndMin: actualEndMin,
    ));
  }

  Future<void> skipSegment(String id) async {
    final i = _segments.indexWhere((s) => s.id == id);
    if (i == -1) return;
    await updateSegment(_segments[i].copyWith(status: SegmentStatus.skipped));
  }

  Future<void> resetSegment(String id) async {
    final i = _segments.indexWhere((s) => s.id == id);
    if (i == -1) return;
    await updateSegment(
        _segments[i].copyWith(status: SegmentStatus.planned, clearActual: true));
  }

  Future<void> deleteSegment(String id) async {
    await _db.delete('day_segments', where: 'id = ?', whereArgs: [id]);
    _segments.removeWhere((s) => s.id == id);
    _recompute();
    notifyListeners();
  }

  Future<void> addNote({String text = '', int? timeMin, String? photoPath}) async {
    final t = text.trim();
    if (t.isEmpty && photoPath == null) return;
    final note = DayNote(
      id: _uuid.v4(),
      dayKey: selectedDayKey,
      timeMin: timeMin ?? nowMinutes,
      text: t,
      photoPath: photoPath,
    );
    await _db.insert('day_notes', note.toMap());
    _notes.add(note);
    _notes.sort((a, b) => a.timeMin.compareTo(b.timeMin));
    notifyListeners();
  }

  Future<void> updateNote(DayNote note) async {
    await _db.update('day_notes', note.toMap(),
        where: 'id = ?', whereArgs: [note.id]);
    final i = _notes.indexWhere((n) => n.id == note.id);
    if (i != -1) _notes[i] = note;
    _notes.sort((a, b) => a.timeMin.compareTo(b.timeMin));
    notifyListeners();
  }

  Future<void> deleteNote(String id) async {
    await _db.delete('day_notes', where: 'id = ?', whereArgs: [id]);
    _notes.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  void _onPedometerUpdate() {
    final todayKey = dayKeyOf(DateTime.now());
    if (todayKey != _lastSeenTodayKey) {
      final followedToday = selectedDayKey == _lastSeenTodayKey;
      _lastSeenTodayKey = todayKey;
      _archiveSteps(force: true);
      if (followedToday) {
        _selectedDate = _dateOnly(DateTime.now());
        _loadDay().then((_) {
          notifyListeners();
          _syncAuto();
        });
      }
      return;
    }
    _archiveSteps();
    if (isTodaySelected && _pedometer != null) {
      _hourly = Map<int, int>.from(_pedometer!.hourlySteps);
      _recompute();
      final now = DateTime.now();
      if (_lastDerivedNotify == null ||
          now.difference(_lastDerivedNotify!).inSeconds >= 30) {
        _lastDerivedNotify = now;
        notifyListeners();
      }
    }
  }

  Future<void> _archiveSteps({bool force = false}) async {
    final p = _pedometer;
    if (p == null) return;
    final now = DateTime.now();
    if (!force &&
        _lastArchive != null &&
        now.difference(_lastArchive!).inSeconds < 60) return;
    _lastArchive = now;
    await _db.upsertHourlySteps(dayKeyOf(now), p.hourlySteps);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _archiveSteps(force: true);
    }
    if (state == AppLifecycleState.resumed) {
      _recompute();
      notifyListeners();
      _scheduleSync(Duration.zero);
    }
  }

  @override
  void dispose() {
    _syncDebounce?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _pedometer?.removeListener(_onPedometerUpdate);
    _nutrition?.removeListener(_onSourceUpdate);
    _fitness?.removeListener(_onSourceUpdate);
    super.dispose();
  }
}

class WorkoutProgramRef {
  final String name;
  final List<dynamic> days;
  final int duration;
  const WorkoutProgramRef(this.name, this.days, this.duration);
}
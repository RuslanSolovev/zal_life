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

/// ПРАВИЛО ВРЕМЕНИ:
/// авто-события (еда, тренировки) ВСЕГДА стоят на плановом якоре.
/// Отметка «съел» / «прошёл» меняет только статус, а реальное время
/// пишется в extra (loggedAt / doneAt / logStart) и НЕ двигает карточку.
/// Перенести событие можно только руками через шторку — тогда ставится
/// extra['pinned'] = true, и синхронизация это время больше не трогает.
class DayFeedProvider extends ChangeNotifier with WidgetsBindingObserver {
  final DayFeedDatabase _db = DayFeedDatabase();
  final Uuid _uuid = const Uuid();

  static const int fullDayMinutes = 1800; // 30:00 — «расширенные сутки»
  static const Duration _tickEvery = Duration(seconds: 30);
  static const int _defaultMealMin = 30;
  static const int _defaultSnackMin = 15;
  static const int _defaultWorkoutMin = 60;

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
  Map<int, int> _lastHourlySnapshot = {};

  bool _initialized = false;
  bool _disposed = false;
  bool _syncing = false;
  bool _syncPending = false;
  int _loadToken = 0;
  int _dataRevision = 0;
  Timer? _syncDebounce;
  Timer? _ticker;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  // ── Getters ────────────────────────────────────────────────
  DateTime get selectedDate => _selectedDate;
  String get selectedDayKey => dayKeyOf(_selectedDate);
  bool get isTodaySelected => selectedDayKey == dayKeyOf(DateTime.now());
  bool get isPastSelected => _selectedDate.isBefore(_dateOnly(DateTime.now()));
  bool get isFutureSelected => _selectedDate.isAfter(_dateOnly(DateTime.now()));
  DayPlan? get plan => _plan;
  List<DaySegment> get segments => List.unmodifiable(_segments);
  List<DayNote> get notes => List.unmodifiable(_notes);
  WorkProfile? get workProfile => _workProfile;
  List<DayTemplate> get templates => List.unmodifiable(_templates);
  int get nowMinutes => minutesOfDay(DateTime.now());
  Map<int, int> get hourlySteps => Map.unmodifiable(_hourly);
  int get dataRevision => _dataRevision;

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
    DaySegment? best;
    for (final s in _segments) {
      if (s.isDone || s.status == SegmentStatus.skipped) continue;
      final st = s.effectiveStartMin;
      final en = s.effectiveEndMin;
      if (st == null || en == null || now < st || now >= en) continue;
      if (best == null ||
          (en - st) < (best.effectiveEndMin! - best.effectiveStartMin!)) {
        best = s;
      }
    }
    return best;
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

  // ── Lifecycle ──────────────────────────────────────────────
  Future<void> init({PedometerProvider? pedometer}) async {
    if (_initialized) return;
    _initialized = true;
    try {
      WidgetsBinding.instance.addObserver(this);
      _lastSeenTodayKey = dayKeyOf(DateTime.now());
      await DaySettings.instance.load();
      DaySettings.instance.addListener(_onSettingsChanged);
      attachPedometer(pedometer);
      await _loadWorkProfile();
      await _loadTemplates();
      await _loadDay();
      await _archiveSteps(force: true);
      _startTicker();
      _notify();
    } catch (e) {
      _initialized = false;
      debugPrint('⚠️ day_feed init: $e');
    }
  }

  void attachPedometer(PedometerProvider? p) {
    if (identical(_pedometer, p)) return;
    _pedometer?.removeListener(_onPedometerUpdate);
    _pedometer = p;
    p?.addListener(_onPedometerUpdate);
    if (isTodaySelected && p != null) _hourly = _canonicalHourly(p);
    _recompute();
  }

  void attachSources({NutritionProvider? nutrition, FitnessProvider? fitness}) {
    if (identical(_nutrition, nutrition) && identical(_fitness, fitness)) return;
    _nutrition?.removeListener(_onSourceUpdate);
    _fitness?.removeListener(_onSourceUpdate);
    _nutrition = nutrition;
    _fitness = fitness;
    nutrition?.addListener(_onSourceUpdate);
    fitness?.addListener(_onSourceUpdate);
    _recompute();
    _notify();
    _scheduleSync(Duration.zero);
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(_tickEvery, (_) => _onTick());
  }

  void _onTick() {
    if (_disposed) return;
    if (dayKeyOf(DateTime.now()) != _lastSeenTodayKey) {
      unawaited(_checkRollover());
      return;
    }
    if (!isTodaySelected) return;
    _recompute();
    _notify();
  }

  void _onSettingsChanged() {
    if (_disposed) return;
    unawaited(applyMealAnchors());
    _recompute();
    _notify();
    _scheduleSync(const Duration(milliseconds: 300));
  }

  void _onSourceUpdate() {
    if (_disposed) return;
    _recompute();
    _notify();
    _scheduleSync(const Duration(milliseconds: 1200));
  }

  void _scheduleSync(Duration delay) {
    _syncDebounce?.cancel();
    if (delay == Duration.zero) {
      unawaited(_syncAuto());
    } else {
      _syncDebounce = Timer(delay, () => unawaited(_syncAuto()));
    }
  }

  Future<void> syncNow() => _syncAuto();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _bumpData() {
    _dataRevision++;
    _notify();
  }

  // ── Загрузка дня ───────────────────────────────────────────
  Future<void> selectDate(DateTime date) async {
    _selectedDate = _dateOnly(date);
    _syncDebounce?.cancel();
    await _loadDay();
    _bumpData();
    await _syncAuto();
  }

  Future<void> _loadDay() async {
    final token = ++_loadToken;
    final key = selectedDayKey;

    final planRows = await _db
        .query('day_plans', where: 'dayKey = ?', whereArgs: [key], limit: 1);
    final segRows =
    await _db.query('day_segments', where: 'dayKey = ?', whereArgs: [key]);
    final noteRows = await _db.query('day_notes',
        where: 'dayKey = ?', whereArgs: [key], orderBy: 'timeMin ASC');

    Map<int, int> hourly;
    final p = _pedometer;
    if (key == dayKeyOf(DateTime.now()) && p != null) {
      hourly = _canonicalHourly(p);
    } else {
      final rows = await _db
          .query('day_steps_hourly', where: 'dayKey = ?', whereArgs: [key]);
      hourly = {
        for (final r in rows)
          (r['hour'] as num).toInt(): (r['steps'] as num?)?.toInt() ?? 0
      };
    }

    if (_disposed || token != _loadToken) return;

    _plan = planRows.isEmpty ? null : DayPlan.fromMap(planRows.first);
    _segments = segRows.map(DaySegment.fromMap).toList();
    _sortSegments();
    _notes = noteRows.map(DayNote.fromMap).toList();
    _hourly = hourly;
    _recompute();
    _dataRevision++;
  }

  Map<int, int> _canonicalHourly(PedometerProvider p) =>
      Map<int, int>.from(p.correctedHourlySteps);

  void _sortSegments() {
    _segments.sort((a, b) {
      final av = a.effectiveStartMin ?? 99999;
      final bv = b.effectiveStartMin ?? 99999;
      final c = av.compareTo(bv);
      return c != 0 ? c : a.orderIndex.compareTo(b.orderIndex);
    });
  }

  // ── Производные ────────────────────────────────────────────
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

    final archived = _hourly.values.fold<int>(0, (a, b) => a + b);
    _steps = (isTodaySelected && pedometer != null) ? pedometer.steps : archived;
    _stepGoal = pedometer?.goal ?? 10000;

    final upto = isTodaySelected ? nowMinutes : fullDayMinutes;
    _battery = DayEnergy.compute(
      segments: _segments,
      plan: _plan,
      weightKg: _weight,
      uptoMinutes: upto,
      kcalEaten: _kcalEaten,
      stepsIn: stepsInWindow,
    );

    var onTime = 0, withPlan = 0, done = 0, active = 0;
    for (final s in _segments) {
      if (s.status == SegmentStatus.skipped) continue;
      active++;
      if (s.isDone) done++;
      final p = s.plannedStartMin;
      if (p == null) continue;
      withPlan++;
      // Не переносили руками → считаем, что сделано по плану.
      final a = s.actualStartMin ?? p;
      if (s.isDone && (a - p).abs() <= 15) onTime++;
    }
    _adherence =
    withPlan > 0 ? onTime / withPlan : (active == 0 ? 0 : done / active);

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

  // ── Профиль работы / шаблоны ───────────────────────────────
  Future<void> _loadWorkProfile() async {
    final rows = await _db.query('work_profiles', limit: 1);
    _workProfile = rows.isEmpty ? null : WorkProfile.fromMap(rows.first);
  }

  Future<void> saveWorkProfile(WorkProfile profile) async {
    await _db.insert('work_profiles', profile.toMap());
    _workProfile = profile;
    _recompute();
    _bumpData();
  }

  Future<void> _loadTemplates() async {
    final rows = await _db.query('day_templates', orderBy: 'createdAt ASC');
    _templates = rows.map(DayTemplate.fromMap).toList();
  }

  Future<void> addTemplate(DayTemplate template) async {
    await _db.insert('day_templates', template.toMap());
    _templates.add(template);
    _bumpData();
  }

  Future<void> updateTemplate(DayTemplate template) async {
    await _db.update('day_templates', template.toMap(),
        where: 'id = ?', whereArgs: [template.id]);
    final i = _templates.indexWhere((t) => t.id == template.id);
    if (i != -1) _templates[i] = template;
    _bumpData();
  }

  Future<void> deleteTemplate(String id) async {
    await _db.delete('day_templates', where: 'id = ?', whereArgs: [id]);
    _templates.removeWhere((t) => t.id == id);
    _bumpData();
  }

  Future<DayPlan?> _planFor(String dayKey) async {
    if (dayKey == selectedDayKey) return _plan;
    final rows = await _db
        .query('day_plans', where: 'dayKey = ?', whereArgs: [dayKey], limit: 1);
    return rows.isEmpty ? null : DayPlan.fromMap(rows.first);
  }

  Future<void> _clearPlanSegments(String dayKey, bool isCurrent) async {
    await _db.delete('day_segments',
        where: 'dayKey = ? AND source = ?',
        whereArgs: [dayKey, SegmentSource.plan.name]);
    if (isCurrent) _segments.removeWhere((s) => s.source == SegmentSource.plan);
  }

  Future<void> applyTemplate(DayTemplate template, DateTime date) async {
    final dayKey = dayKeyOf(date);
    final isCurrent = dayKey == selectedDayKey;
    final existing = await _planFor(dayKey);

    await _clearPlanSegments(dayKey, isCurrent);
    await _savePlan(DayPlan(
      dayKey: dayKey,
      templateId: template.id,
      wakePlannedMin: template.wakePlannedMin,
      wakeActualMin: existing?.wakeActualMin,
      sleepPlannedMin: template.sleepPlannedMin,
      sleepActualMin: existing?.sleepActualMin,
      sleepGoalMin: template.sleepGoalMin,
    ));

    for (var i = 0; i < template.segments.length; i++) {
      final seg = template.segments[i];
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
        orderIndex: i,
      );
      await _db.insert('day_segments', newSeg.toMap());
      if (isCurrent) _segments.add(newSeg);
    }

    if (isCurrent) {
      _sortSegments();
      _recompute();
      _bumpData();
    }
  }

  Future<void> copyFromPreviousDay(DateTime targetDate) async {
    final previous = _dateOnly(targetDate).subtract(const Duration(days: 1));
    final prevKey = dayKeyOf(previous);
    final targetKey = dayKeyOf(targetDate);
    final isCurrent = targetKey == selectedDayKey;
    final targetPlan = await _planFor(targetKey);

    await _clearPlanSegments(targetKey, isCurrent);

    final prevPlan = await _planFor(prevKey);
    if (prevPlan != null) {
      await _savePlan(DayPlan(
        dayKey: targetKey,
        templateId: prevPlan.templateId,
        wakePlannedMin: prevPlan.wakePlannedMin,
        wakeActualMin: targetPlan?.wakeActualMin,
        sleepPlannedMin: prevPlan.sleepPlannedMin,
        sleepActualMin: targetPlan?.sleepActualMin,
        sleepGoalMin: prevPlan.sleepGoalMin,
      ));
    }

    final segRows = await _db.query('day_segments',
        where: 'dayKey = ? AND source = ?',
        whereArgs: [prevKey, SegmentSource.plan.name]);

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
        orderIndex: seg.orderIndex,
      );
      await _db.insert('day_segments', newSeg.toMap());
      if (isCurrent) _segments.add(newSeg);
    }

    if (isCurrent) {
      _sortSegments();
      _recompute();
      _bumpData();
    }
  }

  Future<void> applyWorkSchedule(
      WorkSchedule schedule,
      DayTemplate? workTemplate,
      DayTemplate? weekendTemplate,
      DateTime weekStart,
      ) async {
    for (var i = 0; i < 7; i++) {
      final date = _dateOnly(weekStart).add(Duration(days: i));
      final template = schedule.workdays.contains(date.weekday)
          ? workTemplate
          : weekendTemplate;
      if (template != null) await applyTemplate(template, date);
    }
    _recompute();
    _bumpData();
  }

  // ── Якоря ──────────────────────────────────────────────────
  int _mealAnchor(MealType m) => DaySettings.instance.anchorFor(m);

  int _mealDuration(MealType m) =>
      (m == MealType.snack1 || m == MealType.snack2)
          ? _defaultSnackMin
          : _defaultMealMin;

  MealType _mealTypeOf(DaySegment s) {
    final raw = s.extra['mealType'] ?? s.linkId;
    if (raw is String) {
      for (final m in MealType.values) {
        if (m.name == raw) return m;
      }
    }
    return MealType.other;
  }

  /// Двигает только НЕ закреплённые пользователем события.
  Future<void> applyMealAnchors() async {
    var changed = false;
    final workoutAnchor = DaySettings.instance.workoutAnchor;

    for (final s in _segments.where((x) => x.source == SegmentSource.auto)) {
      if (s.extra['pinned'] == true) continue;

      int? newStart;
      int? newEnd;

      if (s.link == SegmentLink.mealEntry) {
        final meal = _mealTypeOf(s);
        final anchor = _mealAnchor(meal);
        if (s.plannedStartMin == anchor) continue;
        final dur = (s.plannedStartMin != null && s.plannedEndMin != null)
            ? s.plannedEndMin! - s.plannedStartMin!
            : _mealDuration(meal);
        newStart = anchor;
        newEnd = anchor + dur;
      } else if (s.extra['anchored'] == true && !s.isDone) {
        if (s.plannedStartMin == workoutAnchor) continue;
        final dur = (s.plannedStartMin != null && s.plannedEndMin != null)
            ? s.plannedEndMin! - s.plannedStartMin!
            : _defaultWorkoutMin;
        newStart = workoutAnchor;
        newEnd = workoutAnchor + dur;
      }

      if (newStart == null) continue;
      final updated =
      s.copyWith(plannedStartMin: newStart, plannedEndMin: newEnd);
      await _db.update('day_segments', updated.toMap(),
          where: 'id = ?', whereArgs: [s.id]);
      final i = _segments.indexWhere((x) => x.id == s.id);
      if (i != -1) _segments[i] = updated;
      changed = true;
    }

    if (changed) {
      _sortSegments();
      _recompute();
      _bumpData();
    }
  }

  // ── Авто-синхронизация ─────────────────────────────────────
  Future<void> _syncAuto() async {
    if (_disposed) return;
    if (_syncing) {
      _syncPending = true;
      return;
    }
    _syncing = true;
    try {
      await _syncAutoInternal();
    } catch (e) {
      debugPrint('⚠️ day_feed auto-sync: $e');
    } finally {
      _syncing = false;
      if (_syncPending && !_disposed) {
        _syncPending = false;
        unawaited(_syncAuto());
      }
    }
  }

  Future<void> _syncAutoInternal() async {
    final nutrition = _nutrition;
    final fitness = _fitness;
    if (nutrition == null && fitness == null) return;

    final key = selectedDayKey;
    final date = _selectedDate;
    final desired = <DaySegment>[];

    // ── ЕДА ──
    if (nutrition != null) {
      final entries = nutrition.getEntriesForDate(date);
      final byType = <MealType, List<FoodDiaryEntry>>{};
      for (final e in entries) {
        byType.putIfAbsent(e.mealType, () => []).add(e);
      }

      final planMeals = nutrition
          .getMealsForDay(date)
          .where((m) => (m.templateId ?? '').isNotEmpty)
          .toList();
      final usedTypes = <MealType>{};

      for (final meal in planMeals) {
        final type = meal.mealType;
        final items = usedTypes.contains(type)
            ? const <FoodDiaryEntry>[]
            : (byType[type] ?? const <FoodDiaryEntry>[]);
        usedTypes.add(type);

        final anchor = _mealAnchor(type);
        final dur = _mealDuration(type);
        final skipped = meal.note == 'Пропущено';
        final done = meal.isCompleted && !skipped;
        final kcal = items.fold<double>(0, (s, e) => s + e.calories);
        final loggedAt = _earliestTime(items);

        desired.add(DaySegment(
          id: _uuid.v4(),
          dayKey: key,
          type: SegmentType.meal,
          source: SegmentSource.auto,
          status: skipped
              ? SegmentStatus.skipped
              : (done ? SegmentStatus.done : SegmentStatus.planned),
          title: _mealTitle(nutrition, meal),
          // Позиция на ленте = план. Факт времени — только в extra.
          plannedStartMin: anchor,
          plannedEndMin: anchor + dur,
          actualStartMin: null,
          actualEndMin: null,
          link: SegmentLink.mealEntry,
          linkId: meal.id,
          extra: {
            'kcal': kcal.round(),
            'items': items.length,
            'mealType': type.name,
            'planMealId': meal.id,
            if (done && loggedAt != null) 'loggedAt': loggedAt,
          },
        ));
      }

      for (final entry in byType.entries) {
        final type = entry.key;
        if (usedTypes.contains(type)) continue;
        final items = entry.value;
        final anchor = _mealAnchor(type);
        final dur = _mealDuration(type);
        final kcal = items.fold<double>(0, (s, e) => s + e.calories);
        final tpl = items.first.templateName;
        final title = (tpl != null && tpl.trim().isNotEmpty && items.length <= 3)
            ? tpl
            : type.displayName;

        desired.add(DaySegment(
          id: _uuid.v4(),
          dayKey: key,
          type: SegmentType.meal,
          source: SegmentSource.auto,
          status: SegmentStatus.done,
          title: title,
          plannedStartMin: anchor,
          plannedEndMin: anchor + dur,
          actualStartMin: null,
          actualEndMin: null,
          link: SegmentLink.mealEntry,
          linkId: type.name,
          extra: {
            'kcal': kcal.round(),
            'items': items.length,
            'mealType': type.name,
            if (_earliestTime(items) != null) 'loggedAt': _earliestTime(items),
          },
        ));
      }
    }

    // ── ТРЕНИРОВКИ ──
    if (fitness != null) {
      final anchor = DaySettings.instance.workoutAnchor;
      final logs = fitness.getLogsForDate(date);

      for (final log in logs) {
        final pending = log.status == WorkoutDayStatus.pending;
        final skipped = log.status == WorkoutDayStatus.skipped;
        final dur = _workoutDuration(fitness, log.programId);
        final logStart =
        log.startTime != null ? minutesOfDay(log.startTime!) : null;
        final logEnd = log.endTime != null ? minutesOfDay(log.endTime!) : null;

        desired.add(DaySegment(
          id: _uuid.v4(),
          dayKey: key,
          type: SegmentType.workout,
          source: SegmentSource.auto,
          status: skipped
              ? SegmentStatus.skipped
              : (pending ? SegmentStatus.planned : SegmentStatus.done),
          title: _workoutTitle(fitness, log.programId),
          // Стоит на якоре, даже если тренировка прошла в другое время.
          plannedStartMin: anchor,
          plannedEndMin: anchor + dur,
          actualStartMin: null,
          actualEndMin: null,
          met: 3.5 + (log.avgRpe ?? 5) * 0.4,
          link: SegmentLink.workoutLog,
          linkId: log.id,
          comment: log.comment,
          extra: {
            'volume': (log.totalVolume ?? 0).round(),
            'rpe': log.avgRpe ?? 0,
            'anchored': true,
            if (log.programId != null) 'programId': log.programId,
            if (logStart != null) 'logStart': logStart,
            if (logEnd != null) 'logEnd': logEnd,
          },
        ));
      }

      final session = fitness.activeSession;
      if (session != null && logs.isEmpty && !isPastSelected) {
        final ref = _programRef(fitness, session.programId);
        if (ref != null &&
            session.currentDayIndex >= 0 &&
            session.currentDayIndex < ref.days.length) {
          final day = ref.days[session.currentDayIndex];
          if (day.isRestDay == false) {
            desired.add(DaySegment(
              id: _uuid.v4(),
              dayKey: key,
              type: SegmentType.workout,
              source: SegmentSource.auto,
              status: SegmentStatus.planned,
              title: ref.name,
              plannedStartMin: anchor,
              plannedEndMin: anchor + ref.duration,
              met: 5.0,
              link: SegmentLink.programDay,
              linkId: day.id,
              extra: {
                'planned': true,
                'anchored': true,
                'exercises': day.exercises.length,
                'programId': session.programId,
              },
            ));
          }
        }
      }
    }

    if (_disposed || key != selectedDayKey) return;

    var changed = false;
    final olds = _segments.where((s) => s.source == SegmentSource.auto).toList();
    final desiredKeys = desired.map(_identity).toSet();
    final adopted = <String>{};

    for (final d in desired) {
      var i = _segments.indexWhere((s) =>
      s.source == SegmentSource.auto &&
          s.link == d.link &&
          s.linkId == d.linkId);

      if (i == -1 && d.link == SegmentLink.workoutLog) {
        final pid = d.extra['programId'];
        i = _segments.indexWhere((s) =>
        s.source == SegmentSource.auto &&
            s.link == SegmentLink.programDay &&
            !adopted.contains(s.id) &&
            (pid == null || s.extra['programId'] == pid));
        if (i != -1) adopted.add(_segments[i].id);
      }

      if (i == -1) {
        await _db.insert('day_segments', d.toMap());
        changed = true;
        continue;
      }

      final old = _segments[i];
      final pinned = old.extra['pinned'] == true;

      final extra = Map<String, dynamic>.from(d.extra);
      if (pinned) extra['pinned'] = true;

      var status = d.status;
      if (d.link == SegmentLink.workoutLog &&
          d.status == SegmentStatus.planned &&
          old.extra['feedDone'] == true) {
        status = SegmentStatus.done;
        extra['feedDone'] = true;
      }
      if (status == SegmentStatus.done && old.extra['doneAt'] != null) {
        extra['doneAt'] = old.extra['doneAt'];
      }

      final merged = old.copyWith(
        type: d.type,
        source: d.source,
        status: status,
        title: d.title,
        // Закреплённое пользователем время неприкосновенно.
        plannedStartMin: old.plannedStartMin ?? d.plannedStartMin,
        plannedEndMin: old.plannedEndMin ?? d.plannedEndMin,
        actualStartMin: pinned ? old.actualStartMin : null,
        actualEndMin: pinned ? old.actualEndMin : null,
        clearActual: !pinned,
        met: d.met,
        link: d.link,
        linkId: d.linkId,
        rating: old.rating,
        comment: d.comment ?? old.comment,
        photos: old.photos,
        extra: extra,
      );

      if (!_sameAuto(old, merged)) {
        await _db.update('day_segments', merged.toMap(),
            where: 'id = ?', whereArgs: [old.id]);
        changed = true;
      }
    }

    for (final old in olds) {
      if (desiredKeys.contains(_identity(old))) continue;
      if (adopted.contains(old.id)) continue;
      await _db.delete('day_segments', where: 'id = ?', whereArgs: [old.id]);
      changed = true;
    }

    if (changed) {
      await _loadDay();
      _bumpData();
    }
  }

  String _identity(DaySegment s) => '${s.link?.name}:${s.linkId}';

  int? _earliestTime(List<FoodDiaryEntry> items) {
    final times = items
        .map((e) => DateTime.tryParse(e.time ?? ''))
        .whereType<DateTime>()
        .map(minutesOfDay)
        .toList();
    if (times.isEmpty) return null;
    return times.reduce((a, b) => a < b ? a : b);
  }

  String _mealTitle(NutritionProvider n, PlanMeal meal) {
    final raw = meal.templateId ?? '';
    if (raw.startsWith('PROD:')) {
      final id = raw.replaceFirst('PROD:', '');
      for (final p in n.products) {
        if (p.id == id) return p.name;
      }
    } else if (raw.isNotEmpty) {
      for (final t in n.templates) {
        if (t.id == raw) return t.name;
      }
    }
    return meal.mealType.displayName;
  }

  String _workoutTitle(FitnessProvider f, String? programId) {
    if (programId != null) {
      for (final p in f.programs) {
        if (p.id == programId) return p.name;
      }
    }
    return 'Тренировка';
  }

  int _workoutDuration(FitnessProvider f, String? programId) {
    if (programId != null) {
      for (final p in f.programs) {
        if (p.id == programId) return p.sessionDurationMinutes;
      }
    }
    return _defaultWorkoutMin;
  }

  WorkoutProgramRef? _programRef(FitnessProvider f, String? programId) {
    if (programId == null) return null;
    for (final p in f.programs) {
      if (p.id == programId) {
        return WorkoutProgramRef(p.name, p.days, p.sessionDurationMinutes);
      }
    }
    return null;
  }

  bool _mapEq(Map a, Map b) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (!b.containsKey(k) || a[k] != b[k]) return false;
    }
    return true;
  }

  bool _sameAuto(DaySegment a, DaySegment b) =>
      a.type == b.type &&
          a.status == b.status &&
          a.title == b.title &&
          a.actualStartMin == b.actualStartMin &&
          a.actualEndMin == b.actualEndMin &&
          a.plannedStartMin == b.plannedStartMin &&
          a.plannedEndMin == b.plannedEndMin &&
          a.met == b.met &&
          a.comment == b.comment &&
          a.link == b.link &&
          a.linkId == b.linkId &&
          _mapEq(a.extra, b.extra);

  PlanMeal? planMealFor(DaySegment s) {
    final n = _nutrition;
    if (n == null || s.link != SegmentLink.mealEntry) return null;
    final id = s.linkId;
    if (id == null) return null;
    for (final m in n.getMealsForDay(_selectedDate)) {
      if (m.id == id) return m;
    }
    return null;
  }

  // ── План дня ───────────────────────────────────────────────
  Future<void> _savePlan(DayPlan updated) async {
    await _db.insert('day_plans', updated.toMap());
    if (updated.dayKey == selectedDayKey) {
      _plan = updated;
      _recompute();
      _bumpData();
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

  // ── Сегменты ───────────────────────────────────────────────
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
    _bumpData();
    return segment;
  }

  /// Если пользователь изменил время — событие «закрепляется» (pinned),
  /// и авто-синхронизация больше не двигает его обратно на якорь.
  Future<void> updateSegment(DaySegment segment,
      {bool pinOnTimeChange = true}) async {
    final i = _segments.indexWhere((s) => s.id == segment.id);
    var next = segment;

    if (i != -1 && pinOnTimeChange) {
      final old = _segments[i];
      final timeChanged = old.plannedStartMin != segment.plannedStartMin ||
          old.plannedEndMin != segment.plannedEndMin ||
          old.actualStartMin != segment.actualStartMin ||
          old.actualEndMin != segment.actualEndMin;
      if (timeChanged && segment.source == SegmentSource.auto) {
        final extra = Map<String, dynamic>.from(segment.extra)
          ..['pinned'] = true;
        next = segment.copyWith(extra: extra);
      }
    }

    await _db.update('day_segments', next.toMap(),
        where: 'id = ?', whereArgs: [next.id]);

    if (i == -1) {
      if (next.dayKey == selectedDayKey) await _loadDay();
      _bumpData();
      return;
    }
    _segments[i] = next;
    _sortSegments();
    _recompute();
    _bumpData();
  }

  /// Явный перенос события пользователем.
  Future<void> moveSegment(String id, int startMin, {int? endMin}) async {
    final i = _segments.indexWhere((s) => s.id == id);
    if (i == -1) return;
    final s = _segments[i];
    final dur = (s.plannedStartMin != null && s.plannedEndMin != null)
        ? s.plannedEndMin! - s.plannedStartMin!
        : _defaultMealMin;
    await updateSegment(s.copyWith(
      plannedStartMin: startMin,
      plannedEndMin: endMin ?? startMin + dur,
    ));
  }

  /// Отметка «сделано» НЕ двигает событие: время остаётся плановым.
  Future<void> markSegmentDone(String id,
      {int? actualStartMin, int? actualEndMin}) async {
    final i = _segments.indexWhere((s) => s.id == id);
    if (i == -1) return;
    final s = _segments[i];

    final extra = Map<String, dynamic>.from(s.extra);
    extra['doneAt'] =
    isTodaySelected ? nowMinutes : (s.plannedStartMin ?? nowMinutes);
    if (s.link == SegmentLink.workoutLog && !s.isDone) extra['feedDone'] = true;

    final explicitTime = actualStartMin != null || actualEndMin != null;
    await updateSegment(
      s.copyWith(
        status: SegmentStatus.done,
        actualStartMin: actualStartMin,
        actualEndMin: actualEndMin,
        extra: extra,
      ),
      pinOnTimeChange: explicitTime,
    );
  }

  Future<void> skipSegment(String id) async {
    final i = _segments.indexWhere((s) => s.id == id);
    if (i == -1) return;
    await updateSegment(_segments[i].copyWith(status: SegmentStatus.skipped),
        pinOnTimeChange: false);
  }

  /// Сброс возвращает событие к плановому времени (снимает закрепление).
  Future<void> resetSegment(String id) async {
    final i = _segments.indexWhere((s) => s.id == id);
    if (i == -1) return;
    final extra = Map<String, dynamic>.from(_segments[i].extra)
      ..remove('feedDone')
      ..remove('pinned')
      ..remove('doneAt');
    await updateSegment(
      _segments[i].copyWith(
        status: SegmentStatus.planned,
        clearActual: true,
        extra: extra,
      ),
      pinOnTimeChange: false,
    );
  }

  Future<void> deleteSegment(String id) async {
    await _db.delete('day_segments', where: 'id = ?', whereArgs: [id]);
    _segments.removeWhere((s) => s.id == id);
    _recompute();
    _bumpData();
  }

  // ── Заметки ────────────────────────────────────────────────
  Future<void> addNote(
      {String text = '', int? timeMin, String? photoPath}) async {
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
    _bumpData();
  }

  Future<void> updateNote(DayNote note) async {
    await _db.update('day_notes', note.toMap(),
        where: 'id = ?', whereArgs: [note.id]);
    final i = _notes.indexWhere((n) => n.id == note.id);
    if (i != -1) _notes[i] = note;
    _notes.sort((a, b) => a.timeMin.compareTo(b.timeMin));
    _bumpData();
  }

  Future<void> deleteNote(String id) async {
    await _db.delete('day_notes', where: 'id = ?', whereArgs: [id]);
    _notes.removeWhere((n) => n.id == id);
    _bumpData();
  }

  // ── Шаги / полночь ─────────────────────────────────────────
  void _onPedometerUpdate() {
    if (_disposed) return;
    final p = _pedometer;
    if (p != null && p.hourlySteps.values.any((v) => v > 0)) {
      _lastHourlySnapshot = Map<int, int>.from(p.hourlySteps);
    }
    if (dayKeyOf(DateTime.now()) != _lastSeenTodayKey) {
      unawaited(_checkRollover());
      return;
    }
    unawaited(_archiveSteps());
    if (isTodaySelected && p != null) {
      _hourly = _canonicalHourly(p);
      _recompute();
      final now = DateTime.now();
      if (_lastDerivedNotify == null ||
          now.difference(_lastDerivedNotify!).inSeconds >= 30) {
        _lastDerivedNotify = now;
        _notify();
      }
    }
  }

  Future<void> _checkRollover() async {
    final todayKey = dayKeyOf(DateTime.now());
    if (todayKey == _lastSeenTodayKey) return;

    final previousKey = _lastSeenTodayKey;
    final followedToday = selectedDayKey == previousKey;
    final snapshot = _lastHourlySnapshot.isNotEmpty
        ? _lastHourlySnapshot
        : Map<int, int>.from(_pedometer?.hourlySteps ?? const {});

    _lastSeenTodayKey = todayKey;
    _lastHourlySnapshot = {};

    if (snapshot.values.any((v) => v > 0)) {
      await _db.upsertHourlySteps(previousKey, snapshot);
    }
    if (_disposed) return;

    if (followedToday) {
      _selectedDate = _dateOnly(DateTime.now());
      await _loadDay();
      _bumpData();
      unawaited(_syncAuto());
    } else {
      _recompute();
      _notify();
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
    final data = Map<int, int>.from(p.hourlySteps);
    if (data.isEmpty) return;
    await _db.upsertHourlySteps(dayKeyOf(now), data);
  }

  // ── Диапазоны для аналитики ────────────────────────────────
  Future<List<DaySegment>> segmentsBetween(DateTime from, DateTime to) async {
    final rows = await _db.query('day_segments',
        where: 'dayKey >= ? AND dayKey <= ?',
        whereArgs: [dayKeyOf(_dateOnly(from)), dayKeyOf(_dateOnly(to))]);
    return rows.map(DaySegment.fromMap).toList();
  }

  Future<Map<String, DayPlan>> plansBetween(DateTime from, DateTime to) async {
    final rows = await _db.query('day_plans',
        where: 'dayKey >= ? AND dayKey <= ?',
        whereArgs: [dayKeyOf(_dateOnly(from)), dayKeyOf(_dateOnly(to))]);
    return {
      for (final r in rows) (r['dayKey'] ?? '').toString(): DayPlan.fromMap(r),
    };
  }

  Future<Map<String, List<SegmentType>>> segmentTypesByDay(
      DateTime from,
      DateTime to, {
        int maxPerDay = 4,
      }) async {
    final segs = await segmentsBetween(from, to);
    final out = <String, List<SegmentType>>{};
    for (final s in segs) {
      final list = out.putIfAbsent(s.dayKey, () => <SegmentType>[]);
      if (list.length >= maxPerDay || list.contains(s.type)) continue;
      list.add(s.type);
    }
    return out;
  }

  // ── App lifecycle ──────────────────────────────────────────
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _ticker?.cancel();
      unawaited(_archiveSteps(force: true));
    }
    if (state == AppLifecycleState.resumed) {
      _startTicker();
      unawaited(_checkRollover());
      _recompute();
      _notify();
      _scheduleSync(Duration.zero);
    }
    if (state == AppLifecycleState.detached) {
      unawaited(_archiveSteps(force: true));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _syncDebounce?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    DaySettings.instance.removeListener(_onSettingsChanged);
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
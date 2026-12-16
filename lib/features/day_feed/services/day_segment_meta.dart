// ZAL LIFE — META RESOLVER ДЛЯ ЛЕНТЫ ДНЯ
// КБЖУ — по логике plan_tracker_screen. Тренировки — format-aware метрики.
import 'dart:convert';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fitness/models/enums.dart';
import '../../fitness/models/fitness_models.dart';
import '../../fitness/models/helpers.dart';
import '../../fitness/providers/fitness_provider.dart';
import '../../nutrition/models/nutrition_models.dart';
import '../../nutrition/models/nutrition_program.dart';
import '../../nutrition/providers/nutrition_provider.dart';
import '../models/day_feed_models.dart';
import '../providers/day_feed_provider.dart';

class DayMetaPalette {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEEF0E9);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);
  static const rose = Color(0xFFD77D82);
  static const blue = Color(0xFF7296C6);
  static const yellow = Color(0xFFC49B42);
  static const peach = Color(0xFFC98760);
}

String foodKey(String v) => v.trim().toLowerCase();

String dishEmoji(String value) {
  final name = value.toLowerCase();
  if (RegExp(r'каша|овсян|гранол|мюсли').hasMatch(name)) return '🥣';
  if (RegExp(r'суп|борщ|бульон|крем-суп').hasMatch(name)) return '🍲';
  if (RegExp(r'салат|зелень|овощн').hasMatch(name)) return '🥗';
  if (RegExp(r'паст|макарон|спагет|лапш').hasMatch(name)) return '🍝';
  if (RegExp(r'куриц|индейк|цыпл|наггет').hasMatch(name)) return '🍗';
  if (RegExp(r'рыб|лосос|тунец|кревет|морепродукт').hasMatch(name)) return '🐟';
  if (RegExp(r'рис|плов|ризотто|греч|булгур|киноа').hasMatch(name)) return '🍚';
  if (RegExp(r'яич|омлет|скрэмбл').hasMatch(name)) return '🍳';
  if (RegExp(r'блин|панкейк|сырник|олад').hasMatch(name)) return '🥞';
  if (RegExp(r'сэндвич|бутерброд|тост|бургер|ролл').hasMatch(name)) return '🥪';
  if (RegExp(r'творог|йогурт|сырн').hasMatch(name)) return '🥛';
  if (RegExp(r'десерт|торт|пирог|печень|мусс').hasMatch(name)) return '🍰';
  if (RegExp(r'картоф|пюре').hasMatch(name)) return '🥔';
  if (RegExp(r'мяс|говядин|свинин|котлет|тефтел').hasMatch(name)) return '🥩';
  return '🍽️';
}

const String kTrackerExclusionsPrefsKey =
    'zal_plan_tracker_excluded_ingredients_v1';

Future<Map<String, Set<String>>> loadTrackerExclusions() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(kTrackerExclusionsPrefsKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return {};
    final out = <String, Set<String>>{};
    for (final e in decoded.entries) {
      if (e.value is List) {
        out[e.key] = (e.value as List).whereType<String>().toSet();
      }
    }
    return out;
  } catch (_) {
    return {};
  }
}

Set<String> exclusionsForMeal(
    PlanMeal meal,
    Map<String, Set<String>> trackerPrefs,
    ) {
  final fromPrefs = trackerPrefs[meal.id];
  if (fromPrefs != null) return fromPrefs;
  final note = meal.note;
  if (note != null && note.startsWith('{')) {
    try {
      final m = jsonDecode(note);
      if (m is Map && m['excluded'] is List) {
        return (m['excluded'] as List).whereType<String>().toSet();
      }
    } catch (_) {}
  }
  return const <String>{};
}

double templateKcalFromProducts(NutritionProvider p, MealTemplate t) {
  var total = 0.0;
  var matched = 0;
  for (final item in t.items) {
    final product = p.products
        .where((x) => foodKey(x.name) == foodKey(item.name.toString()))
        .firstOrNull;
    if (product == null) continue;
    total += product.calories * (item.grams as num).toDouble() / 100.0;
    matched++;
  }
  if (matched == 0) return t.caloriesPerPortion.toDouble();
  return total;
}

double ingredientKcal(
    NutritionProvider p,
    MealTemplate t,
    Set<String> excluded,
    ) {
  if (excluded.isEmpty) return 0;
  var total = 0.0;
  for (var i = 0; i < t.items.length; i++) {
    if (!excluded.contains('idx_$i')) continue;
    final item = t.items[i];
    final product = p.products
        .where((x) => foodKey(x.name) == foodKey(item.name.toString()))
        .firstOrNull;
    if (product != null) {
      total += product.calories * (item.grams as num).toDouble() / 100.0;
    }
  }
  return total;
}

double mealKcal(NutritionProvider p, PlanMeal meal, Set<String> excluded) {
  final rawId = meal.templateId ?? '';
  if (rawId.isEmpty) return 0;
  final portions = (meal.portions ?? 1.0).toDouble();
  if (rawId.startsWith('PROD:')) {
    final id = rawId.replaceFirst('PROD:', '');
    final product = p.products.where((x) => x.id == id).firstOrNull;
    return (product?.calories ?? 0) * portions;
  }
  final t = p.templates.where((x) => x.id == rawId).firstOrNull;
  if (t == null) return 0;
  final base = templateKcalFromProducts(p, t);
  final exc = ingredientKcal(p, t, excluded);
  return (base - exc).clamp(0.0, double.infinity).toDouble() * portions;
}

({double p, double f, double c}) mealMacros(
    NutritionProvider prov,
    PlanMeal meal,
    Set<String> excluded,
    ) {
  final rawId = meal.templateId ?? '';
  final portions = (meal.portions ?? 1.0).toDouble();
  var protein = 0.0, fat = 0.0, carbs = 0.0;
  if (rawId.startsWith('PROD:')) {
    final product = prov.products
        .where((x) => x.id == rawId.replaceFirst('PROD:', ''))
        .firstOrNull;
    if (product != null) {
      protein = product.protein * portions;
      fat = product.fat * portions;
      carbs = product.carbs * portions;
    }
  } else {
    final t = prov.templates.where((x) => x.id == rawId).firstOrNull;
    if (t != null) {
      for (var i = 0; i < t.items.length; i++) {
        if (excluded.contains('idx_$i')) continue;
        final item = t.items[i];
        final food = prov.products
            .where((x) => foodKey(x.name) == foodKey(item.name.toString()))
            .firstOrNull;
        if (food == null) continue;
        final factor = (item.grams as num).toDouble() * portions / 100.0;
        protein += food.protein * factor;
        fat += food.fat * factor;
        carbs += food.carbs * factor;
      }
    }
  }
  return (p: protein, f: fat, c: carbs);
}

({double kcal, double p, double f, double c, int waterMl}) liveDayTotals(
    NutritionProvider prov,
    DateTime date,
    ) {
  var kcal = 0.0, p = 0.0, f = 0.0, c = 0.0;
  for (final e in prov.getEntriesForDate(date)) {
    final product =
        prov.products.where((x) => x.id == e.productId).firstOrNull ??
            prov.products
                .where((x) => foodKey(x.name) == foodKey(e.productName))
                .firstOrNull;
    if (product == null) {
      kcal += e.calories;
      p += e.protein;
      f += e.fat;
      c += e.carbs;
      continue;
    }
    final factor = e.grams / 100.0;
    kcal += product.calories * factor;
    p += product.protein * factor;
    f += product.fat * factor;
    c += product.carbs * factor;
  }
  return (kcal: kcal, p: p, f: f, c: c, waterMl: prov.getWaterForDate(date));
}

// ═══════════════ ОТМЕТКА ПРИЁМА (как в трекере) ═══════════════
List<FoodDiaryEntry> _entriesForPlanMeal(
    NutritionProvider p,
    PlanMeal meal,
    DateTime date,
    ) {
  final all = p.getEntriesForDate(date);
  final rawId = meal.templateId ?? '';
  if (rawId.isEmpty) return const [];
  final portions = (meal.portions ?? 1.0).toDouble();

  if (rawId.startsWith('PROD:')) {
    final pid = rawId.replaceFirst('PROD:', '');
    final product = p.products.where((x) => x.id == pid).firstOrNull;
    final rows = all
        .where((e) =>
    e.mealType == meal.mealType &&
        (e.productId == pid ||
            (product != null &&
                foodKey(e.productName) == foodKey(product.name))))
        .toList();
    if (rows.isEmpty) return const [];
    final expected = portions * 100.0;
    rows.sort((a, b) =>
        (a.grams - expected).abs().compareTo((b.grams - expected).abs()));
    return [rows.first];
  }

  final t = p.templates.where((x) => x.id == rawId).firstOrNull;
  if (t == null) {
    return all
        .where((e) => e.mealType == meal.mealType && e.templateId == rawId)
        .toList();
  }
  final pool = all
      .where((e) =>
  e.mealType == meal.mealType &&
      (e.templateId == rawId ||
          foodKey(e.templateName ?? '') == foodKey(t.name)))
      .toList();
  final result = <FoodDiaryEntry>[];
  for (final item in t.items) {
    final name = foodKey(item.name.toString());
    final grams = (item.grams as num).toDouble() * portions;
    final tol = (grams * 0.12).clamp(3.0, 12.0);
    var idx = pool.indexWhere((e) =>
    foodKey(e.productName) == name && (e.grams - grams).abs() <= tol);
    if (idx < 0) {
      idx = pool.indexWhere((e) => foodKey(e.productName) == name);
    }
    if (idx >= 0) result.add(pool.removeAt(idx));
  }
  return result;
}

Future<void> _removeExcludedFromNewEntries(
    NutritionProvider p,
    PlanMeal meal,
    DateTime date,
    Set<String> excluded,
    Set<String> beforeIds,
    ) async {
  final rawId = meal.templateId ?? '';
  if (rawId.isEmpty || rawId.startsWith('PROD:') || excluded.isEmpty) return;
  final t = p.templates.where((x) => x.id == rawId).firstOrNull;
  if (t == null) return;
  final counts = <String, int>{};
  for (var i = 0; i < t.items.length; i++) {
    if (!excluded.contains('idx_$i')) continue;
    final k = foodKey(t.items[i].name.toString());
    counts[k] = (counts[k] ?? 0) + 1;
  }
  final created = p
      .getEntriesForDate(date)
      .where((e) =>
  !beforeIds.contains(e.id) &&
      e.mealType == meal.mealType &&
      e.templateId == rawId)
      .toList();
  for (final e in created) {
    final k = foodKey(e.productName);
    final left = counts[k] ?? 0;
    if (left > 0) {
      await p.removeEntry(e.id);
      counts[k] = left - 1;
    }
  }
}

Future<void> setMealGroupEaten({
  required NutritionProvider nutrition,
  required MealMeta meal,
  required DateTime date,
  required bool eaten,
  Map<String, Set<String>> exclusions = const {},
}) async {
  for (final m in meal.rawMeals) {
    final isEaten = m.isCompleted && m.note != 'Пропущено';
    if (eaten) {
      if (isEaten || m.note == 'Пропущено') continue;
      final before =
      nutrition.getEntriesForDate(date).map((e) => e.id).toSet();
      await nutrition.markMealAsCompleted(
        m.id,
        portions: (m.portions ?? 1.0).toDouble(),
        date: date,
      );
      await _removeExcludedFromNewEntries(
        nutrition,
        m,
        date,
        exclusionsForMeal(m, exclusions),
        before,
      );
    } else {
      if (!isEaten) continue;
      final rows = _entriesForPlanMeal(nutrition, m, date);
      for (final r in rows) {
        await nutrition.removeEntry(r.id);
      }
      await nutrition.unmarkMealAsCompleted(m.id);
    }
  }
}

// ═══════════════ ФОРМАТТЕРЫ МЕТОК ТРЕНИРОВКИ ═══════════════
String fmtDecimal(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

String fmtMetric(String key, double v) {
  switch (key) {
    case 'kg':
      return v >= 1000 ? '${fmtDecimal(v / 1000, 1)} т' : '${v.round()} кг';
    case 'km':
      return '${fmtDecimal(v, 1)} км';
    case 'sec':
      return '${(v / 60).round()} мин';
    case 'rounds':
      return '${v.round()} раунд.';
    case 'punches':
      return '${v.round()} удар.';
    case 'kcal':
      return '${v.round()} ккал';
    case 'reps':
      return '${v.round()} повт.';
    default:
      return '${v.round()} $key';
  }
}

String metricTitleRu(String key) {
  switch (key) {
    case 'kg':
      return 'ОБЪЁМ';
    case 'km':
      return 'ДИСТАНЦИЯ';
    case 'sec':
      return 'ВРЕМЯ';
    case 'rounds':
      return 'РАУНДЫ';
    case 'punches':
      return 'УДАРЫ';
    case 'kcal':
      return 'КАЛОРИИ';
    case 'reps':
      return 'ПОВТОРЫ';
    default:
      return 'ИТОГ';
  }
}

const List<String> _metricOrder = [
  'kg',
  'km',
  'rounds',
  'sec',
  'punches',
  'kcal',
  'reps',
];

({String key, double value})? primaryMetricEntry(Map<String, double> metrics) {
  for (final k in _metricOrder) {
    final v = metrics[k];
    if (v != null && v > 0) return (key: k, value: v);
  }
  return null;
}

String? primaryMetricLabel(Map<String, double> metrics) {
  final e = primaryMetricEntry(metrics);
  return e == null ? null : fmtMetric(e.key, e.value);
}

String exerciseSetsLabel(WorkoutExercise we, ExerciseFormat format,
    {bool completedOnly = false}) {
  final sets = completedOnly
      ? we.sets
      .where((s) => s.status == SetStatus.completed && !s.isWarmup)
      .toList()
      : we.sets.where((s) => !s.isWarmup).toList();
  if (sets.isEmpty) return '—';
  switch (format) {
    case ExerciseFormat.setsReps:
      final maxReps =
      sets.map((s) => s.reps).fold<int>(0, (a, b) => a > b ? a : b);
      final maxW =
      sets.map((s) => s.weight).fold<double>(0, (a, b) => a > b ? a : b);
      return '${sets.length}×$maxReps'
          '${maxW > 0 ? ' · ${fmtDecimal(maxW, maxW % 1 == 0 ? 0 : 1)} кг' : ''}';
    case ExerciseFormat.timedSets:
    case ExerciseFormat.freeform:
      final dur =
      sets.map((s) => s.duration ?? 0).fold<int>(0, (a, b) => a > b ? a : b);
      return '${sets.length}×$durс';
    case ExerciseFormat.intervals:
    case ExerciseFormat.continuous:
      final dist = sets.fold<double>(0, (a, s) => a + (s.distance ?? 0));
      if (dist > 0) return '${fmtDecimal(dist, 1)} км';
      final dur = sets.fold<int>(0, (a, s) => a + (s.duration ?? 0));
      return '${(dur / 60).round()} мин';
    case ExerciseFormat.rounds:
      final r = sets.fold<int>(0, (a, s) => a + (s.rounds ?? 0));
      return '$r раунд.';
    case ExerciseFormat.hold:
      final h = sets
          .map((s) => s.holdSeconds ?? 0)
          .fold<int>(0, (a, b) => a > b ? a : b);
      return 'до $hс';
  }
}

// ═══════════════ МОДЕЛИ МЕТЫ ═══════════════
class MealDishMeta {
  final String mealId;
  final String name;
  final String emoji;
  final String? imageUrl;
  final bool isProduct;
  final String portionLabel;
  final double kcal;
  final double protein;
  final double fat;
  final double carbs;
  final int excludedCount;
  final bool isEaten;
  final bool isSkipped;
  const MealDishMeta({
    required this.mealId,
    required this.name,
    required this.emoji,
    required this.isProduct,
    required this.portionLabel,
    required this.kcal,
    required this.protein,
    required this.fat,
    required this.carbs,
    required this.excludedCount,
    required this.isEaten,
    required this.isSkipped,
    this.imageUrl,
  });
}

class MealMeta {
  final MealType mealType;
  final List<MealDishMeta> dishes;
  final List<PlanMeal> rawMeals;
  final double totalKcal;
  final double totalProtein;
  final double totalFat;
  final double totalCarbs;
  final bool allEaten;
  final String? coverPath;
  final String? programName;
  const MealMeta({
    required this.mealType,
    required this.dishes,
    required this.rawMeals,
    required this.totalKcal,
    required this.totalProtein,
    required this.totalFat,
    required this.totalCarbs,
    required this.allEaten,
    this.coverPath,
    this.programName,
  });

  bool get hasMultiple => dishes.length > 1;
}

class ExercisePreview {
  final String exerciseId;
  final String name;
  final String? imageUrl;
  final String emoji;
  final String setsLabel;
  final String muscleLabel;
  final String? metricLabel;
  final int setsCount;
  const ExercisePreview({
    required this.exerciseId,
    required this.name,
    required this.imageUrl,
    required this.emoji,
    required this.setsLabel,
    required this.muscleLabel,
    required this.metricLabel,
    required this.setsCount,
  });
}

class WorkoutMeta {
  final String? programId;
  final String programName;
  final String emoji;
  final Color accent;
  final String? coverPath;
  final int durationMin;
  final int totalSets;
  final Map<String, double> metrics;
  final List<ExercisePreview> exercises;
  final bool isPlanned;
  final bool isSkipped;
  final bool isDone;
  final double? avgRpe;
  const WorkoutMeta({
    required this.programId,
    required this.programName,
    required this.emoji,
    required this.accent,
    required this.coverPath,
    required this.durationMin,
    required this.totalSets,
    required this.metrics,
    required this.exercises,
    required this.isPlanned,
    required this.isSkipped,
    required this.isDone,
    this.avgRpe,
  });

  int get exerciseCount => exercises.length;

  /// Обложка программы, а если её нет — фото первого упражнения.
  String? get coverOrFirstImage {
    final c = coverPath;
    if (c != null && c.isNotEmpty) return c;
    for (final e in exercises) {
      final p = e.imageUrl;
      if (p != null && p.isNotEmpty) return p;
    }
    return null;
  }
}

enum SegmentMetaKind { meal, workout, other }

class SegmentMeta {
  final SegmentMetaKind kind;
  final MealMeta? meal;
  final WorkoutMeta? workout;
  final String? coverPath;
  final String? titleOverride;
  final String? subtitleExtra;
  const SegmentMeta({
    required this.kind,
    this.meal,
    this.workout,
    this.coverPath,
    this.titleOverride,
    this.subtitleExtra,
  });
}

// ═══════════════ РЕЗОЛВЕР ═══════════════
bool _isWorkoutSegment(DaySegment s) {
  final n = s.type.name.toLowerCase();
  return n.contains('workout') ||
      n.contains('exercise') ||
      n.contains('sport') ||
      n.contains('gym') ||
      n.contains('run') ||
      n.contains('training');
}

bool _isMealSegment(DaySegment s) {
  final n = s.type.name.toLowerCase();
  return n.contains('meal') ||
      n.contains('food') ||
      n.contains('eat') ||
      n.contains('breakfast') ||
      n.contains('lunch') ||
      n.contains('dinner') ||
      n.contains('snack');
}

MealType? _inferMealType(DaySegment s, PlanMeal? linked) {
  if (linked != null) return linked.mealType;
  final hay = '${s.type.name} ${s.title ?? ''}'.toLowerCase();
  for (final t in MealType.values) {
    if (hay.contains(t.name.toLowerCase()) ||
        hay.contains(t.displayName.toLowerCase())) {
      return t;
    }
  }
  if (hay.contains('завтрак')) return MealType.breakfast;
  if (hay.contains('обед')) return MealType.lunch;
  if (hay.contains('ужин')) return MealType.dinner;
  return null;
}

MealMeta? _resolveMealMeta({
  required DayFeedProvider feed,
  required DaySegment s,
  required NutritionProvider nutrition,
  required Map<String, Set<String>> exclusions,
  PlanMeal? linked,
}) {
  final type = _inferMealType(s, linked);
  if (type == null) return null;
  final meals = nutrition
      .getMealsForDay(feed.selectedDate)
      .where((m) => m.mealType == type && (m.templateId ?? '').isNotEmpty)
      .toList();
  if (meals.isEmpty) return null;

  final dishes = <MealDishMeta>[];
  var tk = 0.0, tp = 0.0, tf = 0.0, tc = 0.0;
  for (final m in meals) {
    final rawId = m.templateId!;
    final isProduct = rawId.startsWith('PROD:');
    final cleanId = isProduct ? rawId.replaceFirst('PROD:', '') : rawId;
    final product = isProduct
        ? nutrition.products.where((x) => x.id == cleanId).firstOrNull
        : null;
    final template = !isProduct
        ? nutrition.templates.where((x) => x.id == cleanId).firstOrNull
        : null;
    final name = product?.name ?? template?.name ?? 'Неизвестное блюдо';
    final exc = exclusionsForMeal(m, exclusions);
    final portions = (m.portions ?? 1.0).toDouble();
    final kcal = mealKcal(nutrition, m, exc);
    final macros = mealMacros(nutrition, m, exc);
    tk += kcal;
    tp += macros.p;
    tf += macros.f;
    tc += macros.c;
    dishes.add(MealDishMeta(
      mealId: m.id,
      name: name,
      emoji: isProduct ? (product?.categoryEmoji ?? '🍎') : dishEmoji(name),
      imageUrl: product?.imageUrl,
      isProduct: isProduct,
      portionLabel: isProduct
          ? '${(portions * 100).round()} г'
          : '${portions.toStringAsFixed(portions % 1 == 0 ? 0 : 1)} порц.',
      kcal: kcal,
      protein: macros.p,
      fat: macros.f,
      carbs: macros.c,
      excludedCount: exc.length,
      isEaten: m.isCompleted && m.note != 'Пропущено',
      isSkipped: m.note == 'Пропущено',
    ));
  }

  final program = nutrition.activeProgram;
  return MealMeta(
    mealType: type,
    dishes: dishes,
    rawMeals: meals,
    totalKcal: tk,
    totalProtein: tp,
    totalFat: tf,
    totalCarbs: tc,
    allEaten: meals.isNotEmpty &&
        meals.every((m) => m.isCompleted || m.note == 'Пропущено'),
    coverPath: program?.backgroundImage,
    programName: program?.name,
  );
}

ExercisePreview _previewOf(
    FitnessProvider fitness,
    WorkoutExercise we, {
      required bool completedOnly,
    }) {
  final ex =
      fitness.exercises.where((e) => e.id == we.exerciseId).firstOrNull;
  final format = FitnessHelpers.resolveFormat(we, ex);
  final perExercise = FitnessHelpers.calculateTotalByMetric(
    [we],
    findExercise: (_) => ex ?? Exercise(id: '', name: ''),
  );
  final sets = completedOnly
      ? we.sets
      .where((s) => s.status == SetStatus.completed && !s.isWarmup)
      .length
      : we.sets.where((s) => !s.isWarmup).length;
  final muscles = ex?.muscleGroups ?? const <MuscleGroup>[];
  return ExercisePreview(
    exerciseId: we.exerciseId,
    name: ex?.name ?? 'Упражнение',
    imageUrl: ex?.imageUrl,
    emoji: ex?.exerciseType.emoji ?? '🏋️',
    setsLabel: exerciseSetsLabel(we, format, completedOnly: completedOnly),
    muscleLabel: muscles.isEmpty
        ? format.shortName
        : muscles.map((m) => m.displayName).join(' · '),
    metricLabel: primaryMetricLabel(perExercise),
    setsCount: sets,
  );
}

WorkoutMeta? _resolveWorkoutMeta({
  required DayFeedProvider feed,
  required DaySegment s,
  required FitnessProvider fitness,
}) {
  final logs = fitness.getLogsForDate(feed.selectedDate);
  final title = (s.title ?? '').toLowerCase();

  WorkoutLog? log;
  for (final l in logs) {
    final prog =
        fitness.programs.where((p) => p.id == l.programId).firstOrNull;
    if (prog != null &&
        prog.name.isNotEmpty &&
        title.contains(prog.name.toLowerCase())) {
      log = l;
      break;
    }
  }
  if (log == null) {
    final st = s.effectiveStartMin;
    final en = s.effectiveEndMin;
    if (st != null && en != null) {
      var bestOverlap = 0;
      for (final l in logs) {
        final ls = l.startTime;
        final le = l.endTime;
        if (ls == null) continue;
        final a = ls.hour * 60 + ls.minute;
        final b = le != null ? le.hour * 60 + le.minute : a + 60;
        final ov = (en < b ? en : b) - (st > a ? st : a);
        if (ov > bestOverlap) {
          bestOverlap = ov;
          log = l;
        }
      }
    }
  }
  log ??= logs.length == 1 ? logs.first : null;

  if (log != null) {
    final program =
        fitness.programs.where((p) => p.id == log!.programId).firstOrNull;
    final done = log.status == WorkoutDayStatus.completed;
    final exercises = <ExercisePreview>[];
    var totalSets = 0;
    for (final we in log.exercisesLog) {
      final p = _previewOf(fitness, we, completedOnly: done);
      exercises.add(p);
      totalSets += p.setsCount;
    }
    final metrics = log.totalByMetric ??
        (log.totalVolume != null && log.totalVolume! > 0
            ? {'kg': log.totalVolume!}
            : <String, double>{});
    final dur = (log.startTime != null && log.endTime != null)
        ? log.endTime!.difference(log.startTime!).inMinutes
        : ((s.effectiveEndMin ?? 0) - (s.effectiveStartMin ?? 0));
    return WorkoutMeta(
      programId: log.programId ?? program?.id,
      programName: program?.name ?? (s.title ?? 'Тренировка'),
      emoji: program?.emoji ?? '🏋️',
      accent: program != null
          ? Color(program.accentColorValue)
          : DayMetaPalette.sage,
      coverPath: program?.backgroundImage,
      durationMin: dur > 0 ? dur : 0,
      totalSets: totalSets,
      metrics: metrics,
      exercises: exercises,
      isPlanned: false,
      isSkipped: log.status == WorkoutDayStatus.skipped,
      isDone: done,
      avgRpe: log.avgRpe,
    );
  }

  final session = fitness.activeSession;
  if (session != null && feed.isTodaySelected) {
    final program = fitness.programs
        .where((p) => p.id == session.programId)
        .firstOrNull;
    if (program != null &&
        session.currentDayIndex >= 0 &&
        session.currentDayIndex < program.days.length) {
      final day = program.days[session.currentDayIndex];
      if (!day.isRestDay && day.exercises.isNotEmpty) {
        final exercises = <ExercisePreview>[];
        var totalSets = 0;
        for (final we in day.exercises) {
          final p = _previewOf(fitness, we, completedOnly: false);
          exercises.add(p);
          totalSets += p.setsCount;
        }
        return WorkoutMeta(
          programId: program.id,
          programName: program.name,
          emoji: program.emoji,
          accent: Color(program.accentColorValue),
          coverPath: program.backgroundImage,
          durationMin: program.sessionDurationMinutes,
          totalSets: totalSets,
          metrics: const {},
          exercises: exercises,
          isPlanned: true,
          isSkipped: false,
          isDone: false,
        );
      }
    }
  }
  return null;
}

SegmentMeta? resolveSegmentMeta({
  required DayFeedProvider feed,
  required DaySegment segment,
  NutritionProvider? nutrition,
  FitnessProvider? fitness,
  Map<String, Set<String>> exclusions = const {},
}) {
  if (_isWorkoutSegment(segment) && fitness != null) {
    final w = _resolveWorkoutMeta(feed: feed, s: segment, fitness: fitness);
    if (w != null) {
      return SegmentMeta(
        kind: SegmentMetaKind.workout,
        workout: w,
        coverPath: w.coverOrFirstImage,
        titleOverride: w.programName,
        subtitleExtra:
        primaryMetricLabel(w.metrics) ?? '${w.exerciseCount} упр.',
      );
    }
  }
  if (_isMealSegment(segment) && nutrition != null) {
    final meal = _resolveMealMeta(
      feed: feed,
      s: segment,
      nutrition: nutrition,
      exclusions: exclusions,
      linked: feed.planMealFor(segment),
    );
    if (meal != null) {
      final title = meal.dishes.length == 1
          ? meal.dishes.first.name
          : meal.mealType.displayName;
      return SegmentMeta(
        kind: SegmentMetaKind.meal,
        meal: meal,
        coverPath: meal.coverPath,
        titleOverride: title,
        subtitleExtra: '${meal.totalKcal.round()} ккал',
      );
    }
  }
  return null;
}

// ═══════════════ УНИВЕРСАЛЬНАЯ КАРТИНКА ═══════════════
class DayMetaImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? memCacheWidth;
  final Widget fallback;
  const DayMetaImage({
    super.key,
    required this.path,
    required this.fallback,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.memCacheWidth,
  });

  @override
  Widget build(BuildContext context) {
    final p = path;
    if (p == null || p.isEmpty) return fallback;
    if (p.startsWith('assets/')) {
      return Image.asset(
        p,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: memCacheWidth,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    if (p.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: p,
        fit: fit,
        width: width,
        height: height,
        memCacheWidth: memCacheWidth,
        placeholder: (_, __) => fallback,
        errorWidget: (_, __, ___) => fallback,
      );
    }
    return Image.file(
      File(p),
      fit: fit,
      width: width,
      height: height,
      cacheWidth: memCacheWidth,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}
// Аналитика Ленты дня: скор дня, недельный отчёт, энерго-карта, корреляции.
import 'dart:math' as math;

import '../../fitness/models/enums.dart';
import '../../fitness/providers/fitness_provider.dart';
import '../../fitness/providers/pedometer_provider.dart';
import '../../nutrition/models/nutrition_models.dart';
import '../../nutrition/providers/nutrition_provider.dart';
import '../database/day_feed_database.dart';
import '../models/day_feed_models.dart';

class DayScore {
  final DateTime date;
  final String dayKey;
  final int score; // 0..100
  final int xp;
  final int segmentsDone;
  final int segmentsTotal;
  final double adherence;
  final int steps;
  final double kcal;
  final double sleepHours;
  final bool wakeOnTime;
  final bool hasWorkout;

  const DayScore({
    required this.date,
    required this.dayKey,
    required this.score,
    required this.xp,
    required this.segmentsDone,
    required this.segmentsTotal,
    required this.adherence,
    required this.steps,
    required this.kcal,
    required this.sleepHours,
    required this.wakeOnTime,
    required this.hasWorkout,
  });

  bool get isActive => segmentsTotal > 0 || steps > 0;
}

class EnergyEntry {
  final SegmentType type;
  final double avgRating; // -2..+2
  final int count;
  const EnergyEntry({
    required this.type,
    required this.avgRating,
    required this.count,
  });
}

class Correlation {
  final String title;
  final String detail;
  final double delta;
  final bool positive;
  final int sampleA;
  final int sampleB;
  const Correlation({
    required this.title,
    required this.detail,
    required this.delta,
    required this.positive,
    required this.sampleA,
    required this.sampleB,
  });
}

class WeekReport {
  final List<DayScore> days; // 7, пн..вс
  final int avgScore;
  final int totalXp;
  final int activeDays;
  final DayScore? best;
  final List<Correlation> correlations;
  const WeekReport({
    required this.days,
    required this.avgScore,
    required this.totalXp,
    required this.activeDays,
    required this.best,
    required this.correlations,
  });
}

class AnalyticsData {
  final WeekReport week;
  final List<EnergyEntry> energy;
  const AnalyticsData({required this.week, required this.energy});
}

class DayAnalytics {
  static final DayFeedDatabase _db = DayFeedDatabase();

  static Future<AnalyticsData> load({
    required DateTime weekStart,
    NutritionProvider? nutrition,
    FitnessProvider? fitness,
    PedometerProvider? pedometer,
  }) async {
    final days = <DayScore>[];
    for (var i = 0; i < 7; i++) {
      final date = DateTime(weekStart.year, weekStart.month, weekStart.day + i);
      days.add(await _scoreFor(
        date: date,
        nutrition: nutrition,
        fitness: fitness,
        pedometer: pedometer,
      ));
    }

    final active = days.where((d) => d.isActive).toList();
    final avg = active.isEmpty
        ? 0
        : (active.fold<int>(0, (s, d) => s + d.score) / active.length).round();
    final totalXp = days.fold<int>(0, (s, d) => s + d.xp);
    DayScore? best;
    for (final d in active) {
      if (best == null || d.score > best.score) best = d;
    }

    final correlations = _correlations(days);
    final energy = await energyMap();

    return AnalyticsData(
      week: WeekReport(
        days: days,
        avgScore: avg,
        totalXp: totalXp,
        activeDays: active.length,
        best: best,
        correlations: correlations,
      ),
      energy: energy,
    );
  }

  static Future<DayScore> _scoreFor({
    required DateTime date,
    NutritionProvider? nutrition,
    FitnessProvider? fitness,
    PedometerProvider? pedometer,
  }) async {
    final key = dayKeyOf(date);
    final planRows =
    await _db.query('day_plans', where: 'dayKey = ?', whereArgs: [key], limit: 1);
    final plan = planRows.isEmpty ? null : DayPlan.fromMap(planRows.first);
    final segRows =
    await _db.query('day_segments', where: 'dayKey = ?', whereArgs: [key]);
    final segs = segRows.map(DaySegment.fromMap).toList();

    final done = segs.where((s) => s.isDone).length;
    final adherence = segs.isEmpty ? 0.0 : done / segs.length;

    // Шаги: сегодня — live, иначе архив.
    int steps;
    final todayKey = dayKeyOf(DateTime.now());
    if (key == todayKey && pedometer != null) {
      steps = pedometer.steps;
    } else {
      final hourly = await _db.query('day_steps_hourly',
          where: 'dayKey = ?', whereArgs: [key]);
      steps = hourly.fold<int>(
          0, (s, r) => s + ((r['steps'] as num?)?.toInt() ?? 0));
    }
    final stepGoal = pedometer?.goal ?? 10000;
    final stepRatio = stepGoal > 0 ? (steps / stepGoal).clamp(0.0, 1.0) : 0.0;

    // Питание.
    double kcal = 0;
    var mainMeals = 0;
    double kcalGoal = 2000;
    if (nutrition != null) {
      kcal = nutrition.getSummaryForDate(date).calories;
      kcalGoal = nutrition.getGoalsForDate(date).calories;
      final entries = nutrition.getEntriesForDate(date);
      final mains = <MealType>{};
      for (final e in entries) {
        if (e.mealType == MealType.breakfast ||
            e.mealType == MealType.lunch ||
            e.mealType == MealType.dinner) {
          mains.add(e.mealType);
        }
      }
      mainMeals = mains.length;
    }
    final mealRatio = (mainMeals / 3).clamp(0.0, 1.0);
    double kcalBand = 0;
    if (kcalGoal > 0 && kcal > 0) {
      final r = kcal / kcalGoal;
      if (r >= 0.8 && r <= 1.15) {
        kcalBand = 1;
      } else {
        final dev = r < 0.8 ? (0.8 - r) : (r - 1.15);
        kcalBand = (1 - dev * 2).clamp(0.0, 1.0);
      }
    }

    // Сон.
    final sleepStart = plan?.sleepActualMin ?? plan?.sleepPlannedMin ?? 1380;
    final wakeEnd = plan?.wakeActualMin ?? plan?.wakePlannedMin ?? 420;
    var sleepHours = ((wakeEnd + 1440) - sleepStart) / 60.0;
    if (sleepHours <= 0 || sleepHours > 14) sleepHours = 0;
    final sleepGoalH = (plan?.sleepGoalMin ?? 480) / 60.0;
    final sleepRatio =
    sleepGoalH > 0 ? (sleepHours / sleepGoalH).clamp(0.0, 1.0) : 0.0;

    final wakeOnTime = plan?.wakeActualMin != null &&
        plan?.wakePlannedMin != null &&
        (plan!.wakeActualMin! - plan.wakePlannedMin!).abs() <= 20;

    final hasWorkout = fitness != null &&
        fitness
            .getLogsForDate(date)
            .any((l) => l.status == WorkoutDayStatus.completed);

    final score = (30 * adherence +
        20 * stepRatio +
        15 * mealRatio +
        10 * kcalBand +
        15 * sleepRatio +
        10 * (wakeOnTime ? 1 : 0))
        .round()
        .clamp(0, 100);

    return DayScore(
      date: date,
      dayKey: key,
      score: score,
      xp: score,
      segmentsDone: done,
      segmentsTotal: segs.length,
      adherence: adherence,
      steps: steps,
      kcal: kcal,
      sleepHours: sleepHours,
      wakeOnTime: wakeOnTime,
      hasWorkout: hasWorkout,
    );
  }

  /// Энерго-карта: средние оценки сегментов по типам за 28 дней.
  static Future<List<EnergyEntry>> energyMap({int days = 28}) async {
    final from = DateTime.now().subtract(Duration(days: days - 1));
    final fromKey = dayKeyOf(from);
    final rows = await _db.query(
      'day_segments',
      where: 'rating IS NOT NULL AND dayKey >= ?',
      whereArgs: [fromKey],
    );
    final sums = <SegmentType, double>{};
    final counts = <SegmentType, int>{};
    for (final r in rows) {
      final s = DaySegment.fromMap(r);
      if (s.rating == null) continue;
      sums[s.type] = (sums[s.type] ?? 0) + s.rating!;
      counts[s.type] = (counts[s.type] ?? 0) + 1;
    }
    final out = <EnergyEntry>[];
    sums.forEach((type, sum) {
      final c = counts[type] ?? 1;
      out.add(EnergyEntry(type: type, avgRating: sum / c, count: c));
    });
    out.sort((a, b) => b.avgRating.compareTo(a.avgRating));
    return out;
  }

  static List<Correlation> _correlations(List<DayScore> days) {
    final out = <Correlation>[];

    // Тренировочные дни vs дни отдыха → скор.
    final w = days.where((d) => d.isActive && d.hasWorkout).toList();
    final r = days.where((d) => d.isActive && !d.hasWorkout).toList();
    if (w.length >= 3 && r.length >= 3) {
      final aw = w.fold<int>(0, (s, d) => s + d.score) / w.length;
      final ar = r.fold<int>(0, (s, d) => s + d.score) / r.length;
      final delta = aw - ar;
      out.add(Correlation(
        title: 'Тренировки и скор дня',
        detail: delta >= 0
            ? 'В дни с тренировкой скор выше на ${delta.abs().round()} п.'
            : 'В дни без тренировки скор выше на ${delta.abs().round()} п.',
        delta: delta,
        positive: delta >= 0,
        sampleA: w.length,
        sampleB: r.length,
      ));
    }

    // Ранний отбой (<=23:00) vs поздний → шаги следующего дня.
    final early = <int>[];
    final late = <int>[];
    for (var i = 0; i < days.length - 1; i++) {
      final d = days[i];
      if (!d.isActive) continue;
      final next = days[i + 1];
      // sleepHours>0 означает что сон зафиксирован; используем косвенно:
      // ранний = sleepHours >= 7.5, поздний = < 7.5
      if (d.sleepHours >= 7.5) {
        early.add(next.steps);
      } else if (d.sleepHours > 0) {
        late.add(next.steps);
      }
    }
    if (early.length >= 3 && late.length >= 3) {
      final ae = early.fold<int>(0, (s, v) => s + v) / early.length;
      final al = late.fold<int>(0, (s, v) => s + v) / late.length;
      final delta = ae - al;
      out.add(Correlation(
        title: 'Сон и шаги завтра',
        detail: delta >= 0
            ? 'После сна ≥7.5 ч на следующий день +${delta.abs().round()} шагов.'
            : 'После короткого сна шаги ниже на ${delta.abs().round()}.',
        delta: delta,
        positive: delta >= 0,
        sampleA: early.length,
        sampleB: late.length,
      ));
    }

    return out;
  }
}
// features/day_feed/services/day_coach.dart
// Rule-based коуч: живые подсказки по состоянию дня. Без ML, без гороскопов —
// каждое правило опирается на факт из данных пользователя.
import '../models/day_feed_models.dart';

enum InsightTone { info, success, warning, danger }

class DayInsight {
  final String id;
  final String title;
  final String message;
  final InsightTone tone;
  final int priority;
  final String? action; // 'water' | 'note' | null
  const DayInsight({
    required this.id,
    required this.title,
    required this.message,
    required this.tone,
    required this.priority,
    this.action,
  });
}

class DayCoachContext {
  final int nowMinutes;
  final bool isToday;
  final List<DaySegment> segments;
  final DayPlan? plan;
  final double battery;
  final double waterMl;
  final double waterGoal;
  final double kcalEaten;
  final int steps;
  final int stepGoal;
  final double adherence;
  final int doneCount;

  const DayCoachContext({
    required this.nowMinutes,
    required this.isToday,
    required this.segments,
    required this.plan,
    required this.battery,
    required this.waterMl,
    required this.waterGoal,
    required this.kcalEaten,
    required this.steps,
    required this.stepGoal,
    required this.adherence,
    required this.doneCount,
  });
}

class DayCoach {
  static List<DayInsight> evaluate(DayCoachContext c) {
    if (!c.isToday) return const [];
    final out = <DayInsight>[];
    final now = c.nowMinutes;

    bool hasWork = false;
    DaySegment? currentWork;
    for (final s in c.segments) {
      if (s.type != SegmentType.work || s.status == SegmentStatus.skipped) continue;
      hasWork = true;
      final st = s.effectiveStartMin;
      final en = s.effectiveEndMin;
      if (st != null && en != null && now >= st && now < en) currentWork = s;
    }

    bool mealBetween(int from, int to) => c.segments.any((s) {
      if (s.type != SegmentType.meal || s.status == SegmentStatus.skipped) {
        return false;
      }
      final st = s.effectiveStartMin;
      return st != null && st >= from && st < to;
    });

    // 1. Пропущенный обед в рабочий день
    if (hasWork && now >= 15 * 60 && !mealBetween(12 * 60, 16 * 60)) {
      out.add(const DayInsight(
        id: 'no_lunch',
        title: 'Обед пропущен',
        message: 'Рабочий день идёт, а обеда не было. Даже 20 минут еды вернут энергию.',
        tone: InsightTone.warning,
        priority: 90,
        action: 'note',
      ));
    }

    // 2. Долгая работа без перерыва
    if (currentWork != null) {
      final st = currentWork.effectiveStartMin!;
      final stretch = now - st;
      final hadPause = c.segments.any((s) {
        if (s.type != SegmentType.pause && s.type != SegmentType.rest) return false;
        final ps = s.effectiveStartMin;
        return ps != null && ps >= st && ps < now;
      });
      if (stretch >= 240 && !hadPause) {
        out.add(DayInsight(
          id: 'no_break',
          title: '${stretch ~/ 60} часа без перерыва',
          message: 'Встань, разомнись, выпей воды — 5 минут сейчас окупятся вечером.',
          tone: InsightTone.warning,
          priority: 85,
          action: 'water',
        ));
      }
    }

    // 3. Батарея на исходе, а впереди тренировка
    if (now >= 17 * 60 && c.battery < 0.28) {
      final workoutAhead = c.segments.any((s) {
        if (s.type != SegmentType.workout || s.status != SegmentStatus.planned) {
          return false;
        }
        final st = s.effectiveStartMin;
        return st != null && st > now;
      });
      out.add(DayInsight(
        id: 'low_battery',
        title: 'Батарея ${(c.battery * 100).round()}%',
        message: workoutAhead
            ? 'Резерв на исходе — тяжёлый зал сегодня лучше заменить прогулкой.'
            : 'Энергии мало. Вечер без нагрузки и ранний отбой восстановят лучше.',
        tone: c.battery < 0.14 ? InsightTone.danger : InsightTone.warning,
        priority: 80,
      ));
    }

    // 4. Вода отстаёт
    if (now >= 13 * 60 &&
        c.waterGoal > 0 &&
        c.waterMl < c.waterGoal * 0.5) {
      out.add(DayInsight(
        id: 'water',
        title: 'Воды меньше половины',
        message:
        '${(c.waterMl / 1000).toStringAsFixed(1)} из ${(c.waterGoal / 1000).toStringAsFixed(1)} л. Стакан сейчас — и день пойдёт легче.',
        tone: InsightTone.info,
        priority: 70,
        action: 'water',
      ));
    }

    // 5. Скоро отбой (от подъёма и цели сна)
    final wake = c.plan?.wakePlannedMin ?? 420;
    final goal = c.plan?.sleepGoalMin ?? 480;
    final bedtime = wake + 1440 - goal;
    if (now >= bedtime - 60 && now <= bedtime + 45) {
      final left = bedtime - now;
      out.add(DayInsight(
        id: 'bedtime',
        title: left > 0 ? 'Отбой через $left мин' : 'Пора спать',
        message:
        'Чтобы выспаться ${(goal / 60).toStringAsFixed(1)} ч до подъёма в ${_fmt(wake)}, экран лучше отложить.',
        tone: InsightTone.info,
        priority: left <= 0 ? 78 : 60,
      ));
    }

    // 6. Шаги отстают к вечеру
    if (now >= 18 * 60 && c.stepGoal > 0 && c.steps < c.stepGoal * 0.6) {
      final left = c.stepGoal - c.steps;
      out.add(DayInsight(
        id: 'steps',
        title: 'До цели $left шагов',
        message: 'Прогулка 25–30 минут после работы закроет дневную норму.',
        tone: InsightTone.info,
        priority: 55,
      ));
    }

    // 7. День идёт по плану
    if (c.doneCount >= 3 && c.adherence >= 0.8) {
      out.add(DayInsight(
        id: 'on_plan',
        title: 'День идёт по плану',
        message:
        '${(c.adherence * 100).round()}% отрезков закрыто вовремя. Такой ритм и даёт результат.',
        tone: InsightTone.success,
        priority: 40,
      ));
    }

    // 8. Завтрак пропущен
    if (hasWork && now >= 11 * 60 && !mealBetween(4 * 60, 11 * 60)) {
      out.add(const DayInsight(
        id: 'no_breakfast',
        title: 'Утро без еды',
        message: 'Завтрака не было — первый приём пищи лучше не откладывать до вечера.',
        tone: InsightTone.info,
        priority: 35,
      ));
    }

    out.sort((a, b) => b.priority.compareTo(a.priority));
    return out.take(3).toList();
  }

  static String _fmt(int min) {
    final m = min % 1440;
    return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
  }
}
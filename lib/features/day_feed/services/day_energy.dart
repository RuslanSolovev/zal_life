// features/day_feed/services/day_energy.dart
// Батарея дня: субъективный энергорезерв. MET × вес × часы для событий с MET,
// шаги — для движения без MET. Никогда оба источника сразу (без двойного счёта).
import '../models/day_feed_models.dart';

class EnergySlice {
  final String label;
  final String emoji;
  final double amount;
  final bool charge;
  const EnergySlice({
    required this.label,
    required this.emoji,
    required this.amount,
    required this.charge,
  });
}

class DayBattery {
  final double level;
  final double capacity;
  final double charge;
  final double drain;
  final double sleepHours;
  final List<EnergySlice> slices;

  const DayBattery({
    required this.level,
    required this.capacity,
    required this.charge,
    required this.drain,
    required this.sleepHours,
    required this.slices,
  });

  int get percent => (level * 100).round();
  bool get isLow => level < 0.28;
  bool get isCritical => level < 0.14;

  static const empty = DayBattery(
    level: 1,
    capacity: 1,
    charge: 0,
    drain: 0,
    sleepHours: 8,
    slices: [],
  );
}

class DayEnergy {
  static double resolveWeight({
    double? nutritionWeight,
    double? fitnessWeight,
    double? pedometerWeight,
  }) {
    for (final w in [nutritionWeight, fitnessWeight, pedometerWeight]) {
      if (w != null && w > 25 && w < 300) return w;
    }
    return 72;
  }

  static DayBattery compute({
    required List<DaySegment> segments,
    required DayPlan? plan,
    required double weightKg,
    required int uptoMinutes,
    required double kcalEaten,
    required int Function(int start, int end) stepsIn,
  }) {
    final w = weightKg.clamp(35.0, 200.0).toDouble();
    final capacity = (w * 28).clamp(1200.0, 6000.0).toDouble();

    final sleepStart = plan?.sleepActualMin ?? plan?.sleepPlannedMin ?? 1380;
    final wakeEnd = plan?.wakeActualMin ?? plan?.wakePlannedMin ?? 420;
    var sleepHours = ((wakeEnd + 1440) - sleepStart) / 60.0;
    if (sleepHours <= 0 || sleepHours > 14) sleepHours = 7.5;
    final sleepFactor = (sleepHours / 8.0).clamp(0.0, 1.15).toDouble();

    final reserve = capacity * (0.5 + 0.5 * sleepFactor);
    final food = kcalEaten * 0.35;

    double rest = 0, work = 0, training = 0, movement = 0;

    for (final s in segments) {
      if (s.status == SegmentStatus.skipped) continue;
      final st = s.effectiveStartMin;
      if (st == null || st >= uptoMinutes) continue;
      final en = (s.effectiveEndMin ?? st + 30).clamp(st, uptoMinutes).toInt();
      final minutes = en - st;
      if (minutes <= 0) continue;
      final hours = minutes / 60.0;

      if (s.type == SegmentType.rest || s.type == SegmentType.pause) {
        rest += minutes * 1.4;
        continue;
      }
      if (s.type == SegmentType.meal || s.type == SegmentType.sleep) continue;

      final met = s.met ?? (s.type == SegmentType.work ? 1.8 : null);
      double cost;
      if (met != null) {
        cost = met * w * hours * 0.35;
      } else {
        final steps = stepsIn(st, en);
        cost = steps * w * 0.0005 * 0.6;
        if (cost <= 0 && s.type == SegmentType.commute) {
          cost = 1.6 * w * hours * 0.35;
        }
      }

      switch (s.type) {
        case SegmentType.work:
          work += cost;
          break;
        case SegmentType.workout:
          training += cost;
          break;
        default:
          movement += cost;
      }
    }

    final awakeHours =
    ((uptoMinutes - wakeEnd) / 60.0).clamp(0.0, 24.0).toDouble();
    final base = awakeHours * w * 0.25;

    final charge = reserve + food + rest;
    final drain = work + training + movement + base;
    final level = ((charge - drain) / capacity).clamp(0.0, 1.0).toDouble();

    final slices = <EnergySlice>[
      EnergySlice(
          label: 'Сон ${sleepHours.toStringAsFixed(1)} ч',
          emoji: '🌙',
          amount: reserve,
          charge: true),
      if (food > 1)
        EnergySlice(
            label: 'Еда ${kcalEaten.round()} ккал',
            emoji: '🍽️',
            amount: food,
            charge: true),
      if (rest > 1)
        EnergySlice(
            label: 'Отдых ${rest ~/ 1.4} мин',
            emoji: '🛋️',
            amount: rest,
            charge: true),
      if (work > 1)
        EnergySlice(label: 'Работа', emoji: '💼', amount: work, charge: false),
      if (training > 1)
        EnergySlice(
            label: 'Тренировка', emoji: '💪', amount: training, charge: false),
      if (movement > 1)
        EnergySlice(
            label: 'Движение', emoji: '🚶', amount: movement, charge: false),
      if (base > 1)
        EnergySlice(
            label: 'Базовый обмен', emoji: '🫀', amount: base, charge: false),
    ];

    return DayBattery(
      level: level,
      capacity: capacity,
      charge: charge,
      drain: drain,
      sleepHours: sleepHours,
      slices: slices,
    );
  }
}
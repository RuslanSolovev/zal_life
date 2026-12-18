// 🎯 v18: ПЛАНЫ ДОСТИЖЕНИЯ ЦЕЛЕЙ.
// Чистая математика без UI: темп, траектория, статус, чекпоинты,
// прогноз 2.0 (МНК), офлайн-коуч, guardrails, what-if, replan, итоги недели.
// План хранится в extra['plan'] — без миграций БД (стиль v16).
import 'dart:math' as math;
import 'enums.dart';
import 'fitness_models.dart';

enum TargetPlanPeriod { week, month }
enum TargetPlanMode { deadline, custom }
enum TargetPlanStatus { noPlan, ahead, onTrack, behind, completed }
enum AdviceTone { info, success, warning, danger }

extension TargetPlanPeriodX on TargetPlanPeriod {
  String get label => this == TargetPlanPeriod.week ? 'в неделю' : 'в месяц';
  String get short => this == TargetPlanPeriod.week ? 'нед' : 'мес';
  double get days => this == TargetPlanPeriod.week ? 7.0 : 30.4375;
}

// ══════════════════════════════════════════════════════════════
// ПЛАН КАК РАСШИРЕНИЕ ЦЕЛИ (API как у обычных полей)
// ══════════════════════════════════════════════════════════════
extension TargetPlanX on FitnessTarget {
  Map<String, dynamic> get _planRaw {
    final raw = extra['plan'];
    return raw is Map ? raw.cast<String, dynamic>() : const {};
  }

  bool get hasPlan => planMode != null && (planPace ?? 0) > 0;
  double? get planPace => (_planRaw['pace'] as num?)?.toDouble();
  TargetPlanPeriod get planPeriod => TargetPlanPeriod.values.firstWhere(
        (p) => p.name == _planRaw['period'],
    orElse: () => TargetPlanPeriod.week,
  );
  TargetPlanMode? get planMode {
    final n = _planRaw['mode'] as String?;
    if (n == null) return null;
    for (final m in TargetPlanMode.values) {
      if (m.name == n) return m;
    }
    return null;
  }

  DateTime get planStartDate =>
      DateTime.tryParse(_planRaw['startDate'] as String? ?? '') ?? createdAt;
  double get planStartValue =>
      (_planRaw['startValue'] as num?)?.toDouble() ??
          (startValue > 0 ? startValue : currentValue);

  int get _dir => isAscending ? 1 : -1;
  double get planPacePerDay => (planPace ?? 0) / planPeriod.days;
  double get planPacePerWeek => planPacePerDay * 7;

  /// Идеальное значение на дату (клампится к цели, не уходит за неё).
  double plannedValueAt(DateTime date) {
    if (!hasPlan) return currentValue;
    final days =
        date.difference(planStartDate).inMicroseconds / Duration.microsecondsPerDay;
    if (days <= 0) return planStartValue;
    final v = planStartValue + _dir * planPacePerDay * days;
    return isAscending ? math.min(v, targetValue) : math.max(v, targetValue);
  }

  DateTime? get planFinishDate {
    if (!hasPlan) return null;
    final span = (targetValue - planStartValue).abs();
    if (span <= 0) return planStartDate;
    final days = (span / planPacePerDay).ceil();
    return planStartDate.add(Duration(days: days));
  }

  /// Плюс = опережаем, минус = отстаём (в единицах цели).
  double? get planDelta =>
      hasPlan ? _dir * (currentValue - plannedValueAt(DateTime.now())) : null;

  /// Коридор ±10% от размаха, но не меньше половины недельного темпа.
  double get planTolerance => math.max(
    (targetValue - planStartValue).abs() * 0.10,
    planPacePerWeek * 0.5,
  );

  TargetPlanStatus get planStatus {
    if (!hasPlan) return TargetPlanStatus.noPlan;
    if (isCompleted) return TargetPlanStatus.completed;
    final d = planDelta ?? 0;
    if (d > planTolerance) return TargetPlanStatus.ahead;
    if (d < -planTolerance) return TargetPlanStatus.behind;
    return TargetPlanStatus.onTrack;
  }

  double get weeksBehind {
    final d = planDelta ?? 0;
    if (d >= 0 || planPacePerWeek <= 0) return 0;
    return -d / planPacePerWeek;
  }

  /// Темп в неделю, необходимый чтобы успеть к дедлайну от текущего.
  double? get requiredPacePerWeek {
    if (deadline == null) return null;
    final days = math.max(deadline!.difference(DateTime.now()).inDays, 1);
    return remaining / days * 7;
  }

  bool? get planMeetsDeadline {
    if (deadline == null || !hasPlan) return null;
    final finish = FitnessPlan.simulateFinish(this, planPacePerWeek);
    if (finish == null) return null;
    return !finish.isAfter(deadline!);
  }

  List<Map<String, dynamic>> get planHistory {
    final raw = extra['planHistory'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
  }
}

// ══════════════════════════════════════════════════════════════
// КОНФИГ ДЛЯ UI (селектор темпа / лист плана)
// ══════════════════════════════════════════════════════════════
class PlanConfig {
  final bool enabled;
  final bool isValid;
  final TargetPlanMode mode;
  final TargetPlanPeriod period;
  final double pace; // завжди > 0, направление берётся из цели
  final double startValue;
  final DateTime? deadline;
  const PlanConfig({
    this.enabled = false,
    this.isValid = false,
    this.mode = TargetPlanMode.custom,
    this.period = TargetPlanPeriod.week,
    this.pace = 0,
    this.startValue = 0,
    this.deadline,
  });
}

class TargetMilestone {
  final double value;
  final DateTime date;
  final bool reached;
  const TargetMilestone(this.value, this.date, this.reached);
}

class WeeklyTargetSummary {
  final double actual; // улучшение за 7 дней (в единицах цели, + = хорошо)
  final double expected;
  double get ratio => expected > 0 ? actual / expected : 0;
  const WeeklyTargetSummary(this.actual, this.expected);
}

class TargetAdvice {
  final String icon;
  final String title;
  final String body;
  final AdviceTone tone;
  const TargetAdvice(this.icon, this.title, this.body, this.tone);
}

class Guardrail {
  final double min;
  final double max;
  final String label; // Комфортно / Агрессивно / Медленно
  final String hint;
  final AdviceTone tone;
  const Guardrail(this.min, this.max, this.label, this.hint, this.tone);
  String rangeText(String unit) =>
      max.isFinite ? '${FitnessPlan.f(min)}–${FitnessPlan.f(max)} $unit/нед' : 'без ограничений';
}

class ReplanOption {
  final String id; // push | shift | relax
  final String title;
  final String subtitle;
  final double? pace; // новый темп в неделю (null = прежний)
  final DateTime? deadline; // новый дедлайн (null = прежний)
  final AdviceTone tone;
  const ReplanOption({
    required this.id,
    required this.title,
    required this.subtitle,
    this.pace,
    this.deadline,
    required this.tone,
  });
}

// ══════════════════════════════════════════════════════════════
// МАТЕМАТИКА
// ══════════════════════════════════════════════════════════════
class FitnessPlan {
  FitnessPlan._();

  static String f(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  static Map<String, dynamic> planExtra({
    required double pace,
    required TargetPlanPeriod period,
    required TargetPlanMode mode,
    required double startValue,
    required DateTime startDate,
  }) =>
      {
        'pace': pace,
        'period': period.name,
        'mode': mode.name,
        'startValue': startValue,
        'startDate': startDate.toIso8601String(),
      };

  static double paceForDeadline({
    required double fromValue,
    required double targetValue,
    required DateTime deadline,
    required TargetPlanPeriod period,
  }) {
    final days = math.max(deadline.difference(DateTime.now()).inDays, 1);
    return (targetValue - fromValue).abs() / days * period.days;
  }

  static DateTime? simulateFinish(FitnessTarget t, double pacePerWeek) {
    if (pacePerWeek <= 0) return null;
    final rem = t.remaining;
    if (rem <= 0) return DateTime.now();
    return DateTime.now().add(Duration(days: (rem / pacePerWeek * 7).ceil()));
  }

  // ── ПРОГНОЗ 2.0: МНК по последним 10 записям ─────────────────
  static Map<String, dynamic> forecast(FitnessTarget t) {
    final base = {
      'days': null, 'date': null, 'speed': 0.0, 'isRealistic': false,
      'reason': '', 'entriesCount': t.entries.length, 'trendDays': 0,
      'weeklySpeed': 0.0, 'confidence': 'low', 'isPlateau': false,
      'plateauWeeks': 0, 'planDays': null, 'planDate': null,
      'requiredPerWeek': t.requiredPacePerWeek, 'meetsDeadline': null,
    };
    if (t.entries.length < 2) {
      return {...base, 'reason': 'Недостаточно данных (нужно минимум 2 записи)'};
    }
    final sorted = List<FitnessTargetEntry>.from(t.entries)
      ..sort((a, b) => a.date.compareTo(b.date));
    final recent = sorted.sublist(math.max(0, sorted.length - 10));
    final x0 = recent.first.date;
    final xs = recent
        .map((e) => e.date.difference(x0).inHours / 24.0)
        .toList();
    final ys = recent.map((e) => e.value).toList();
    final span = xs.last - xs.first;
    if (span <= 0.01) {
      return {...base, 'reason': 'Все записи за один день'};
    }
    final n = recent.length;
    final mx = xs.reduce((a, b) => a + b) / n;
    final my = ys.reduce((a, b) => a + b) / n;
    double sxx = 0, sxy = 0, syy = 0;
    for (int i = 0; i < n; i++) {
      final dx = xs[i] - mx, dy = ys[i] - my;
      sxx += dx * dx; sxy += dx * dy; syy += dy * dy;
    }
    if (sxx <= 1e-12) return {...base, 'reason': 'Все записи за один день'};
    final slope = sxy / sxx; // ед/день, со знаком
    final r2 = syy > 1e-12 ? (sxy * sxy) / (sxx * syy) : 0.0;
    final weekly = slope.abs() * 7;
    final rem = t.remaining;
    final plateauThreshold = math.max(rem * 0.01, 0.001);
    final isPlateau = span >= 14 && weekly <= plateauThreshold;
    final dirOk = t.isAscending ? slope > 1e-9 : slope < -1e-9;
    final confidence = (n >= 5 && span >= 21 && r2 >= 0.65)
        ? 'high'
        : (n >= 3 && span >= 10 && r2 >= 0.35)
        ? 'medium'
        : 'low';

    int? days;
    DateTime? date;
    if (dirOk && !isPlateau && rem > 0) {
      days = (rem / slope.abs()).ceil();
      date = DateTime.now().add(Duration(days: days));
    }
    final realistic = days != null && days > 0 && days < 1095;
    final reason = isPlateau
        ? 'Плато: темп почти нулевой уже ${(span / 7).floor()} нед.'
        : !dirOk
        ? 'Прогресс остановился или идёт в обратную сторону'
        : realistic
        ? 'По регрессии последних $n записей'
        : 'Прогноз слишком далёкий';

    int? planDays;
    DateTime? planDate;
    if (t.hasPlan && rem > 0) {
      planDays = (rem / t.planPacePerDay).ceil();
      planDate = DateTime.now().add(Duration(days: planDays));
    }
    final meets = (planDate != null && t.deadline != null)
        ? !planDate.isAfter(t.deadline!)
        : null;

    return {
      ...base,
      'days': days, 'date': date, 'speed': slope.abs(),
      'isRealistic': realistic, 'reason': reason,
      'trendDays': span.round(), 'weeklySpeed': weekly,
      'confidence': confidence, 'isPlateau': isPlateau,
      'plateauWeeks': (span / 7).floor(),
      'planDays': planDays, 'planDate': planDate, 'meetsDeadline': meets,
    };
  }

  // ── ЧЕКПОИНТЫ ────────────────────────────────────────────────
  static List<TargetMilestone> milestones(FitnessTarget t) {
    if (!t.hasPlan) return const [];
    final start = t.planStartValue;
    final span = (t.targetValue - start).abs();
    if (span <= 0) return const [];
    const ladder = [0.1, 0.2, 0.25, 0.5, 1, 2, 2.5, 5, 10, 20, 25, 50, 100, 200, 250, 500, 1000, 2000, 5000];
    double step = span / 5;
    for (final s in ladder) {
      if (s >= span / 8) { step = s.toDouble(); break; }
    }
    final dir = t.isAscending ? 1 : -1;
    final out = <TargetMilestone>[];
    double v = start + dir * step;
    while (dir * (t.targetValue - v) > 1e-9 && out.length < 7) {
      final days = ((v - start).abs() / t.planPacePerDay).ceil();
      out.add(TargetMilestone(
        v,
        t.planStartDate.add(Duration(days: days)),
        dir * (t.currentValue - v) >= -1e-9,
      ));
      v += dir * step;
    }
    final finish = t.planFinishDate ?? DateTime.now();
    out.add(TargetMilestone(t.targetValue, finish, t.isCompleted));
    return out;
  }

  // ── ИТОГИ НЕДЕЛИ ─────────────────────────────────────────────
  static WeeklyTargetSummary? weeklySummary(FitnessTarget t) {
    if (!t.hasPlan) return null;
    final now = DateTime.now();
    final weekAgo = now.subtract(const Duration(days: 7));
    final sorted = List<FitnessTargetEntry>.from(t.entries)
      ..sort((a, b) => a.date.compareTo(b.date));
    double baseline = t.planStartValue;
    for (final e in sorted) {
      if (!e.date.isAfter(weekAgo)) baseline = e.value;
    }
    if (sorted.isNotEmpty && sorted.first.date.isAfter(weekAgo)) {
      baseline = sorted.first.value;
    }
    final dir = t.isAscending ? 1 : -1;
    final actual = dir * (t.currentValue - baseline);
    return WeeklyTargetSummary(actual, t.planPacePerWeek);
  }

  // ── GUARDRAILS ───────────────────────────────────────────────
  static Guardrail guardrail(
      FitnessTargetType type,
      double pacePerWeek, {
        required bool ascending,
        double? bodyWeight,
        String? levelName,
        String unit = '',
      }) {
    // ⚠️ не называй эту переменную f — затенит статический метод f()
    final factor = levelName == 'beginner'
        ? 1.4
        : levelName == 'advanced'
        ? 0.5
        : 1.0;
    double min, max;
    switch (type) {
      case FitnessTargetType.strengthMax:
      case FitnessTargetType.strengthReps:
        min = 0.5 * factor; max = 2.5 * factor; break;
      case FitnessTargetType.bodyweightReps:
        min = 0.5 * factor; max = 2.0 * factor; break;
      case FitnessTargetType.holdTime:
        min = 3 * factor; max = 15 * factor; break;
      case FitnessTargetType.volume:
        min = 250 * factor; max = 1500 * factor; break;
      case FitnessTargetType.boxingRounds:
        min = 2 * factor; max = 8 * factor; break;
      case FitnessTargetType.cardioDistance:
        min = 0.3 * factor; max = 1.5 * factor; break;
      case FitnessTargetType.cardioTime:
      case FitnessTargetType.endurance:
        min = 30 * factor; max = 180 * factor; break;
      case FitnessTargetType.bodyWeight:
        final bw = bodyWeight ?? 80.0; // 80.0, не 80 — иначе num вместо double
        min = ascending ? bw * 0.001 : bw * 0.005;
        max = ascending ? bw * 0.0035 : bw * 0.01;
        break;
      case FitnessTargetType.bodyMeasurement:
        min = ascending ? 0.1 : 0.2; max = ascending ? 0.5 : 1.0; break;
      case FitnessTargetType.custom:
        return const Guardrail(0, double.infinity, 'Без ограничений',
            'Для своей цели темп оцениваешь ты сам', AdviceTone.info);
    }
    if (pacePerWeek <= 0) {
      return Guardrail(min, max, '—',
          'Ориентир: ${FitnessPlan.f(min)}–${FitnessPlan.f(max)} $unit/нед',
          AdviceTone.info);
    }
    if (pacePerWeek < min) {
      return Guardrail(min, max, 'Медленно',
          'Можно смелее: ориентир ${FitnessPlan.f(min)}–${FitnessPlan.f(max)} $unit/нед',
          AdviceTone.info);
    }
    if (pacePerWeek > max) {
      return Guardrail(min, max, 'Агрессивно',
          'Безопаснее ${FitnessPlan.f(min)}–${FitnessPlan.f(max)} $unit/нед — риск травм и отката',
          AdviceTone.warning);
    }
    return Guardrail(min, max, 'Комфортно',
        'В здоровом диапазоне ${FitnessPlan.f(min)}–${FitnessPlan.f(max)} $unit/нед',
        AdviceTone.success);
  }

  // ── ОФЛАЙН-КОУЧ ──────────────────────────────────────────────
  static List<TargetAdvice> advice(
      FitnessTarget t, {
        UserFitnessProfile? profile,
        Map<String, dynamic>? forecast,
      }) {
    final fc = forecast ?? FitnessPlan.forecast(t);
    final out = <TargetAdvice>[];
    final now = DateTime.now();
    final latest = t.latestEntry;
    final staleDays = latest == null ? 999 : now.difference(latest.date).inDays;
    final weekly = (fc['weeklySpeed'] as double?) ?? 0;
    final dirOk = t.isAscending;

    // 1. Свежесть данных
    if (staleDays >= 7) {
      out.add(TargetAdvice(
        'log',
        t.entries.isEmpty ? 'Журнал пока пуст' : 'Нет записей $staleDays дн.',
        'План и прогноз считаются по журналу. Запиши свежий результат — оценка станет точной.',
        AdviceTone.warning,
      ));
    }
    // 2. Слишком быстрое похудение
    if (t.type == FitnessTargetType.bodyWeight && !dirOk) {
      final bw = profile?.currentWeight ?? t.currentValue;
      if (bw > 0 && weekly > bw * 0.01) {
        out.add(TargetAdvice(
          'fast', 'Слишком быстрое снижение',
          '−${f(weekly)} кг/нед — больше 1% массы тела. Здоровый коридор ${f(bw * 0.005)}–${f(bw * 0.01)} кг/нед: сон, белок 1.6–2 г/кг, силовые сохранят мышцы.',
          AdviceTone.danger,
        ));
      }
    }
    // 3. Отставание от плана
    if (t.planStatus == TargetPlanStatus.behind) {
      final d = f((t.planDelta ?? 0).abs());
      String body;
      switch (t.type) {
        case FitnessTargetType.strengthMax:
        case FitnessTargetType.strengthReps:
        case FitnessTargetType.volume:
          final step = math.max(0.5, (t.planPacePerWeek * 0.25 * 2).round() / 2);
          body = 'Добавляй +${f(step)} кг к рабочему весу каждую неделю и один рабочий подход в конце тренировки.';
          break;
        case FitnessTargetType.bodyweightReps:
          body = '+1 повторение в первом подходе каждую тренировку, в конце — негативные (опускание 3–5 сек).';
          break;
        case FitnessTargetType.cardioDistance:
        case FitnessTargetType.cardioTime:
        case FitnessTargetType.endurance:
          body = 'Наращивай недельный объём на +10%, не скорость. Одна длинная сессия в неделю решает.';
          break;
        case FitnessTargetType.bodyWeight:
          body = dirOk
              ? 'Для набора нужен профицит +300–400 ккал/день и белок в каждом приёме пищи.'
              : 'Проверь дефицит: −300–400 ккал/день и +2000 шагов ежедневно дают стабильный минус.';
          break;
        default:
          body = 'Разбей неделю на 2–3 микрошага и записывай каждый — маленькие победы двигают большие цели.';
      }
      out.add(TargetAdvice('behind', 'Отставание −$d ${t.unit}', body, AdviceTone.warning));
    }
    // 4. Плато
    if (fc['isPlateau'] == true) {
      out.add(TargetAdvice(
        'plateau', 'Плато ${fc['plateauWeeks']} нед.',
        t.type == FitnessTargetType.strengthMax || t.type == FitnessTargetType.strengthReps
            ? 'Сделай разгрузочную неделю (−10–15% веса), затем вернись с новым диапазоном повторений.'
            : 'Смени стимул: другой формат сессии, интенсивность или время дня. Тело адаптировалось.',
        AdviceTone.info,
      ));
    }
    // 5. Дедлайн под угрозой
    if (t.planMeetsDeadline == false) {
      final req = t.requiredPacePerWeek;
      out.add(TargetAdvice(
        'deadline', 'План не успевает к дедлайну',
        req != null
            ? 'Нужно +${f(req)} ${t.unit}/нед вместо текущих +${f(t.planPacePerWeek)}. Пересмотри план или срок.'
            : 'Ускорь темп или сдвинь срок.',
        AdviceTone.warning,
      ));
    }
    // 6. Опережение / в графике
    if (t.planStatus == TargetPlanStatus.ahead) {
      out.add(TargetAdvice('ahead', 'Опережение +${f(t.planDelta ?? 0)} ${t.unit}',
          'Не разгоняйся дальше: закрепись на текущих нагрузках 1–2 недели. Связки догоняют мышцы медленнее.',
          AdviceTone.success));
    } else if (t.planStatus == TargetPlanStatus.onTrack) {
      out.add(TargetAdvice('ontrack', 'Точно по графику',
          'Отклонение в пределах коридора ±${f(t.planTolerance)} ${t.unit}. Ничего не меняй — система работает.',
          AdviceTone.success));
    }
    if (!t.hasPlan && out.length < 2) {
      out.add(TargetAdvice('plan', 'Задай темп достижения',
          'План превращает цель в маршрут: график, статус «укладываюсь ли» и прогноз по двум сценариям.',
          AdviceTone.info));
    }
    if (out.isEmpty) {
      out.add(TargetAdvice('ontrack', 'Всё спокойно',
          'Продолжай в том же духе и записывай результаты.', AdviceTone.success));
    }
    return out.take(2).toList();
  }

  // ── REPLAN ───────────────────────────────────────────────────
  static List<ReplanOption> replanOptions(
      FitnessTarget t, {
        UserFitnessProfile? profile,
        Map<String, dynamic>? forecast,
      }) {
    if (!t.hasPlan) return const [];
    final fc = forecast ?? FitnessPlan.forecast(t);
    final out = <ReplanOption>[];
    final req = t.requiredPacePerWeek;
    final pushPace = req ?? t.planPacePerWeek * 1.25;
    final pushFinish = simulateFinish(t, pushPace);
    out.add(ReplanOption(
      id: 'push',
      title: 'Поднажать',
      subtitle: 'Темп +${f(pushPace)} ${t.unit}/нед → финиш ${_d(pushFinish)}',
      pace: pushPace,
      tone: AdviceTone.success,
    ));
    final shiftDate = simulateFinish(t, t.planPacePerWeek);
    if (shiftDate != null) {
      out.add(ReplanOption(
        id: 'shift',
        title: 'Сдвинуть срок',
        subtitle: 'Темп прежний +${f(t.planPacePerWeek)}/нед → дедлайн ${_d(shiftDate)}',
        deadline: shiftDate,
        tone: AdviceTone.info,
      ));
    }
    final actual = (fc['weeklySpeed'] as double?) ?? 0;
    final g = guardrail(t.type, 0,
        ascending: t.isAscending,
        bodyWeight: profile?.currentWeight,
        levelName: profile?.level.name);
    final relaxPace = math.max(actual > 0 ? actual : t.planPacePerWeek * 0.6, g.min * 0.5);
    final relaxFinish = simulateFinish(t, relaxPace);
    out.add(ReplanOption(
      id: 'relax',
      title: 'Смягчить темп',
      subtitle: 'По факту +${f(relaxPace)} ${t.unit}/нед → финиш ${_d(relaxFinish)}',
      pace: relaxPace,
      deadline: relaxFinish,
      tone: AdviceTone.warning,
    ));
    return out;
  }

  static String _d(DateTime? d) {
    if (d == null) return '—';
    const m = ['янв','фев','мар','апр','мая','июн','июл','авг','сен','окт','ноя','дек'];
    return '${d.day} ${m[d.month - 1]}';
  }
}
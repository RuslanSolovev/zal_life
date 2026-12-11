// features/onboarding/models/onboarding_draft.dart
// Черновик онбординга: всё, что пользователь настроил в пошаговом флоу.
// Мутируемая модель + JSON для автосохранения в prefs.
// В провайдеры/БД черновик.commit выполняет services/onboarding_commit.dart.
import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/models/day_template.dart';
import '../../nutrition/models/nutrition_models.dart';

enum OnboardingGender { male, female }

enum OnboardingGoal { cut, maintain, bulk }

extension OnboardingGoalMeta on OnboardingGoal {
  String get title {
    switch (this) {
      case OnboardingGoal.cut:
        return 'Сушка';
      case OnboardingGoal.maintain:
        return 'Поддержание';
      case OnboardingGoal.bulk:
        return 'Набор';
    }
  }

  String get emoji {
    switch (this) {
      case OnboardingGoal.cut:
        return '🔥';
      case OnboardingGoal.maintain:
        return '⚖️';
      case OnboardingGoal.bulk:
        return '💪';
    }
  }

  double get kcalMultiplier {
    switch (this) {
      case OnboardingGoal.cut:
        return 0.85;
      case OnboardingGoal.maintain:
        return 1.0;
      case OnboardingGoal.bulk:
        return 1.10;
    }
  }
}

class CommuteLegDraft {
  CommuteMode mode;
  int minutes;

  CommuteLegDraft({this.mode = CommuteMode.walk, this.minutes = 15});

  Map<String, dynamic> toJson() => {'mode': mode.name, 'minutes': minutes};

  /// Преобразование в формат extra['legs'] для сегментов ленты.
  Map<String, dynamic> toSegmentLeg() => {
    'mode': mode.name,
    'minutes': minutes,
  };

  factory CommuteLegDraft.fromJson(Map<String, dynamic> j) => CommuteLegDraft(
    mode: CommuteMode.values.firstWhere(
          (m) => m.name == j['mode'],
      orElse: () => CommuteMode.walk,
    ),
    minutes: (j['minutes'] as num?)?.toInt() ?? 15,
  );
}

class OnboardingDraft {

  OnboardingDraft();

  // ── Глава 1 · ТЫ ──
  String name = '';
  String emoji = '💪';
  String? avatarPath;
  OnboardingGender? gender;
  int? age;
  double heightCm = 170;
  double weightKg = 75;
  OnboardingGoal goal = OnboardingGoal.maintain;
  int workoutsPerWeek = 3;
  int? kcalTarget; // null = считать автоматически

  // ── Глава 2 · РАБОТА ──
  String workPresetId = 'office';
  double workMet = 1.5;
  WorkSchedule schedule = WorkSchedule.standard52;
  bool useCustomSchedule = false;
  List<int> customWorkdays = [1, 2, 3, 4, 5];
  int workStartMin = 540;
  int workEndMin = 1080;
  List<CommuteLegDraft> commuteThere = [];
  List<CommuteLegDraft> commuteBack = [];
  bool mirrorCommute = true;

  // ── Глава 3 · РИТМ ──
  int wakeMin = 420;
  int sleepMin = 1380;
  int sleepGoalMin = 480;
  Map<MealType, int> mealAnchors = Map.of(defaultAnchors);
  int workoutAnchorMin = 1080;

  // ── Глава 3 · уведомления ──
  bool alarmEnabled = false;
  List<int> alarmWeekdays = [1, 2, 3, 4, 5];
  bool bedtimeReminderEnabled = false;

  // ── Глава 4 · финал ──
  String capsuleText = '';

  // ── Навигация флоу ──
  int stepIndex = 0;

  static const Map<MealType, int> defaultAnchors = {
    MealType.breakfast: 480,
    MealType.snack1: 660,
    MealType.lunch: 780,
    MealType.snack2: 960,
    MealType.dinner: 1140,
    MealType.other: 1200,
  };

  bool get hasName => name.trim().isNotEmpty;

  // ── Дорога ──
  int get commuteThereMinutes =>
      commuteThere.fold(0, (s, l) => s + l.minutes);

  List<CommuteLegDraft> get effectiveCommuteBack =>
      mirrorCommute ? commuteThere : commuteBack;

  int get commuteBackMinutes =>
      effectiveCommuteBack.fold(0, (s, l) => s + l.minutes);

  // ── Тело ──
  double get bmi {
    final hm = heightCm / 100;
    if (hm <= 0) return 0;
    return weightKg / (hm * hm);
  }

  String get bmiZone {
    final v = bmi;
    if (v <= 0) return '';
    if (v < 18.5) return 'ниже нормы';
    if (v < 25) return 'в пределах нормы';
    if (v < 30) return 'выше нормы';
    return 'значительно выше нормы';
  }

  /// Mifflin-St Jeor. Без пола/возраста — нейтральная поправка.
  int get bmr {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * (age ?? 30);
    switch (gender) {
      case OnboardingGender.male:
        return (base + 5).round();
      case OnboardingGender.female:
        return (base - 161).round();
      case null:
        return (base - 78).round();
    }
  }

  double get activityFactor {
    final f = 1.2 + workoutsPerWeek * 0.035 + (workMet - 1.5) * 0.05;
    return f.clamp(1.2, 1.9).toDouble();
  }

  int get suggestedKcal =>
      ((bmr * activityFactor * goal.kcalMultiplier) / 10).round() * 10;

  int get kcalGoal => kcalTarget ?? suggestedKcal;

  // ── График ──
  List<int> get workdays =>
      useCustomSchedule ? customWorkdays : schedule.workdays;

  // ── Сериализация ──
  Map<String, dynamic> toJson() => {
    'name': name,
    'emoji': emoji,
    'avatarPath': avatarPath,
    'gender': gender?.name,
    'age': age,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'goal': goal.name,
    'workoutsPerWeek': workoutsPerWeek,
    'kcalTarget': kcalTarget,
    'workPresetId': workPresetId,
    'workMet': workMet,
    'schedule': schedule.name,
    'useCustomSchedule': useCustomSchedule,
    'customWorkdays': customWorkdays,
    'workStartMin': workStartMin,
    'workEndMin': workEndMin,
    'commuteThere': commuteThere.map((l) => l.toJson()).toList(),
    'commuteBack': commuteBack.map((l) => l.toJson()).toList(),
    'mirrorCommute': mirrorCommute,
    'wakeMin': wakeMin,
    'sleepMin': sleepMin,
    'sleepGoalMin': sleepGoalMin,
    'mealAnchors': {
      for (final e in mealAnchors.entries) e.key.name: e.value,
    },
    'workoutAnchorMin': workoutAnchorMin,
    'alarmEnabled': alarmEnabled,
    'alarmWeekdays': alarmWeekdays,
    'bedtimeReminderEnabled': bedtimeReminderEnabled,
    'capsuleText': capsuleText,
    'stepIndex': stepIndex,
  };

  factory OnboardingDraft.fromJson(Map<String, dynamic> json) {
    final d = OnboardingDraft();
    d.name = (json['name'] as String?) ?? '';
    d.emoji = (json['emoji'] as String?) ?? '💪';
    d.avatarPath = json['avatarPath'] as String?;
    d.gender = OnboardingGender.values.firstWhere(
          (g) => g.name == json['gender'],
      orElse: () => OnboardingGender.male,
    );
    if (json['gender'] == null) d.gender = null;
    d.age = (json['age'] as num?)?.toInt();
    d.heightCm = (json['heightCm'] as num?)?.toDouble() ?? 170;
    d.weightKg = (json['weightKg'] as num?)?.toDouble() ?? 75;
    d.goal = OnboardingGoal.values.firstWhere(
          (g) => g.name == json['goal'],
      orElse: () => OnboardingGoal.maintain,
    );
    d.workoutsPerWeek =
        (json['workoutsPerWeek'] as num?)?.toInt().clamp(0, 7) ?? 3;
    d.kcalTarget = (json['kcalTarget'] as num?)?.toInt();
    d.workPresetId = (json['workPresetId'] as String?) ?? 'office';
    d.workMet = (json['workMet'] as num?)?.toDouble() ?? 1.5;
    d.schedule = WorkSchedule.values.firstWhere(
          (s) => s.name == json['schedule'],
      orElse: () => WorkSchedule.standard52,
    );
    d.useCustomSchedule = json['useCustomSchedule'] == true;
    d.customWorkdays = (json['customWorkdays'] as List?)
        ?.map((e) => (e as num).toInt())
        .toList() ??
        [1, 2, 3, 4, 5];
    d.workStartMin =
        (json['workStartMin'] as num?)?.toInt().clamp(0, 1795) ?? 540;
    d.workEndMin =
        (json['workEndMin'] as num?)?.toInt().clamp(0, 1795) ?? 1080;
    d.commuteThere = (json['commuteThere'] as List?)
        ?.whereType<Map<String, dynamic>>()
        .map(CommuteLegDraft.fromJson)
        .toList() ??
        [];
    d.commuteBack = (json['commuteBack'] as List?)
        ?.whereType<Map<String, dynamic>>()
        .map(CommuteLegDraft.fromJson)
        .toList() ??
        [];
    d.mirrorCommute = json['mirrorCommute'] != false;
    d.wakeMin = (json['wakeMin'] as num?)?.toInt().clamp(0, 1795) ?? 420;
    d.sleepMin = (json['sleepMin'] as num?)?.toInt().clamp(0, 1795) ?? 1380;
    d.sleepGoalMin =
        (json['sleepGoalMin'] as num?)?.toInt().clamp(360, 600) ?? 480;
    final raw = json['mealAnchors'];
    if (raw is Map) {
      for (final e in raw.entries) {
        final m = MealType.values.firstWhere(
              (t) => t.name == e.key,
          orElse: () => MealType.other,
        );
        final v = e.value;
        if (v is num) d.mealAnchors[m] = v.toInt().clamp(0, 1795);
      }
    }
    d.workoutAnchorMin =
        (json['workoutAnchorMin'] as num?)?.toInt().clamp(0, 1439) ?? 1080;
    d.alarmEnabled = json['alarmEnabled'] == true;
    d.alarmWeekdays = (json['alarmWeekdays'] as List?)
        ?.map((e) => (e as num).toInt())
        .toList() ??
        [1, 2, 3, 4, 5];
    d.bedtimeReminderEnabled = json['bedtimeReminderEnabled'] == true;
    d.capsuleText = (json['capsuleText'] as String?) ?? '';
    d.stepIndex = (json['stepIndex'] as num?)?.toInt() ?? 0;
    return d;
  }
}
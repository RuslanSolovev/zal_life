// Настройки Ленты дня: якорные времена приёмов пищи + тренировки.
// Единый источник правды для времени дня.
// Хранение в SharedPreferences, синхронный доступ после load().
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../nutrition/models/nutrition_models.dart';

class DaySettings extends ChangeNotifier {
  static final DaySettings instance = DaySettings._();
  DaySettings._();

  static const _prefix = 'day_meal_anchor_';
  static const _workoutKey = 'day_workout_anchor';
  static const _legacyHoursKey = 'zal_day_meal_hours_v1';

  static const Map<MealType, int> defaults = {
    MealType.breakfast: 480, // 08:00
    MealType.snack1: 660, // 11:00
    MealType.lunch: 780, // 13:00
    MealType.snack2: 960, // 16:00
    MealType.dinner: 1140, // 19:00
    MealType.other: 1200, // 20:00
  };

  static const int defaultWorkoutAnchor = 1080; // 18:00

  SharedPreferences? _prefs;
  final Map<MealType, int> _anchors = Map.of(defaults);
  int _workoutAnchor = defaultWorkoutAnchor;
  bool _loaded = false;

  bool get loaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    final p = _prefs ??= await SharedPreferences.getInstance();

    await _migrateLegacyHours(p);

    for (final m in MealType.values) {
      _anchors[m] = p.getInt('$_prefix${m.name}') ?? defaults[m]!;
    }
    _workoutAnchor =
        (p.getInt(_workoutKey) ?? defaultWorkoutAnchor).clamp(0, 1439).toInt();

    _loaded = true;
    notifyListeners();
  }

  int anchorFor(MealType m) => _anchors[m] ?? defaults[m]!;

  int get breakfastAnchor => anchorFor(MealType.breakfast);
  int get lunchAnchor => anchorFor(MealType.lunch);
  int get dinnerAnchor => anchorFor(MealType.dinner);

  int get workoutAnchor => _workoutAnchor;
  bool get isWorkoutDefault => _workoutAnchor == defaultWorkoutAnchor;

  bool isDefault(MealType m) => anchorFor(m) == defaults[m];

  Future<void> setAnchor(MealType m, int minutes) async {
    _anchors[m] = minutes;
    final p = _prefs ??= await SharedPreferences.getInstance();
    await p.setInt('$_prefix${m.name}', minutes);
    notifyListeners();
  }

  Future<void> setWorkoutAnchor(int minutes) async {
    _workoutAnchor = minutes.clamp(0, 1439).toInt();
    final p = _prefs ??= await SharedPreferences.getInstance();
    await p.setInt(_workoutKey, _workoutAnchor);
    notifyListeners();
  }

  Future<void> reset() async {
    final p = _prefs ??= await SharedPreferences.getInstance();
    for (final m in MealType.values) {
      _anchors[m] = defaults[m]!;
      await p.remove('$_prefix${m.name}');
    }
    _workoutAnchor = defaultWorkoutAnchor;
    await p.remove(_workoutKey);
    notifyListeners();
  }

  /// Разовая миграция со старого экранного ключа.
  /// Новые ключи НЕ перезаписываются. После успеха старый ключ удаляется.
  Future<void> _migrateLegacyHours(SharedPreferences p) async {
    final raw = p.getString(_legacyHoursKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;

      const mealMap = <String, MealType>{
        'breakfast': MealType.breakfast,
        'lunch': MealType.lunch,
        'dinner': MealType.dinner,
        'other': MealType.other,
        'snack': MealType.snack2,
      };

      for (final e in mealMap.entries) {
        final key = '$_prefix${e.value.name}';
        if (p.getInt(key) != null) continue;
        final v = decoded[e.key];
        if (v is num) {
          await p.setInt(key, v.toInt().clamp(0, 1795).toInt());
        }
      }

      if (p.getInt(_workoutKey) == null) {
        final v = decoded['workout'];
        if (v is num) {
          await p.setInt(_workoutKey, v.toInt().clamp(0, 1439).toInt());
        }
      }

      await p.remove(_legacyHoursKey);
    } catch (_) {
      // Битый JSON — игнорируем, старый ключ не трогаем.
    }
  }
}
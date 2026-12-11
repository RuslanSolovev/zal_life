// Настройки Ленты дня: якорные времена приёмов пищи.
// Хранение в SharedPreferences, синхронный доступ после load().
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../nutrition/models/nutrition_models.dart';

class DaySettings extends ChangeNotifier {
  static final DaySettings instance = DaySettings._();
  DaySettings._();

  static const _prefix = 'day_meal_anchor_';

  static const Map<MealType, int> defaults = {
    MealType.breakfast: 480, // 08:00
    MealType.snack1: 660, // 11:00
    MealType.lunch: 780, // 13:00
    MealType.snack2: 960, // 16:00
    MealType.dinner: 1140, // 19:00
    MealType.other: 1200, // 20:00
  };

  SharedPreferences? _prefs;
  final Map<MealType, int> _anchors = Map.of(defaults);
  bool _loaded = false;

  bool get loaded => _loaded;

  Future<void> load() async {
    if (_loaded) return;
    _prefs = await SharedPreferences.getInstance();
    for (final m in MealType.values) {
      _anchors[m] = _prefs!.getInt('$_prefix${m.name}') ?? defaults[m]!;
    }
    _loaded = true;
    notifyListeners();
  }

  int anchorFor(MealType m) => _anchors[m] ?? defaults[m]!;

  int get breakfastAnchor => anchorFor(MealType.breakfast);
  int get lunchAnchor => anchorFor(MealType.lunch);
  int get dinnerAnchor => anchorFor(MealType.dinner);

  bool isDefault(MealType m) => anchorFor(m) == defaults[m];

  Future<void> setAnchor(MealType m, int minutes) async {
    _anchors[m] = minutes;
    final p = _prefs ??= await SharedPreferences.getInstance();
    await p.setInt('$_prefix${m.name}', minutes);
    notifyListeners();
  }

  Future<void> reset() async {
    final p = _prefs ??= await SharedPreferences.getInstance();
    for (final m in MealType.values) {
      _anchors[m] = defaults[m]!;
      await p.remove('$_prefix${m.name}');
    }
    notifyListeners();
  }
}
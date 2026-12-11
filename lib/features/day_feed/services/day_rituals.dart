// Ритуалы дня (утро/вечер) с сериями. Хранение в SharedPreferences.
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/day_feed_models.dart';

class RitualDef {
  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  final bool morning;
  const RitualDef({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.morning,
  });
}

const kDayRituals = <RitualDef>[
  RitualDef(
      id: 'water',
      title: 'Стакан воды',
      subtitle: 'Запустить метаболизм',
      emoji: '💧',
      morning: true),
  RitualDef(
      id: 'stretch',
      title: 'Разминка',
      subtitle: '5 минут движения',
      emoji: '🤸',
      morning: true),
  RitualDef(
      id: 'plan',
      title: 'План дня',
      subtitle: '3 главных дела',
      emoji: '🎯',
      morning: true),
  RitualDef(
      id: 'noscreen',
      title: 'Без экрана',
      subtitle: 'За час до сна',
      emoji: '📵',
      morning: false),
  RitualDef(
      id: 'reflect',
      title: 'Итог дня',
      subtitle: 'Что получилось',
      emoji: '📔',
      morning: false),
  RitualDef(
      id: 'sleep',
      title: 'Лечь вовремя',
      subtitle: 'До целевого отбоя',
      emoji: '🌙',
      morning: false),
];

class DayRituals extends ChangeNotifier {
  static final DayRituals instance = DayRituals._();
  DayRituals._();

  SharedPreferences? _prefs;
  String _dayKey = '';
  Set<String> _done = {};

  String get dayKey => _dayKey;
  Set<String> get done => Set.unmodifiable(_done);
  int get doneCount => _done.length;

  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<void> loadDay(String key) async {
    _dayKey = key;
    final p = await _p;
    _done = (p.getStringList('ritual_done_$key') ?? []).toSet();
    notifyListeners();
  }

  bool isDone(String id) => _done.contains(id);

  Future<void> toggle(String id) async {
    final p = await _p;
    if (_done.contains(id)) {
      _done.remove(id);
    } else {
      _done.add(id);
    }
    await p.setStringList('ritual_done_$_dayKey', _done.toList());
    notifyListeners();
  }

  /// Серия подряд идущих дней, начиная с сегодня (или вчера, если сегодня ещё не отмечено).
  Future<int> streak(String id) async {
    final p = await _p;
    final now = DateTime.now();
    var streak = 0;
    for (var i = 0; i < 365; i++) {
      final d = DateTime(now.year, now.month, now.day - i);
      final list = p.getStringList('ritual_done_${dayKeyOf(d)}') ?? [];
      if (list.contains(id)) {
        streak++;
      } else {
        if (i == 0) continue; // сегодня ещё не отмечено — не рвём серию
        break;
      }
    }
    return streak;
  }

  Future<Map<String, int>> allStreaks() async {
    final out = <String, int>{};
    for (final r in kDayRituals) {
      out[r.id] = await streak(r.id);
    }
    return out;
  }
}
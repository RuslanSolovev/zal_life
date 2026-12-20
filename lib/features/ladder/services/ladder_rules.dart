// features/ladder/services/ladder_rules.dart
//
// Правила лесенки: отдых, прогноз, победитель, тоннаж.
// Никакого Flutter — только математика. Это юнит-тестируемый слой.

import '../models/ladder_models.dart';

class LadderRules {
  static const int soloRestMin = 5;
  static const int soloRestMax = 60;
  static const int versusRestMin = 8;
  static const int versusRestMax = 90;
  static const int handoffSec = 6;
  static const int prepSec = 4;

  /// Соло: отдых растёт от сделанных повторов, но не затягивается.
  /// Ступень 1 → 5 c, 5 → 15 c, 10 → 30 c, 20 → 60 c (турник).
  static int soloRest(LadderExercise ex, int rung) {
    final raw = (rung * ex.restPerRep).round();
    return raw.clamp(soloRestMin, soloRestMax);
  }

  /// Сколько секунд занимает сам подход.
  static int attemptSec(LadderExercise ex, int rung) =>
      (rung * ex.secPerRep).round() + prepSec;

  /// Личная потребность в отдыхе в компании (темп выше, чем соло).
  static int versusNeedRest(LadderExercise ex, int rung) {
    final raw = (rung * ex.restPerRep * 1.2).round();
    return raw.clamp(versusRestMin, versusRestMax);
  }

  /// Сколько отдыха игрок получает естественно, пока играют другие.
  static int naturalRest(LadderExercise ex, int rung, int players) {
    if (players <= 1) return 0;
    return (players - 1) * (attemptSec(ex, rung) + handoffSec);
  }

  /// Общая пауза перед ступенью: добираем только недостающее.
  static int versusExtraPause(LadderExercise ex, int rung, int players) {
    final need = versusNeedRest(ex, rung);
    final natural = naturalRest(ex, rung, players);
    final extra = need - natural;
    return extra > 0 ? extra : 0;
  }

  /// Пауза после конкретной попытки.
  static int restAfter({
    required LadderExercise ex,
    required LadderMode mode,
    required int rung,
    required int players,
    required bool roundFinished,
  }) {
    if (mode == LadderMode.solo) return soloRest(ex, rung);
    if (!roundFinished) return handoffSec;
    final extra = versusExtraPause(ex, rung, players);
    return extra > handoffSec ? extra : handoffSec;
  }

  /// Сумма повторов от 1 до rung включительно.
  static int repsUpTo(int rung) => rung <= 0 ? 0 : rung * (rung + 1) ~/ 2;

  /// Прогноз сессии: сколько повторов и секунд займёт путь до targetRung.
  static LadderForecast forecast({
    required LadderExercise ex,
    required LadderMode mode,
    required LadderDirection direction,
    required int startRung,
    required int topRung,
    int players = 1,
  }) {
    final rungs = <int>[];
    switch (direction) {
      case LadderDirection.up:
        for (var r = startRung; r <= topRung; r++) rungs.add(r);
        break;
      case LadderDirection.down:
        for (var r = topRung; r >= startRung; r--) rungs.add(r);
        break;
      case LadderDirection.pyramid:
        for (var r = startRung; r <= topRung; r++) rungs.add(r);
        for (var r = topRung - 1; r >= startRung; r--) rungs.add(r);
        break;
    }

    var reps = 0;
    var seconds = 0;
    for (final r in rungs) {
      reps += r;
      if (mode == LadderMode.solo) {
        seconds += attemptSec(ex, r) + soloRest(ex, r);
      } else {
        seconds += players * (attemptSec(ex, r) + handoffSec) +
            versusExtraPause(ex, r, players);
      }
    }

    return LadderForecast(
      rungs: rungs.length,
      repsPerPlayer: reps,
      seconds: seconds,
    );
  }

  /// Следующая ступень. null = маршрут пройден.
  static int? nextRung({
    required LadderDirection direction,
    required int current,
    required int startRung,
    required int topRung,
    required bool turned,
  }) {
    switch (direction) {
      case LadderDirection.up:
        return current + 1;
      case LadderDirection.down:
        final next = current - 1;
        return next < 1 ? null : next;
      case LadderDirection.pyramid:
        if (!turned) {
          if (current < topRung) return current + 1;
          return current - 1 < 1 ? null : current - 1;
        }
        final next = current - 1;
        return next < startRung ? null : next;
    }
  }

  /// Нужно ли перевернуть пирамиду после этой ступени.
  static bool shouldTurn({
    required LadderDirection direction,
    required int current,
    required int topRung,
    required bool turned,
  }) =>
      direction == LadderDirection.pyramid && !turned && current >= topRung;

  /// Рабочий вес в подходе: доля веса тела, округлённая до 0.5 кг.
  static double load(LadderExercise ex, double? bodyWeight) {
    if (bodyWeight == null || bodyWeight <= 0) return 0;
    final raw = bodyWeight * ex.loadFactor;
    return (raw * 2).round() / 2;
  }

  static double tonnage({
    required LadderExercise ex,
    required int reps,
    required double? bodyWeight,
  }) =>
      load(ex, bodyWeight) * reps;

  /// Победитель компании. null = ничья (нужен sudden death).
  static String? winner(LadderSession s) {
    if (!s.isVersus || s.players.isEmpty) return null;

    final alive = s.alivePlayers;
    if (alive.length == 1) return alive.first.id;

    final pool = alive.isNotEmpty ? alive : s.players;
    final sorted = [...pool]..sort((a, b) {
      final d = b.bestRung.compareTo(a.bestRung);
      if (d != 0) return d;
      return b.totalReps.compareTo(a.totalReps);
    });

    if (sorted.length >= 2 &&
        sorted[0].bestRung == sorted[1].bestRung &&
        sorted[0].totalReps == sorted[1].totalReps) {
      return null;
    }
    return sorted.first.id;
  }

  /// Индекс следующего живого игрока. null = круг закрыт.
  static int? nextPlayerIndex(LadderSession s) {
    if (s.players.isEmpty) return null;
    for (var step = 1; step <= s.players.length; step++) {
      final i = (s.currentPlayerIndex + step) % s.players.length;
      if (!s.players[i].isOut) {
        return i == 0 || i <= s.currentPlayerIndex ? i : i;
      }
    }
    return null;
  }

  /// Круг закрыт, когда следующий живой индекс «обогнал» текущий.
  static bool roundFinished(LadderSession s, int nextIndex) =>
      nextIndex <= s.currentPlayerIndex;
}
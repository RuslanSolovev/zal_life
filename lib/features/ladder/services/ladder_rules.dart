// features/ladder/services/ladder_rules.dart
//
// ZAL LIFE — LADDER RULES
// Единый математический источник для маршрута, отдыха,
// прогноза, тоннажа и определения победителя.
//
// Правила маршрута:
// — up: открытая лесенка без фиксированной вершины;
// — down: topRung -> startRung включительно;
// — pyramid: startRung -> topRung -> startRung,
//   вершина не повторяется.
//
// Никакого Flutter — только математика.

import '../models/ladder_models.dart';

class LadderRules {
  static const int soloRestMin = 5;
  static const int soloRestMax = 60;
  static const int versusRestMin = 8;
  static const int versusRestMax = 90;
  static const int handoffSec = 6;
  static const int prepSec = 4;

  // ─────────────────────────────────────────────────────────────
  // REST & TIMING
  // ─────────────────────────────────────────────────────────────

  /// Соло: отдых растёт пропорционально ступени, но ограничен.
  static int soloRest(LadderExercise ex, int rung) {
    final safeRung = rung < 1 ? 1 : rung;
    final raw = (safeRung * ex.restPerRep).round();
    return raw.clamp(soloRestMin, soloRestMax).toInt();
  }

  /// Продолжительность одного подхода с учётом подготовки.
  static int attemptSec(LadderExercise ex, int rung) {
    final safeRung = rung < 1 ? 1 : rung;
    return (safeRung * ex.secPerRep).round() + prepSec;
  }

  /// Индивидуальная потребность в отдыхе в режиме компании.
  static int versusNeedRest(LadderExercise ex, int rung) {
    final safeRung = rung < 1 ? 1 : rung;
    final raw = (safeRung * ex.restPerRep * 1.2).round();
    return raw.clamp(versusRestMin, versusRestMax).toInt();
  }

  /// Естественный отдых игрока, пока выполняют подходы остальные.
  static int naturalRest(LadderExercise ex, int rung, int players) {
    if (players <= 1) return 0;
    final otherPlayers = players - 1;
    return otherPlayers * (attemptSec(ex, rung) + handoffSec);
  }

  /// Дополнительный отдых сверх естественной паузы.
  static int versusExtraPause(
      LadderExercise ex,
      int rung,
      int players,
      ) {
    final need = versusNeedRest(ex, rung);
    final natural = naturalRest(ex, rung, players);
    final extra = need - natural;
    return extra > 0 ? extra : 0;
  }

  /// Пауза после попытки.
  ///
  /// В компании между игроками — короткая передача.
  /// После завершения круга — добор отдыха до индивидуальной нормы.
  static int restAfter({
    required LadderExercise ex,
    required LadderMode mode,
    required int rung,
    required int players,
    required bool roundFinished,
  }) {
    if (mode == LadderMode.solo) {
      return soloRest(ex, rung);
    }

    if (!roundFinished) return handoffSec;

    final extra = versusExtraPause(ex, rung, players);
    return extra > handoffSec ? extra : handoffSec;
  }

  // ─────────────────────────────────────────────────────────────
  // ROUTE
  // ─────────────────────────────────────────────────────────────

  /// Сумма целевых повторений от 1 до rung включительно.
  static int repsUpTo(int rung) {
    if (rung <= 0) return 0;
    return rung * (rung + 1) ~/ 2;
  }

  /// Возвращает конечный список ступеней для ограниченных маршрутов.
  ///
  /// Для up список намеренно не создаётся: маршрут бесконечный
  /// и продолжается до фактического отказа.
  static List<int> route({
    required LadderDirection direction,
    required int startRung,
    required int topRung,
  }) {
    final start = startRung < 1 ? 1 : startRung;
    final top = topRung < start ? start : topRung;

    switch (direction) {
      case LadderDirection.up:
        return const [];

      case LadderDirection.down:
        return [
          for (var rung = top; rung >= start; rung--) rung,
        ];

      case LadderDirection.pyramid:
        return [
          for (var rung = start; rung <= top; rung++) rung,
          for (var rung = top - 1; rung >= start; rung--) rung,
        ];
    }
  }

  /// Прогноз конечной сессии.
  ///
  /// Для открытого маршрута up возвращает нулевые конечные значения
  /// и isOpenEnded=true. Ноль здесь не означает нулевую тренировку.
  static LadderForecast forecast({
    required LadderExercise ex,
    required LadderMode mode,
    required LadderDirection direction,
    required int startRung,
    required int topRung,
    int players = 1,
  }) {
    if (direction == LadderDirection.up) {
      return const LadderForecast(
        rungs: 0,
        repsPerPlayer: 0,
        seconds: 0,
        isOpenEnded: true,
      );
    }

    final rungs = route(
      direction: direction,
      startRung: startRung,
      topRung: topRung,
    );

    final safePlayers = players < 1 ? 1 : players;

    var repsPerPlayer = 0;
    var seconds = 0;

    for (final rung in rungs) {
      repsPerPlayer += rung;

      if (mode == LadderMode.solo) {
        seconds += attemptSec(ex, rung) + soloRest(ex, rung);
      } else {
        // Каждый участник выполняет один подход на ступени.
        // Между подходами учитывается передача телефона,
        // после круга — дополнительный отдых сверх естественного.
        seconds += safePlayers * (attemptSec(ex, rung) + handoffSec);
        seconds += versusExtraPause(ex, rung, safePlayers);
      }
    }

    return LadderForecast(
      rungs: rungs.length,
      repsPerPlayer: repsPerPlayer,
      seconds: seconds,
      isOpenEnded: false,
    );
  }

  /// Следующая ступень. null означает, что конечный маршрут пройден.
  ///
  /// Для up null не возвращается: завершение определяется отказом
  /// и правилами LadderFailRule, а не достижением topRung.
  static int? nextRung({
    required LadderDirection direction,
    required int current,
    required int startRung,
    required int topRung,
    required bool turned,
  }) {
    final start = startRung < 1 ? 1 : startRung;
    final top = topRung < start ? start : topRung;

    switch (direction) {
      case LadderDirection.up:
        return current < 1 ? 1 : current + 1;

      case LadderDirection.down:
        if (current <= start) return null;
        return current - 1;

      case LadderDirection.pyramid:
        if (turned) {
          if (current <= start) return null;
          return current - 1;
        }

        if (current < top) return current + 1;

        // Достигли вершины: следующая ступень уже спусковая.
        if (current <= start) return null;
        return current - 1;
    }
  }

  /// Нужно ли зафиксировать разворот пирамиды после текущей ступени.
  static bool shouldTurn({
    required LadderDirection direction,
    required int current,
    required int topRung,
    required bool turned,
  }) {
    return direction == LadderDirection.pyramid &&
        !turned &&
        current >= topRung;
  }

  // ─────────────────────────────────────────────────────────────
  // LOAD & TONNAGE
  // ─────────────────────────────────────────────────────────────

  /// Рабочий вес: доля массы тела, округлённая до 0.5 кг.
  static double load(LadderExercise ex, double? bodyWeight) {
    if (bodyWeight == null || bodyWeight <= 0) return 0;
    final raw = bodyWeight * ex.loadFactor;
    return (raw * 2).round() / 2;
  }

  static double tonnage({
    required LadderExercise ex,
    required int reps,
    required double? bodyWeight,
  }) {
    if (reps <= 0) return 0;
    return load(ex, bodyWeight) * reps;
  }

  // ─────────────────────────────────────────────────────────────
  // VERSUS
  // ─────────────────────────────────────────────────────────────

  /// Победитель компании. null означает ничью или отсутствие игроков.
  static String? winner(LadderSession session) {
    if (!session.isVersus || session.players.isEmpty) return null;

    final alive = session.alivePlayers;
    if (alive.length == 1) return alive.first.id;

    final pool = alive.isNotEmpty ? alive : session.players;
    final sorted = [...pool]
      ..sort((a, b) {
        final rungComparison = b.bestRung.compareTo(a.bestRung);
        if (rungComparison != 0) return rungComparison;
        return b.totalReps.compareTo(a.totalReps);
      });

    if (sorted.length >= 2 &&
        sorted[0].bestRung == sorted[1].bestRung &&
        sorted[0].totalReps == sorted[1].totalReps) {
      return null;
    }

    return sorted.first.id;
  }

  /// Индекс следующего живого игрока. null означает, что живых больше нет.
  static int? nextPlayerIndex(LadderSession session) {
    final players = session.players;
    if (players.isEmpty) return null;

    final current = session.currentPlayerIndex
        .clamp(0, players.length - 1)
        .toInt();

    for (var step = 1; step <= players.length; step++) {
      final index = (current + step) % players.length;
      if (!players[index].isOut) return index;
    }

    return null;
  }

  /// Круг закрыт, если следующий живой игрок находится до текущего
  /// по порядку очереди или очередь вернулась к её началу.
  static bool roundFinished(LadderSession session, int nextIndex) {
    return nextIndex <= session.currentPlayerIndex;
  }
}

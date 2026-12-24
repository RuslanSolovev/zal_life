// features/ladder/models/ladder_models.dart
//
// ZAL LIFE — ЛЕСЕНКА (разовая тренировка-игра)
// Модели в стиле fitness_models: toMap / fromMap / copyWith,
// вложенные списки — JSON в TEXT-колонках.

import 'dart:convert';

import 'package:flutter/material.dart';

import '../../fitness/models/enums.dart';

// ══════════════════════════════════════════════════════════════
// ENUMS
// ══════════════════════════════════════════════════════════════

enum LadderExercise { pullups, dips, pushups, squats }

enum LadderMode { solo, versus }

enum LadderDirection { up, down, pyramid }

enum LadderFailRule { stop, eliminate, lives }

enum LadderStatus { running, paused, finished, aborted }

enum LadderAttemptResult { completed, partial, skipped }

extension LadderExerciseX on LadderExercise {
  String get title {
    switch (this) {
      case LadderExercise.pullups:
        return 'Подтягивания';
      case LadderExercise.dips:
        return 'Брусья';
      case LadderExercise.pushups:
        return 'Отжимания';
      case LadderExercise.squats:
        return 'Приседания';
    }
  }

  String get short {
    switch (this) {
      case LadderExercise.pullups:
        return 'ТУРНИК';
      case LadderExercise.dips:
        return 'БРУСЬЯ';
      case LadderExercise.pushups:
        return 'ОТЖИМАНИЯ';
      case LadderExercise.squats:
        return 'ПРИСЕД';
    }
  }

  String get emoji {
    switch (this) {
      case LadderExercise.pullups:
        return '🧗';
      case LadderExercise.dips:
        return '🤸';
      case LadderExercise.pushups:
        return '💪';
      case LadderExercise.squats:
        return '🦵';
    }
  }

  /// Упражнение из стандартного сида (FitnessSeedData).
  String get defaultExerciseId {
    switch (this) {
      case LadderExercise.pullups:
        return 'ex_default_005';
      case LadderExercise.dips:
        return 'ex_default_020';
      case LadderExercise.pushups:
        return 'ex_default_004';
      case LadderExercise.squats:
        return 'ex_default_012';
    }
  }

  /// Ключевые слова для поиска упражнения в базе пользователя.
  List<String> get nameKeys {
    switch (this) {
      case LadderExercise.pullups:
        return ['подтяг', 'pull'];
      case LadderExercise.dips:
        return ['брусь', 'dip'];
      case LadderExercise.pushups:
        return ['отжим', 'push'];
      case LadderExercise.squats:
        return ['присед', 'squat'];
    }
  }

  /// Секунд отдыха на каждый повтор ступени.
  double get restPerRep {
    switch (this) {
      case LadderExercise.pullups:
        return 3.0;
      case LadderExercise.dips:
        return 2.5;
      case LadderExercise.pushups:
        return 2.0;
      case LadderExercise.squats:
        return 1.5;
    }
  }

  /// Секунд на один повтор внутри подхода.
  double get secPerRep {
    switch (this) {
      case LadderExercise.pullups:
        return 2.5;
      case LadderExercise.dips:
        return 2.2;
      case LadderExercise.pushups:
        return 1.6;
      case LadderExercise.squats:
        return 1.4;
    }
  }

  /// Доля веса тела, которая реально работает в упражнении.
  double get loadFactor {
    switch (this) {
      case LadderExercise.pullups:
        return 1.0;
      case LadderExercise.dips:
        return 1.0;
      case LadderExercise.pushups:
        return 0.64;
      case LadderExercise.squats:
        return 0.85;
    }
  }

  List<MuscleGroup> get muscles {
    switch (this) {
      case LadderExercise.pullups:
        return [MuscleGroup.lats, MuscleGroup.biceps, MuscleGroup.back];
      case LadderExercise.dips:
        return [MuscleGroup.chest, MuscleGroup.triceps, MuscleGroup.shoulders];
      case LadderExercise.pushups:
        return [MuscleGroup.chest, MuscleGroup.triceps, MuscleGroup.abs];
      case LadderExercise.squats:
        return [MuscleGroup.quadriceps, MuscleGroup.glutes, MuscleGroup.calves];
    }
  }

  /// Акцент в light-editorial палитре _Zal.
  Color get accent {
    switch (this) {
      case LadderExercise.pullups:
        return const Color(0xFF5C9975); // sage
      case LadderExercise.dips:
        return const Color(0xFFC98760); // peach
      case LadderExercise.pushups:
        return const Color(0xFF7296C6); // blue
      case LadderExercise.squats:
        return const Color(0xFFC49B42); // yellow
    }
  }
}

extension LadderModeX on LadderMode {
  String get title => this == LadderMode.solo ? 'Соло' : 'Компания';
  String get hint => this == LadderMode.solo
      ? 'Один, до отказа'
      : 'По очереди, передача телефона';
  String get emoji => this == LadderMode.solo ? '🎯' : '👥';
}

extension LadderDirectionX on LadderDirection {
  String get title {
    switch (this) {
      case LadderDirection.up:
        return 'Вверх';
      case LadderDirection.down:
        return 'Вниз';
      case LadderDirection.pyramid:
        return 'Пирамида';
    }
  }

  String get hint {
    switch (this) {
      case LadderDirection.up:
        return '1, 2, 3… до отказа';
      case LadderDirection.down:
        return 'От пика к единице';
      case LadderDirection.pyramid:
        return 'Вверх до пика и обратно';
    }
  }
}

extension LadderFailRuleX on LadderFailRule {
  String get title {
    switch (this) {
      case LadderFailRule.stop:
        return 'Фиксация';
      case LadderFailRule.eliminate:
        return 'Выбывание';
      case LadderFailRule.lives:
        return 'Жизни';
    }
  }

  String get hint {
    switch (this) {
      case LadderFailRule.stop:
        return 'Не добрал — записали факт и финиш';
      case LadderFailRule.eliminate:
        return 'Не добрал — выбыл, последний в игре побеждает';
      case LadderFailRule.lives:
        return 'Не добрал — минус жизнь, ступень повторяется';
    }
  }
}

// ══════════════════════════════════════════════════════════════
// УЧАСТНИК
// ══════════════════════════════════════════════════════════════

class LadderPlayer {
  final String id;
  final String name;
  final String emoji;
  final int colorValue;
  final int order;
  final int lives;
  final bool isOut;
  final int bestRung;
  final int totalReps;

  const LadderPlayer({
    required this.id,
    required this.name,
    this.emoji = '💪',
    this.colorValue = 0xFF5C9975,
    this.order = 0,
    this.lives = 3,
    this.isOut = false,
    this.bestRung = 0,
    this.totalReps = 0,
  });

  Color get color => Color(colorValue);

  /// Первый участник — владелец телефона. Только его повторы
  /// уходят в дневник тренировок и в цели.
  bool get isOwner => order == 0;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'emoji': emoji,
    'colorValue': colorValue,
    'order': order,
    'lives': lives,
    'isOut': isOut ? 1 : 0,
    'bestRung': bestRung,
    'totalReps': totalReps,
  };

  factory LadderPlayer.fromMap(Map<String, dynamic> m) => LadderPlayer(
    id: m['id'] as String? ?? '',
    name: m['name'] as String? ?? 'Игрок',
    emoji: m['emoji'] as String? ?? '💪',
    colorValue: (m['colorValue'] as num?)?.toInt() ?? 0xFF5C9975,
    order: (m['order'] as num?)?.toInt() ?? 0,
    lives: (m['lives'] as num?)?.toInt() ?? 3,
    isOut: ((m['isOut'] as num?)?.toInt() ?? 0) == 1,
    bestRung: (m['bestRung'] as num?)?.toInt() ?? 0,
    totalReps: (m['totalReps'] as num?)?.toInt() ?? 0,
  );

  LadderPlayer copyWith({
    String? name,
    String? emoji,
    int? colorValue,
    int? order,
    int? lives,
    bool? isOut,
    int? bestRung,
    int? totalReps,
  }) =>
      LadderPlayer(
        id: id,
        name: name ?? this.name,
        emoji: emoji ?? this.emoji,
        colorValue: colorValue ?? this.colorValue,
        order: order ?? this.order,
        lives: lives ?? this.lives,
        isOut: isOut ?? this.isOut,
        bestRung: bestRung ?? this.bestRung,
        totalReps: totalReps ?? this.totalReps,
      );
}

// ══════════════════════════════════════════════════════════════
// ПОПЫТКА (один подход одного участника)
// ══════════════════════════════════════════════════════════════

class LadderAttempt {
  final String playerId;
  final int rung;
  final int targetReps;
  final int actualReps;
  final DateTime startedAt;
  final DateTime endedAt;
  final int restAfterSec;
  final LadderAttemptResult result;

  const LadderAttempt({
    required this.playerId,
    required this.rung,
    required this.targetReps,
    required this.actualReps,
    required this.startedAt,
    required this.endedAt,
    this.restAfterSec = 0,
    this.result = LadderAttemptResult.completed,
  });

  int get durationSec =>
      math_max(0, endedAt.difference(startedAt).inSeconds);

  bool get isCompleted => result == LadderAttemptResult.completed;

  static int math_max(int a, int b) => a > b ? a : b;

  Map<String, dynamic> toMap() => {
    'playerId': playerId,
    'rung': rung,
    'targetReps': targetReps,
    'actualReps': actualReps,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt.toIso8601String(),
    'restAfterSec': restAfterSec,
    'result': result.name,
  };

  factory LadderAttempt.fromMap(Map<String, dynamic> m) => LadderAttempt(
    playerId: m['playerId'] as String? ?? '',
    rung: (m['rung'] as num?)?.toInt() ?? 1,
    targetReps: (m['targetReps'] as num?)?.toInt() ?? 1,
    actualReps: (m['actualReps'] as num?)?.toInt() ?? 0,
    startedAt:
    DateTime.tryParse(m['startedAt'] as String? ?? '') ?? DateTime.now(),
    endedAt:
    DateTime.tryParse(m['endedAt'] as String? ?? '') ?? DateTime.now(),
    restAfterSec: (m['restAfterSec'] as num?)?.toInt() ?? 0,
    result: LadderAttemptResult.values.firstWhere(
          (r) => r.name == m['result'],
      orElse: () => LadderAttemptResult.completed,
    ),
  );

  LadderAttempt copyWith({int? restAfterSec}) => LadderAttempt(
    playerId: playerId,
    rung: rung,
    targetReps: targetReps,
    actualReps: actualReps,
    startedAt: startedAt,
    endedAt: endedAt,
    restAfterSec: restAfterSec ?? this.restAfterSec,
    result: result,
  );
}

// ══════════════════════════════════════════════════════════════
// СЕССИЯ
// ══════════════════════════════════════════════════════════════

class LadderSession {
  final String id;
  final DateTime createdAt;
  final DateTime? finishedAt;

  final LadderMode mode;
  final LadderExercise exercise;
  final String? exerciseId;
  final LadderDirection direction;
  final LadderFailRule failRule;
  final LadderStatus status;

  final int startRung;
  final int topRung;
  final bool turned;
  final int currentRung;
  final int currentPlayerIndex;
  final int livesPerPlayer;

  final DateTime? restEndsAt;
  final DateTime? attemptStartedAt;
  final DateTime? pausedAt;

  final int peakRung;
  final int totalReps;
  final int durationSec;
  final int restSec;
  final int workSec;
  final double tonnage;
  final double? bodyWeight;

  final List<LadderPlayer> players;
  final List<LadderAttempt> attempts;

  final String? winnerId;
  final String? fitnessLogId;
  final String? note;
  final bool judged;

  const LadderSession({
    required this.id,
    required this.createdAt,
    this.finishedAt,
    this.mode = LadderMode.solo,
    required this.exercise,
    this.exerciseId,
    this.direction = LadderDirection.up,
    this.failRule = LadderFailRule.stop,
    this.status = LadderStatus.running,
    this.startRung = 1,
    this.topRung = 10,
    this.turned = false,
    this.currentRung = 1,
    this.currentPlayerIndex = 0,
    this.livesPerPlayer = 3,
    this.restEndsAt,
    this.attemptStartedAt,
    this.pausedAt,
    this.peakRung = 0,
    this.totalReps = 0,
    this.durationSec = 0,
    this.restSec = 0,
    this.workSec = 0,
    this.tonnage = 0,
    this.bodyWeight,
    this.players = const [],
    this.attempts = const [],
    this.winnerId,
    this.fitnessLogId,
    this.note,
    this.judged = false,
  });

  bool get isLive =>
      status == LadderStatus.running || status == LadderStatus.paused;
  bool get isFinished => status == LadderStatus.finished;
  bool get isVersus => mode == LadderMode.versus;

  LadderPlayer get owner => players.firstWhere(
        (p) => p.isOwner,
    orElse: () => players.isNotEmpty
        ? players.first
        : const LadderPlayer(id: 'owner', name: 'Я'),
  );

  LadderPlayer get currentPlayer {
    if (players.isEmpty) return const LadderPlayer(id: 'owner', name: 'Я');
    final i = currentPlayerIndex.clamp(0, players.length - 1);
    return players[i];
  }

  List<LadderPlayer> get alivePlayers => players.where((p) => !p.isOut).toList();

  List<LadderAttempt> attemptsOf(String playerId) =>
      attempts.where((a) => a.playerId == playerId).toList();

  int get ownerReps =>
      attemptsOf(owner.id).fold<int>(0, (s, a) => s + a.actualReps);

  bool get isResting => restEndsAt != null;

  Map<String, dynamic> toMap() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'finishedAt': finishedAt?.toIso8601String(),
    'mode': mode.name,
    'exercise': exercise.name,
    'exerciseId': exerciseId,
    'direction': direction.name,
    'failRule': failRule.name,
    'status': status.name,
    'startRung': startRung,
    'topRung': topRung,
    'turned': turned ? 1 : 0,
    'currentRung': currentRung,
    'currentPlayerIndex': currentPlayerIndex,
    'livesPerPlayer': livesPerPlayer,
    'restEndsAt': restEndsAt?.toIso8601String(),
    'attemptStartedAt': attemptStartedAt?.toIso8601String(),
    'pausedAt': pausedAt?.toIso8601String(),
    'peakRung': peakRung,
    'totalReps': totalReps,
    'durationSec': durationSec,
    'restSec': restSec,
    'workSec': workSec,
    'tonnage': tonnage,
    'bodyWeight': bodyWeight,
    'players': jsonEncode(players.map((p) => p.toMap()).toList()),
    'attempts': jsonEncode(attempts.map((a) => a.toMap()).toList()),
    'winnerId': winnerId,
    'fitnessLogId': fitnessLogId,
    'note': note,
    'judged': judged ? 1 : 0,
  };

  factory LadderSession.fromMap(Map<String, dynamic> m) {
    List<LadderPlayer> players = [];
    List<LadderAttempt> attempts = [];

    try {
      final raw = m['players'];
      final list = raw is String ? jsonDecode(raw) as List : (raw as List? ?? []);
      players = list
          .map((e) => LadderPlayer.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {}

    try {
      final raw = m['attempts'];
      final list = raw is String ? jsonDecode(raw) as List : (raw as List? ?? []);
      attempts = list
          .map((e) => LadderAttempt.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {}

    T enumOf<T extends Enum>(List<T> values, String? name, T fallback) =>
        values.firstWhere((v) => v.name == name, orElse: () => fallback);

    return LadderSession(
      id: m['id'] as String? ?? '',
      createdAt:
      DateTime.tryParse(m['createdAt'] as String? ?? '') ?? DateTime.now(),
      finishedAt: DateTime.tryParse(m['finishedAt'] as String? ?? ''),
      mode: enumOf(LadderMode.values, m['mode'] as String?, LadderMode.solo),
      exercise: enumOf(LadderExercise.values, m['exercise'] as String?,
          LadderExercise.pullups),
      exerciseId: m['exerciseId'] as String?,
      direction: enumOf(
          LadderDirection.values, m['direction'] as String?, LadderDirection.up),
      failRule: enumOf(
          LadderFailRule.values, m['failRule'] as String?, LadderFailRule.stop),
      status: enumOf(
          LadderStatus.values, m['status'] as String?, LadderStatus.running),
      startRung: (m['startRung'] as num?)?.toInt() ?? 1,
      topRung: (m['topRung'] as num?)?.toInt() ?? 10,
      turned: ((m['turned'] as num?)?.toInt() ?? 0) == 1,
      currentRung: (m['currentRung'] as num?)?.toInt() ?? 1,
      currentPlayerIndex: (m['currentPlayerIndex'] as num?)?.toInt() ?? 0,
      livesPerPlayer: (m['livesPerPlayer'] as num?)?.toInt() ?? 3,
      restEndsAt: DateTime.tryParse(m['restEndsAt'] as String? ?? ''),
      attemptStartedAt:
      DateTime.tryParse(m['attemptStartedAt'] as String? ?? ''),
      pausedAt: DateTime.tryParse(m['pausedAt'] as String? ?? ''),
      peakRung: (m['peakRung'] as num?)?.toInt() ?? 0,
      totalReps: (m['totalReps'] as num?)?.toInt() ?? 0,
      durationSec: (m['durationSec'] as num?)?.toInt() ?? 0,
      restSec: (m['restSec'] as num?)?.toInt() ?? 0,
      workSec: (m['workSec'] as num?)?.toInt() ?? 0,
      tonnage: (m['tonnage'] as num?)?.toDouble() ?? 0,
      bodyWeight: (m['bodyWeight'] as num?)?.toDouble(),
      players: players,
      attempts: attempts,
      winnerId: m['winnerId'] as String?,
      fitnessLogId: m['fitnessLogId'] as String?,
      note: m['note'] as String?,
      judged: ((m['judged'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  LadderSession copyWith({
    DateTime? finishedAt,
    LadderStatus? status,
    String? exerciseId,
    bool? turned,
    int? currentRung,
    int? currentPlayerIndex,
    DateTime? restEndsAt,
    bool clearRest = false,
    DateTime? attemptStartedAt,
    bool clearAttemptStart = false,
    DateTime? pausedAt,
    bool clearPaused = false,
    int? peakRung,
    int? totalReps,
    int? durationSec,
    int? restSec,
    int? workSec,
    double? tonnage,
    double? bodyWeight,
    List<LadderPlayer>? players,
    List<LadderAttempt>? attempts,
    String? winnerId,
    String? fitnessLogId,
    String? note,
    bool? judged,
  }) =>
      LadderSession(
        id: id,
        createdAt: createdAt,
        finishedAt: finishedAt ?? this.finishedAt,
        mode: mode,
        exercise: exercise,
        exerciseId: exerciseId ?? this.exerciseId,
        direction: direction,
        failRule: failRule,
        status: status ?? this.status,
        startRung: startRung,
        topRung: topRung,
        turned: turned ?? this.turned,
        currentRung: currentRung ?? this.currentRung,
        currentPlayerIndex: currentPlayerIndex ?? this.currentPlayerIndex,
        livesPerPlayer: livesPerPlayer,
        restEndsAt: clearRest ? null : (restEndsAt ?? this.restEndsAt),
        attemptStartedAt:
        clearAttemptStart ? null : (attemptStartedAt ?? this.attemptStartedAt),
        pausedAt: clearPaused ? null : (pausedAt ?? this.pausedAt),
        peakRung: peakRung ?? this.peakRung,
        totalReps: totalReps ?? this.totalReps,
        durationSec: durationSec ?? this.durationSec,
        restSec: restSec ?? this.restSec,
        workSec: workSec ?? this.workSec,
        tonnage: tonnage ?? this.tonnage,
        bodyWeight: bodyWeight ?? this.bodyWeight,
        players: players ?? this.players,
        attempts: attempts ?? this.attempts,
        winnerId: winnerId ?? this.winnerId,
        fitnessLogId: fitnessLogId ?? this.fitnessLogId,
        note: note ?? this.note,
        judged: judged ?? this.judged,
      );
}

// ══════════════════════════════════════════════════════════════
// ПРОИЗВОДНЫЕ (не хранятся — считаются из сессий)
// ══════════════════════════════════════════════════════════════

class LadderExerciseStats {
  final LadderExercise exercise;
  final int bestRung;
  final DateTime? bestAt;
  final int sessions;
  final int totalReps;
  final double tonnage;
  final int avgPeak;
  final int lastPeak;
  final DateTime? lastAt;

  const LadderExerciseStats({
    required this.exercise,
    this.bestRung = 0,
    this.bestAt,
    this.sessions = 0,
    this.totalReps = 0,
    this.tonnage = 0,
    this.avgPeak = 0,
    this.lastPeak = 0,
    this.lastAt,
  });

  bool get isEmpty => sessions == 0;
}

class LadderRank {
  final String name;
  final String emoji;
  final Color color;
  final int games;
  final int wins;
  final int totalReps;
  final int bestRung;

  const LadderRank({
    required this.name,
    required this.emoji,
    required this.color,
    this.games = 0,
    this.wins = 0,
    this.totalReps = 0,
    this.bestRung = 0,
  });

  double get winRate => games == 0 ? 0 : wins / games;
}

class LadderForecast {
  /// Количество ступеней в конечном маршруте.
  ///
  /// Для открытого режима [isOpenEnded] значение равно 0:
  /// заранее определить длину тренировки до отказа невозможно.
  final int rungs;

  /// Теоретическое количество повторений на одного участника.
  ///
  /// Для открытого режима [isOpenEnded] значение равно 0.
  final int repsPerPlayer;

  /// Теоретическая длительность конечного маршрута в секундах.
  ///
  /// Для открытого режима [isOpenEnded] значение равно 0.
  final int seconds;

  /// true — маршрут не имеет заранее заданного финиша (режим «Вверх»).
  ///
  /// Поле не требует миграции БД: LadderForecast не входит в сохранённую
  /// LadderSession и является производной моделью прогноза.
  final bool isOpenEnded;

  const LadderForecast({
    required this.rungs,
    required this.repsPerPlayer,
    required this.seconds,
    this.isOpenEnded = false,
  });
}

// features/ladder/providers/ladder_provider.dart
//
// Машина состояний лесенки + персист в FitnessDatabase.
// Таймер считается от DateTime, а не накоплением тиков —
// сворачивание приложения и тормоза не «съедают» отдых.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../fitness/database/fitness_database.dart';
import '../../fitness/models/enums.dart';
import '../../fitness/models/fitness_models.dart';
import '../../fitness/providers/fitness_provider.dart';
import '../models/ladder_models.dart';
import '../services/ladder_rules.dart';

class LadderProvider extends ChangeNotifier {
  final FitnessDatabase _db = FitnessDatabase();
  final Uuid _uuid = const Uuid();

  static const int _keepSessions = 200;

  List<LadderSession> _sessions = [];
  LadderSession? _active;
  Timer? _tick;

  /// Флаг для UI: отдых только что закончился (вибро/звук один раз).
  bool _restJustEnded = false;

  List<LadderSession> get sessions => _sessions;
  LadderSession? get active => _active;
  bool get hasActive => _active != null && _active!.isLive;

  bool consumeRestJustEnded() {
    if (!_restJustEnded) return false;
    _restJustEnded = false;
    return true;
  }

  // ──运行时 геттеры ───────────────────────────────────────────

  int get restLeft {
    final s = _active;
    if (s == null || s.restEndsAt == null) return 0;
    if (s.pausedAt != null) {
      return s.restEndsAt!.difference(s.pausedAt!).inSeconds.clamp(0, 3600);
    }
    final left = s.restEndsAt!.difference(DateTime.now()).inSeconds;
    return left < 0 ? 0 : left;
  }

  double get restProgress {
    final s = _active;
    if (s == null || s.restEndsAt == null || s.attemptStartedAt == null) return 0;
    final total = s.restEndsAt!.difference(s.attemptStartedAt!).inSeconds;
    if (total <= 0) return 1;
    return (1 - restLeft / total).clamp(0.0, 1.0);
  }

  int get attemptElapsed {
    final s = _active;
    if (s == null || s.attemptStartedAt == null || s.isResting) return 0;
    final from = s.pausedAt ?? DateTime.now();
    return from.difference(s.attemptStartedAt!).inSeconds.clamp(0, 86400);
  }

  int get targetReps => _active?.currentRung ?? 1;

  // ── ЗАГРУЗКА ────────────────────────────────────────────────

  Future<void> init() async {
    final rows = await _db.query(
      'ladder_sessions',
      orderBy: 'createdAt DESC',
      limit: _keepSessions,
    );
    _sessions = rows.map(LadderSession.fromMap).toList();

    _active = _sessions.where((s) => s.isLive).isEmpty
        ? null
        : _sessions.firstWhere((s) => s.isLive);

    _syncTicker();
    notifyListeners();
    debugPrint('🪜 Лесенка: сессий ${_sessions.length}, '
        'активная ${_active != null ? "есть" : "нет"}');
  }

  void _syncTicker() {
    _tick?.cancel();
    if (_active == null || !_active!.isLive) return;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
  }

  void _onTick() {
    final s = _active;
    if (s == null || s.status != LadderStatus.running) return;

    if (s.restEndsAt != null &&
        DateTime.now().isAfter(s.restEndsAt!)) {
      _active = s.copyWith(
        clearRest: true,
        attemptStartedAt: DateTime.now(),
      );
      _restJustEnded = true;
      _persist(_active!);
    }
    notifyListeners();
  }

  Future<void> _persist(LadderSession s) async {
    await _db.insert('ladder_sessions', s.toMap());
    final i = _sessions.indexWhere((x) => x.id == s.id);
    if (i == -1) {
      _sessions.insert(0, s);
    } else {
      _sessions[i] = s;
    }
  }

  // ── СТАРТ ───────────────────────────────────────────────────

  Future<LadderSession> start({
    required LadderExercise exercise,
    required LadderMode mode,
    required List<LadderPlayer> players,
    LadderDirection direction = LadderDirection.up,
    LadderFailRule? failRule,
    int startRung = 1,
    int topRung = 10,
    int lives = 3,
    String? exerciseId,
    double? bodyWeight,
    bool judged = false,
  }) async {
    final rule = failRule ??
        (mode == LadderMode.solo ? LadderFailRule.stop : LadderFailRule.eliminate);

    final roster = <LadderPlayer>[];
    if (mode == LadderMode.solo) {
      final base = players.isNotEmpty
          ? players.first
          : const LadderPlayer(id: 'owner', name: 'Я', emoji: '💪');
      roster.add(base.copyWith(order: 0, lives: lives));
    } else {
      for (var i = 0; i < players.length; i++) {
        roster.add(players[i].copyWith(order: i, lives: lives));
      }
    }

    final firstRung =
    direction == LadderDirection.down ? topRung : startRung;

    final s = LadderSession(
      id: _uuid.v4(),
      createdAt: DateTime.now(),
      mode: mode,
      exercise: exercise,
      exerciseId: exerciseId ?? exercise.defaultExerciseId,
      direction: direction,
      failRule: rule,
      startRung: startRung,
      topRung: topRung,
      currentRung: firstRung,
      livesPerPlayer: lives,
      attemptStartedAt: DateTime.now(),
      players: roster,
      bodyWeight: bodyWeight,
      judged: judged,
    );

    _active = s;
    await _persist(s);
    _syncTicker();
    notifyListeners();
    return s;
  }

  // ── ПОПЫТКИ ─────────────────────────────────────────────────

  /// Закрыл ступень целиком.
  Future<void> completeAttempt() => _record(actual: targetReps, forced: null);

  /// Не добрал: фиксируем факт.
  Future<void> failAttempt(int actualReps) =>
      _record(actual: actualReps.clamp(0, targetReps), forced: null);

  /// Пропуск хода (компания).
  Future<void> skipTurn() => _record(
    actual: 0,
    forced: LadderAttemptResult.skipped,
  );

  Future<void> _record({
    required int actual,
    required LadderAttemptResult? forced,
  }) async {
    var s = _active;
    if (s == null || s.status != LadderStatus.running || s.isResting) return;

    final now = DateTime.now();
    final started = s.attemptStartedAt ?? now;
    final target = s.currentRung;
    final result = forced ??
        (actual >= target
            ? LadderAttemptResult.completed
            : LadderAttemptResult.partial);

    final player = s.currentPlayer;

    // 1. Пишем попытку
    final attempt = LadderAttempt(
      playerId: player.id,
      rung: target,
      targetReps: target,
      actualReps: actual,
      startedAt: started,
      endedAt: now,
      result: result,
    );
    var attempts = [...s.attempts, attempt];

    // 2. Обновляем игрока
    var players = [...s.players];
    final pi = s.currentPlayerIndex.clamp(0, players.length - 1);
    var p = players[pi].copyWith(
      totalReps: players[pi].totalReps + actual,
      bestRung: result == LadderAttemptResult.completed
          ? (target > players[pi].bestRung ? target : players[pi].bestRung)
          : players[pi].bestRung,
    );

    var finishNow = false;
    var retrySameRung = false;

    if (result != LadderAttemptResult.completed) {
      switch (s.failRule) {
        case LadderFailRule.stop:
          finishNow = true;
          break;
        case LadderFailRule.eliminate:
          p = p.copyWith(isOut: true);
          break;
        case LadderFailRule.lives:
          final left = p.lives - 1;
          p = p.copyWith(lives: left < 0 ? 0 : left);
          if (left <= 0) {
            p = p.copyWith(isOut: true);
          } else {
            retrySameRung = true;
          }
          break;
      }
    }
    players[pi] = p;

    s = s.copyWith(players: players, attempts: attempts);

    // 3. Компания: все выбыли → финиш
    if (s.isVersus && s.alivePlayers.length <= 1 &&
        result != LadderAttemptResult.completed) {
      finishNow = true;
    }
    if (s.isVersus && s.alivePlayers.isEmpty) finishNow = true;

    if (finishNow) {
      await _finish(s);
      return;
    }

    // 4. Куда дальше
    int nextRung = s.currentRung;
    int nextPlayer = s.currentPlayerIndex;
    bool turned = s.turned;
    bool roundFinished = true;

    if (s.isVersus) {
      final ni = LadderRules.nextPlayerIndex(s);
      if (ni == null) {
        await _finish(s);
        return;
      }
      roundFinished = LadderRules.roundFinished(s, ni);
      nextPlayer = ni;
      if (roundFinished && !retrySameRung) {
        final nr = LadderRules.nextRung(
          direction: s.direction,
          current: s.currentRung,
          startRung: s.startRung,
          topRung: s.topRung,
          turned: s.turned,
        );
        if (nr == null) {
          await _finish(s);
          return;
        }
        turned = LadderRules.shouldTurn(
          direction: s.direction,
          current: s.currentRung,
          topRung: s.topRung,
          turned: s.turned,
        );
        nextRung = nr;
      }
    } else if (!retrySameRung) {
      final nr = LadderRules.nextRung(
        direction: s.direction,
        current: s.currentRung,
        startRung: s.startRung,
        topRung: s.topRung,
        turned: s.turned,
      );
      if (nr == null) {
        await _finish(s);
        return;
      }
      turned = LadderRules.shouldTurn(
        direction: s.direction,
        current: s.currentRung,
        topRung: s.topRung,
        turned: s.turned,
      );
      nextRung = nr;
    }

    // 5. Отдых
    final rest = LadderRules.restAfter(
      ex: s.exercise,
      mode: s.mode,
      rung: s.currentRung,
      players: s.alivePlayers.length,
      roundFinished: roundFinished,
    );

    attempts = [
      ...attempts.sublist(0, attempts.length - 1),
      attempt.copyWith(restAfterSec: rest),
    ];

    final peak = attempts
        .where((a) => a.isCompleted)
        .fold<int>(0, (m, a) => a.rung > m ? a.rung : m);

    _active = s.copyWith(
      attempts: attempts,
      currentRung: nextRung,
      currentPlayerIndex: nextPlayer,
      turned: turned,
      restEndsAt: now.add(Duration(seconds: rest)),
      attemptStartedAt: now,
      peakRung: peak,
      totalReps: attempts.fold<int>(0, (sum, a) => sum + a.actualReps),
    );

    await _persist(_active!);
    notifyListeners();
  }

  // ── ПАУЗА / ВОЗОБНОВЛЕНИЕ ───────────────────────────────────

  Future<void> pause() async {
    final s = _active;
    if (s == null || s.status != LadderStatus.running) return;
    _active = s.copyWith(status: LadderStatus.paused, pausedAt: DateTime.now());
    await _persist(_active!);
    _syncTicker();
    notifyListeners();
  }

  Future<void> resume() async {
    final s = _active;
    if (s == null || s.pausedAt == null) return;
    final gap = DateTime.now().difference(s.pausedAt!);
    _active = s.copyWith(
      status: LadderStatus.running,
      clearPaused: true,
      restEndsAt: s.restEndsAt?.add(gap),
      attemptStartedAt: s.attemptStartedAt?.add(gap),
    );
    await _persist(_active!);
    _syncTicker();
    notifyListeners();
  }

  Future<void> finishNow({String? note}) async {
    final s = _active;
    if (s == null) return;
    await _finish(s, note: note);
  }

  Future<void> abort() async {
    final s = _active;
    if (s == null) return;
    final done = s.copyWith(
      status: LadderStatus.aborted,
      finishedAt: DateTime.now(),
      clearRest: true,
      clearPaused: true,
    );
    await _persist(done);
    _active = null;
    _syncTicker();
    notifyListeners();
  }

  Future<void> _finish(LadderSession s, {String? note}) async {
    final now = DateTime.now();
    final owner = s.owner;
    final ownerAttempts = s.attemptsOf(owner.id);
    final ownerReps = ownerAttempts.fold<int>(0, (a, b) => a + b.actualReps);

    final done = s.copyWith(
      status: LadderStatus.finished,
      finishedAt: now,
      clearRest: true,
      clearPaused: true,
      note: note,
      peakRung: s.isVersus
          ? s.players.fold<int>(0, (m, p) => p.bestRung > m ? p.bestRung : m)
          : owner.bestRung,
      totalReps: s.attempts.fold<int>(0, (a, b) => a + b.actualReps),
      durationSec: now.difference(s.createdAt).inSeconds,
      restSec: s.attempts.fold<int>(0, (a, b) => a + b.restAfterSec),
      workSec: s.attempts.fold<int>(0, (a, b) => a + b.durationSec),
      tonnage: LadderRules.tonnage(
        ex: s.exercise,
        reps: ownerReps,
        bodyWeight: s.bodyWeight,
      ),
      winnerId: LadderRules.winner(s),
    );

    await _persist(done);
    _active = null;
    _syncTicker();
    notifyListeners();
  }

  // ── СВЯЗЬ С ДНЕВНИКОМ ТРЕНИРОВОК ────────────────────────────

  /// Находит упражнение в базе пользователя или создаёт своё.
  Future<String> ensureExercise(
      FitnessProvider fitness,
      LadderExercise ex,
      ) async {
    for (final e in fitness.exercises) {
      final n = e.name.toLowerCase();
      if (ex.nameKeys.any(n.contains)) return e.id;
    }
    final byId = fitness.exercises.where((e) => e.id == ex.defaultExerciseId);
    if (byId.isNotEmpty) return byId.first.id;

    final created = await fitness.addExercise(
      name: ex.title,
      description: 'Лесенка · ${ex.title.toLowerCase()} с собственным весом',
      muscleGroups: ex.muscles,
      exerciseType: ExerciseType.bodyweight,
      defaultFormat: ExerciseFormat.setsReps,
    );
    return created.id;
  }

  /// Пишет лесенку в дневник через существующий шов провайдера.
  /// Только повторы владельца телефона — чужие не влияют на его цели.
  Future<WorkoutLog?> saveToDiary(
      FitnessProvider fitness,
      String sessionId,
      ) async {
    final i = _sessions.indexWhere((s) => s.id == sessionId);
    if (i == -1) return null;
    var s = _sessions[i];
    if (s.fitnessLogId != null) return null;

    final exId = await ensureExercise(fitness, s.exercise);
    final owner = s.owner;
    final mine = s.attemptsOf(owner.id).where((a) => a.actualReps > 0).toList();
    if (mine.isEmpty) return null;

    final load = LadderRules.load(s.exercise, s.bodyWeight);
    final sets = <ExerciseSet>[];
    for (var k = 0; k < mine.length; k++) {
      final a = mine[k];
      sets.add(ExerciseSet(
        setNumber: k + 1,
        reps: a.actualReps,
        weight: load,
        status: SetStatus.completed,
        restSeconds: a.restAfterSec,
        notes: a.isCompleted ? 'Ступень ${a.rung}' : 'Ступень ${a.rung} · недобор',
      ));
    }

    final reps = mine.fold<int>(0, (sum, a) => sum + a.actualReps);
    final tonnage = load * reps;
    final workSec = mine.fold<int>(0, (sum, a) => sum + a.durationSec);

    final log = WorkoutLog(
      id: _uuid.v4(),
      date: s.createdAt,
      programId: null, // не трогаем активную программу
      dayNumber: null,
      status: WorkoutDayStatus.completed,
      comment: 'Лесенка · ${s.exercise.title} · пик ${s.peakRung}',
      startTime: s.createdAt,
      endTime: s.finishedAt ?? DateTime.now(),
      exercisesLog: [
        WorkoutExercise(
          id: _uuid.v4(),
          exerciseId: exId,
          order: 0,
          sets: sets,
          format: ExerciseFormat.setsReps,
        ),
      ],
      totalRestTime: Duration(seconds: s.restSec),
      totalVolume: tonnage,
      totalByMetric: {
        'kg': tonnage,
        'reps': reps.toDouble(),
        'sec': workSec.toDouble(),
      },
      bodyWeight: s.bodyWeight?.toStringAsFixed(1),
    );

    await fitness.saveWorkoutLogDirect(log);

    s = s.copyWith(fitnessLogId: log.id, exerciseId: exId);
    await _persist(s);
    notifyListeners();
    return log;
  }

  Future<void> deleteSession(String id) async {
    await _db.delete('ladder_sessions', where: 'id = ?', whereArgs: [id]);
    _sessions.removeWhere((s) => s.id == id);
    if (_active?.id == id) {
      _active = null;
      _syncTicker();
    }
    notifyListeners();
  }

  // ── СТАТИСТИКА ──────────────────────────────────────────────

  List<LadderSession> history({LadderExercise? exercise, int? limit}) {
    var list = _sessions.where((s) => s.isFinished).toList();
    if (exercise != null) {
      list = list.where((s) => s.exercise == exercise).toList();
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return limit != null && list.length > limit
        ? list.sublist(0, limit)
        : list;
  }

  LadderSession? bestSession(LadderExercise exercise) {
    final list = history(exercise: exercise);
    if (list.isEmpty) return null;
    return list.reduce((a, b) => a.peakRung >= b.peakRung ? a : b);
  }

  LadderExerciseStats statsFor(LadderExercise exercise) {
    final list = history(exercise: exercise);
    if (list.isEmpty) return LadderExerciseStats(exercise: exercise);

    final best = bestSession(exercise)!;
    final peaks = list.map((s) => s.peakRung).toList();

    return LadderExerciseStats(
      exercise: exercise,
      bestRung: best.peakRung,
      bestAt: best.createdAt,
      sessions: list.length,
      totalReps: list.fold<int>(0, (s, x) => s + x.ownerReps),
      tonnage: list.fold<double>(0, (s, x) => s + x.tonnage),
      avgPeak: (peaks.reduce((a, b) => a + b) / peaks.length).round(),
      lastPeak: list.first.peakRung,
      lastAt: list.first.createdAt,
    );
  }

  int get totalRepsAll =>
      history().fold<int>(0, (s, x) => s + x.ownerReps);

  int repsInLastDays(int days) {
    final from = DateTime.now().subtract(Duration(days: days));
    return history()
        .where((s) => s.createdAt.isAfter(from))
        .fold<int>(0, (s, x) => s + x.ownerReps);
  }

  /// Серия дней подряд с лесенкой (сегодня или вчера — старт серии).
  int get streakDays {
    final days = history()
        .map((s) => DateTime(s.createdAt.year, s.createdAt.month, s.createdAt.day))
        .toSet();
    if (days.isEmpty) return 0;

    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Пропустить остаток отдыха — подход начинается сразу.
  Future<void> skipRest() async {
    final s = _active;
    if (s == null || s.restEndsAt == null) return;
    _active = s.copyWith(
      clearRest: true,
      attemptStartedAt: DateTime.now(),
    );
    await _persist(_active!);
    notifyListeners();
  }

  /// Рейтинг участников компании по всем завершённым сессиям.
  List<LadderRank> leaderboard() {
    final map = <String, LadderRank>{};
    for (final s in history()) {
      if (!s.isVersus) continue;
      for (final p in s.players) {
        final key = p.name.trim().toLowerCase();
        final prev = map[key];
        map[key] = LadderRank(
          name: p.name,
          emoji: p.emoji,
          color: p.color,
          games: (prev?.games ?? 0) + 1,
          wins: (prev?.wins ?? 0) + (s.winnerId == p.id ? 1 : 0),
          totalReps: (prev?.totalReps ?? 0) + p.totalReps,
          bestRung: p.bestRung > (prev?.bestRung ?? 0)
              ? p.bestRung
              : (prev?.bestRung ?? 0),
        );
      }
    }
    final list = map.values.toList()
      ..sort((a, b) {
        final d = b.wins.compareTo(a.wins);
        if (d != 0) return d;
        return b.totalReps.compareTo(a.totalReps);
      });
    return list;
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }
}
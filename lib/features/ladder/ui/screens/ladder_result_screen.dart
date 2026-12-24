// features/ladder/ui/screens/ladder_result_screen.dart
//
// ZAL LIFE — LADDER / THE ASCENT
// RESULT EDITION 02
//
// Editorial Athlete.
// Warm paper / Graphite / Signal red.
//
// Сохранено:
// — Сохранение тренировки в дневник
// — Повтор с исходными настройками
// — Определение личного рекорда
// — Результаты Versus и таблица участников
// — История всех попыток
// — Переход к аналитике
// — Все исходные вызовы LadderProvider

import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../fitness/providers/fitness_provider.dart';
import '../../models/ladder_models.dart';
import '../../providers/ladder_provider.dart';
import '../ladder_ui.dart';
import 'ladder_session_screen.dart';
import 'ladder_setup_screen.dart';
import 'ladder_stats_screen.dart';

class LadderResultScreen extends StatefulWidget {
  final String sessionId;

  const LadderResultScreen({
    super.key,
    required this.sessionId,
  });

  @override
  State<LadderResultScreen> createState() =>
      _LadderResultScreenState();
}

class _LadderResultScreenState extends State<LadderResultScreen>
    with SingleTickerProviderStateMixin {
  bool _saving = false;

  late final AnimationController _entrance;

  static const Color _bg = Color(0xFFF3F1EB);
  static const Color _paper = Color(0xFFFCFBF8);
  static const Color _ink = Color(0xFF191A1C);
  static const Color _muted = Color(0xFF85847F);
  static const Color _line = Color(0xFFE0DDD5);

  static const Color _red = Color(0xFFE94335);
  static const Color _redSoft = Color(0xFFF8E7E3);

  static const Color _green = Color(0xFF527A60);
  static const Color _greenSoft = Color(0xFFE7EEE7);

  static const Color _graphite = Color(0xFF202124);
  static const Color _graphite2 = Color(0xFF292A2D);

  @override
  void initState() {
    super.initState();

    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  LadderSession? _session(LadderProvider provider) {
    for (final session in provider.sessions) {
      if (session.id == widget.sessionId) {
        return session;
      }
    }
    return null;
  }

  LadderPlayer? _winner(LadderSession session) {
    if (session.winnerId == null) return null;

    for (final player in session.players) {
      if (player.id == session.winnerId) {
        return player;
      }
    }

    return null;
  }

  // ═══════════════════════════════════════════════════════════════════
  // SAVE TO DIARY
  // ═══════════════════════════════════════════════════════════════════

  Future<void> _saveToDiary(LadderSession session) async {
    if (_saving || session.fitnessLogId != null) return;

    setState(() => _saving = true);
    HapticFeedback.mediumImpact();

    final ladder = context.read<LadderProvider>();
    final fitness = context.read<FitnessProvider>();

    try {
      final log = await ladder.saveToDiary(fitness, session.id);

      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              log != null
                  ? 'Тренировка добавлена в дневник'
                  : 'Нет закрытых повторов для записи',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            backgroundColor: log != null ? _green : _red,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        );
    } catch (_) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось сохранить тренировку'),
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // REPEAT SESSION
  // ═══════════════════════════════════════════════════════════════════

  Future<void> _again(LadderSession session) async {
    HapticFeedback.mediumImpact();

    final ladder = context.read<LadderProvider>();
    final fitness = context.read<FitnessProvider>();

    try {
      final fresh = await ladder.start(
        exercise: session.exercise,
        mode: session.mode,
        players: session.players.map((player) {
          return LadderPlayer(
            id: player.id,
            name: player.name,
            emoji: player.emoji,
            colorValue: player.colorValue,
            order: player.order,
            lives: session.livesPerPlayer,
          );
        }).toList(),
        direction: session.direction,
        failRule: session.failRule,
        startRung: session.startRung,
        topRung: session.topRung,
        lives: session.livesPerPlayer,
        exerciseId: session.exerciseId,
        bodyWeight:
        fitness.profile?.currentWeight ?? session.bodyWeight,
        judged: session.judged,
      );

      if (!mounted) return;

      await ladderReplace(
        context,
        LadderSessionScreen(sessionId: fresh.id),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось запустить новую тренировку'),
        ),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final ladder = context.watch<LadderProvider>();
    final session = _session(ladder);

    if (session == null) {
      return Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: LadderEmptyState(
            icon: Icons.stairs_rounded,
            title: 'Сессия не найдена',
            subtitle: 'Возможно, она была удалена из истории.',
            action: LadderGhostButton(
              label: 'К НАСТРОЙКЕ',
              icon: Icons.tune_rounded,
              onTap: () => ladderReplace(
                context,
                const LadderSetupScreen(),
              ),
            ),
          ),
        ),
      );
    }

    final best = ladder.bestSession(session.exercise);

    final isRecord = best != null &&
        best.id == session.id &&
        session.peakRung > 0;

    final winner = _winner(session);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: _bg,
        systemNavigationBarColor: _bg,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Column(
            children: [
              _topBar(session),

              Expanded(
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _entrance,
                    curve: Curves.easeOut,
                  ),
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .025),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(
                        parent: _entrance,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        22,
                        17,
                        22,
                        34,
                      ),
                      children: [
                        _editorialIntro(session, isRecord),

                        const SizedBox(height: 27),

                        _resultHero(session, isRecord),

                        if (session.isVersus) ...[
                          const SizedBox(height: 39),
                          _winnerSection(session, winner),
                          const SizedBox(height: 35),
                          _playersSection(session),
                        ],

                        const SizedBox(height: 40),

                        _attemptsSection(session),

                        const SizedBox(height: 36),

                        _diaryAction(session),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: _secondaryAction(
                                label: 'ЕЩЁ РАЗ',
                                icon: Icons.replay_rounded,
                                onTap: () => _again(session),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _secondaryAction(
                                label: 'ГОТОВО',
                                icon: Icons.arrow_forward_rounded,
                                onTap: () => Navigator.pop(context),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        _bottomNavigation(),

                        const SizedBox(height: 15),

                        const Text(
                          'ZAL LIFE  /  PERFORMANCE ARCHIVE',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _muted,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // TOP BAR
  // ═══════════════════════════════════════════════════════════════════

  Widget _topBar(LadderSession session) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(21, 9, 21, 8),
      child: Row(
        children: [
          _roundAction(
            Icons.close_rounded,
                () => Navigator.pop(context),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TRAINING JOURNAL',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 8,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  lDateTime(session.createdAt),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          _roundAction(
            Icons.insights_rounded,
                () => ladderPush(
              context,
              const LadderStatsScreen(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundAction(IconData icon, VoidCallback onTap) {
    return Material(
      color: _paper,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 41,
          height: 41,
          child: Icon(
            icon,
            size: 18,
            color: _ink,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // EDITORIAL INTRO
  // ═══════════════════════════════════════════════════════════════════

  Widget _editorialIntro(
      LadderSession session,
      bool isRecord,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: _red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'PROTOCOL COMPLETED',
              style: TextStyle(
                color: _red,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.9,
              ),
            ),
            const Spacer(),
            if (isRecord)
              const Text(
                'NEW PERSONAL BEST',
                style: TextStyle(
                  color: _red,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .7,
                ),
              ),
          ],
        ),
        const SizedBox(height: 19),
        Text(
          isRecord ? 'ТЫ ПОДНЯЛ\nПЛАНКУ.' : 'РАБОТА\nСДЕЛАНА.',
          style: const TextStyle(
            color: _ink,
            fontSize: 43,
            height: .91,
            fontWeight: FontWeight.w900,
            letterSpacing: -2.6,
          ),
        ),
        const SizedBox(height: 13),
        Text(
          isRecord
              ? 'Новый личный рекорд. Это твоя новая точка отсчёта.'
              : 'Каждая ступень осталась позади. Вот что ты сделал.',
          style: const TextStyle(
            color: _muted,
            fontSize: 12,
            height: 1.55,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // RESULT HERO
  // ═══════════════════════════════════════════════════════════════════

  Widget _resultHero(
      LadderSession session,
      bool isRecord,
      ) {
    return Container(
      color: _graphite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 19, 20, 0),
            child: Row(
              children: [
                Text(
                  session.exercise.title.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFFB7B6B1),
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const Spacer(),
                Text(
                  session.mode.title.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFFB7B6B1),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 25, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'ТВОЙ МАКСИМУМ',
                        style: TextStyle(
                          color: Color(0xFFAAA9A4),
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${session.peakRung}',
                                style: const TextStyle(
                                  color: _paper,
                                  fontSize: 105,
                                  height: .95,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -7,
                                  fontFeatures: [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          const Text(
                            'СТУПЕНЬ',
                            style: TextStyle(
                              color: _red,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 5),
                SizedBox(
                  width: 100,
                  height: 112,
                  child: CustomPaint(
                    painter: _ResultStairsPainter(
                      peak: session.peakRung,
                      accent: _red,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 21),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      isRecord ? 'PERSONAL BEST' : 'SESSION RESULT',
                      style: const TextStyle(
                        color: Color(0xFFAAA9A4),
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const Spacer(),
                    if (isRecord)
                      const Icon(
                        Icons.arrow_upward_rounded,
                        color: _red,
                        size: 16,
                      ),
                  ],
                ),
                const SizedBox(height: 11),
                Container(
                  height: 3,
                  color: const Color(0xFF393A3D),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor:
                    (session.peakRung / 20).clamp(0.0, 1.0),
                    child: Container(color: _red),
                  ),
                ),
                const SizedBox(height: 21),
                Row(
                  children: [
                    Expanded(
                      child: _heroMetric(
                        'ПОВТОРЫ',
                        '${session.ownerReps}',
                      ),
                    ),
                    Expanded(
                      child: _heroMetric(
                        'ВРЕМЯ',
                        lDurShort(session.durationSec),
                      ),
                    ),
                    Expanded(
                      child: _heroMetric(
                        'ОТДЫХ',
                        lDurShort(session.restSec),
                      ),
                    ),
                    Expanded(
                      child: _heroMetric(
                        'ТОННАЖ',
                        _tonnage(session.tonnage),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Container(
            height: 4,
            color: _red,
          ),
        ],
      ),
    );
  }

  String _tonnage(double value) {
    if (value <= 0) return '—';

    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}т';
    }

    return '${value.round()}кг';
  }

  Widget _heroMetric(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _paper,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: -.5,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF92918D),
              fontSize: 7,
              fontWeight: FontWeight.w900,
              letterSpacing: .6,
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // VERSUS WINNER
  // ═══════════════════════════════════════════════════════════════════

  Widget _winnerSection(
      LadderSession session,
      LadderPlayer? winner,
      ) {
    final draw = winner == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Победитель', '01 / VERSUS'),
        const SizedBox(height: 16),
        Container(
          color: draw ? const Color(0xFFECE8DF) : _greenSoft,
          padding: const EdgeInsets.fromLTRB(17, 18, 17, 18),
          child: Row(
            children: [
              Container(
                width: 49,
                height: 49,
                decoration: const BoxDecoration(
                  color: _paper,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  draw
                      ? Icons.handshake_rounded
                      : Icons.emoji_events_rounded,
                  color: draw ? _red : _green,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      draw ? 'РАВНАЯ БОРЬБА' : 'ПОБЕДИТЕЛЬ',
                      style: TextStyle(
                        color: draw ? _red : _green,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      draw ? 'Ничья' : '${winner.emoji} ${winner.name}',
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.7,
                      ),
                    ),
                    if (!draw) ...[
                      const SizedBox(height: 3),
                      Text(
                        'Личный максимум: ${winner.bestRung}',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!draw)
                const Icon(
                  Icons.arrow_upward_rounded,
                  color: _green,
                  size: 23,
                ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // PLAYERS RANKING
  // ═══════════════════════════════════════════════════════════════════

  Widget _playersSection(LadderSession session) {
    final sorted = [...session.players]..sort((a, b) {
      if (a.id == session.winnerId) return -1;
      if (b.id == session.winnerId) return 1;

      final rungDifference = b.bestRung.compareTo(a.bestRung);

      return rungDifference != 0
          ? rungDifference
          : b.totalReps.compareTo(a.totalReps);
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('Таблица участников', '02 / RANKING'),
        const SizedBox(height: 13),
        Container(height: 1, color: _ink),
        for (int i = 0; i < sorted.length; i++) ...[
          _playerRow(sorted[i], i),
          Container(height: 1, color: _line),
        ],
        Container(height: 1, color: _ink),
      ],
    );
  }

  Widget _playerRow(LadderPlayer player, int index) {
    final isWinner = player.id == _winnerIdForCurrentSession();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 15),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '${index + 1}'.padLeft(2, '0'),
              style: TextStyle(
                color: isWinner ? _red : _muted,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(
            player.emoji,
            style: const TextStyle(fontSize: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.isOwner ? '${player.name} · ты' : player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${player.totalReps} повторений',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${player.bestRung}',
            style: TextStyle(
              color: isWinner ? _red : _ink,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 5),
          const Text(
            'ПИК',
            style: TextStyle(
              color: _muted,
              fontSize: 8,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  String? _currentWinnerId;

  String? _winnerIdForCurrentSession() => _currentWinnerId;

  // ═══════════════════════════════════════════════════════════════════
  // ATTEMPTS
  // ═══════════════════════════════════════════════════════════════════

  Widget _attemptsSection(LadderSession session) {
    final mine = session.isVersus
        ? session.attemptsOf(session.owner.id)
        : session.attempts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
          'Твоя дистанция',
          session.isVersus ? '03 / PROGRESSION' : '01 / PROGRESSION',
        ),
        const SizedBox(height: 8),
        const Text(
          'Каждая ступень. Каждый результат. Без пропусков в истории.',
          style: TextStyle(
            color: _muted,
            fontSize: 11,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        if (mine.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Text(
              'Подходов не было',
              style: TextStyle(color: _muted),
            ),
          )
        else
          _attemptTimeline(mine),
      ],
    );
  }

  Widget _attemptTimeline(List<LadderAttempt> attempts) {
    return Column(
      children: [
        Row(
          children: [
            const Text(
              'ПОСЛЕДОВАТЕЛЬНОСТЬ',
              style: TextStyle(
                color: _muted,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            const Spacer(),
            Text(
              '${attempts.length} ПОДХОДОВ',
              style: const TextStyle(
                color: _red,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        Container(height: 1, color: _ink),
        for (int i = 0; i < attempts.length; i++) ...[
          _attemptRow(attempts[i], i),
          Container(height: 1, color: _line),
        ],
      ],
    );
  }

  Widget _attemptRow(LadderAttempt attempt, int index) {
    final skipped = attempt.result == LadderAttemptResult.skipped;
    final success = attempt.isCompleted;

    final color = skipped
        ? _muted
        : success
        ? _green
        : _red;

    final status = skipped
        ? 'ПРОПУСК'
        : success
        ? 'ЗАЧТЕНО'
        : 'НЕ ВЫПОЛНЕНО';

    final actual = skipped
        ? '—'
        : '${attempt.actualReps}/${attempt.targetReps}';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 29,
            child: Text(
              '${index + 1}'.padLeft(2, '0'),
              style: const TextStyle(
                color: _muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Container(
            width: 35,
            height: 35,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Text(
              '${attempt.rung}',
              style: TextStyle(
                color: color,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'СТУПЕНЬ ${attempt.rung}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .8,
                  ),
                ),
              ],
            ),
          ),
          Text(
            actual,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            skipped
                ? Icons.remove_rounded
                : success
                ? Icons.check_rounded
                : Icons.close_rounded,
            color: color,
            size: 17,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // SECTION HEADER
  // ═══════════════════════════════════════════════════════════════════

  Widget _sectionHeader(String title, String index) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
        ),
        Text(
          index,
          style: const TextStyle(
            color: _muted,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // DIARY ACTION
  // ═══════════════════════════════════════════════════════════════════

  Widget _diaryAction(LadderSession session) {
    final saved = session.fitnessLogId != null;

    return Material(
      color: saved ? _greenSoft : _red,
      child: InkWell(
        onTap: saved || _saving
            ? null
            : () => _saveToDiary(session),
        child: SizedBox(
          height: 59,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_saving)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              else
                Icon(
                  saved
                      ? Icons.check_circle_rounded
                      : Icons.bookmark_add_rounded,
                  color: saved ? _green : Colors.white,
                  size: 19,
                ),
              const SizedBox(width: 10),
              Text(
                saved
                    ? 'УЖЕ В ДНЕВНИКЕ'
                    : _saving
                    ? 'СОХРАНЯЕМ…'
                    : 'СОХРАНИТЬ В ДНЕВНИК',
                style: TextStyle(
                  color: saved ? _green : Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .9,
                ),
              ),
              const SizedBox(width: 8),
              if (!saved && !_saving)
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
                  size: 17,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // SECONDARY ACTIONS
  // ═══════════════════════════════════════════════════════════════════

  Widget _secondaryAction({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _paper,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 52,
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: _ink, width: 1.5),
              bottom: BorderSide(color: _line),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: _ink),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomNavigation() {
    return Center(
      child: TextButton.icon(
        onPressed: () => ladderPush(
          context,
          const LadderStatsScreen(),
        ),
        icon: const Icon(
          Icons.insights_rounded,
          color: _red,
          size: 16,
        ),
        label: const Text(
          'ОТКРЫТЬ АНАЛИТИКУ ЛЕСЕНКИ',
          style: TextStyle(
            color: _ink,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: .8,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// RESULT STAIRCASE — EDITORIAL GRAPHIC
// ═══════════════════════════════════════════════════════════════════════

class _ResultStairsPainter extends CustomPainter {
  final int peak;
  final Color accent;

  const _ResultStairsPainter({
    required this.peak,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const count = 8;
    const gap = 3.5;

    final stepWidth = (size.width - gap * (count - 1)) / count;

    final base = size.height - 4;
    final maxHeight = size.height * .88;
    final stepHeight = maxHeight / count;

    final reachedCount = peak.clamp(0, count);

    for (int i = 0; i < count; i++) {
      final x = i * (stepWidth + gap);
      final height = (i + 1) * stepHeight;
      final y = base - height;

      final reached = i < reachedCount;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, stepWidth, height),
        const Radius.circular(2),
      );

      canvas.drawRRect(
        rect,
        Paint()
          ..color = reached
              ? accent
              : const Color(0xFF44464A),
      );

      if (reached) {
        canvas.drawRect(
          Rect.fromLTWH(x, y, stepWidth, 2),
          Paint()
            ..color = Colors.white.withValues(alpha: .45),
        );
      }
    }

    if (reachedCount > 0) {
      final index = reachedCount - 1;
      final x = index * (stepWidth + gap);
      final height = (index + 1) * stepHeight;

      final marker = Offset(
        x + stepWidth / 2,
        base - height - 7,
      );

      canvas.drawCircle(
        marker,
        5,
        Paint()..color = accent.withValues(alpha: .22),
      );

      canvas.drawCircle(
        marker,
        2.5,
        Paint()..color = accent,
      );
    }

    canvas.drawLine(
      Offset(0, base + 2),
      Offset(size.width, base + 2),
      Paint()
        ..color = const Color(0xFF66676A)
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(
      covariant _ResultStairsPainter oldDelegate,
      ) {
    return oldDelegate.peak != peak ||
        oldDelegate.accent != accent;
  }
}
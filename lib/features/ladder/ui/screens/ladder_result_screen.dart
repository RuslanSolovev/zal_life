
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

  static const _bg = Color(0xFFF5F5F0);
  static const _paper = Color(0xFFFFFFFF);
  static const _ink = Color(0xFF202C25);
  static const _muted = Color(0xFF899187);
  static const _line = Color(0xFFE6E9E1);
  static const _forest = Color(0xFF45654D);
  static const _sage = Color(0xFF77977A);
  static const _peach = Color(0xFFC47B5D);

  @override
  void initState() {
    super.initState();

    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  LadderSession? _session(LadderProvider p) {
    for (final s in p.sessions) {
      if (s.id == widget.sessionId) return s;
    }
    return null;
  }

  Future<void> _saveToDiary(LadderSession s) async {
    if (_saving || s.fitnessLogId != null) return;

    setState(() => _saving = true);
    HapticFeedback.mediumImpact();

    final ladder = context.read<LadderProvider>();
    final fitness = context.read<FitnessProvider>();

    try {
      final log = await ladder.saveToDiary(fitness, s.id);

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
                fontWeight: FontWeight.w700,
              ),
            ),
            backgroundColor: log != null ? _forest : _peach,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось сохранить тренировку'),
        ),
      );
    }
  }

  Future<void> _again(LadderSession s) async {
    HapticFeedback.mediumImpact();

    final ladder = context.read<LadderProvider>();
    final fitness = context.read<FitnessProvider>();

    final fresh = await ladder.start(
      exercise: s.exercise,
      mode: s.mode,
      players: s.players.map((p) {
        return LadderPlayer(
          id: p.id,
          name: p.name,
          emoji: p.emoji,
          colorValue: p.colorValue,
          order: p.order,
          lives: s.livesPerPlayer,
        );
      }).toList(),
      direction: s.direction,
      failRule: s.failRule,
      startRung: s.startRung,
      topRung: s.topRung,
      lives: s.livesPerPlayer,
      exerciseId: s.exerciseId,
      bodyWeight: fitness.profile?.currentWeight ?? s.bodyWeight,
      judged: s.judged,
    );

    if (!mounted) return;

    await ladderReplace(
      context,
      LadderSessionScreen(sessionId: fresh.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ladder = context.watch<LadderProvider>();
    final s = _session(ladder);

    if (s == null) {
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

    final best = ladder.bestSession(s.exercise);
    final isRecord =
        best != null && best.id == s.id && s.peakRung > 0;

    final accent = _exerciseColor(s.exercise.accent);

    final winner = s.winnerId == null
        ? null
        : s.players.where((p) => p.id == s.winnerId).firstOrNull;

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
              _topBar(s),

              Expanded(
                child: FadeTransition(
                  opacity: CurvedAnimation(
                    parent: _entrance,
                    curve: Curves.easeOut,
                  ),
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .035),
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
                        18, 8, 18, 30,
                      ),
                      children: [
                        _hero(s, accent, isRecord),

                        if (s.isVersus) ...[
                          const SizedBox(height: 27),
                          _winnerCard(s, winner),
                          const SizedBox(height: 27),
                          _sectionHeader(
                            'Участники',
                            '01 / RANKING',
                          ),
                          const SizedBox(height: 13),
                          _playersTable(s),
                        ],

                        const SizedBox(height: 29),

                        _sectionHeader(
                          'Твоя дистанция',
                          '02 / PROGRESSION',
                        ),

                        const SizedBox(height: 13),

                        _attemptsList(s),

                        const SizedBox(height: 25),

                        _diaryButton(s),

                        const SizedBox(height: 10),

                        Row(
                          children: [
                            Expanded(
                              child: _secondaryButton(
                                label: 'ЕЩЁ РАЗ',
                                icon: Icons.replay_rounded,
                                onTap: () => _again(s),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _secondaryButton(
                                label: 'ГОТОВО',
                                icon: Icons.check_rounded,
                                onTap: () => Navigator.pop(context),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 17),

                        Text(
                          'В дневник уходят только повторы первого '
                              'участника — они же двигают цели '
                              '«свой вес» и тоннаж.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _muted,
                            fontSize: 9.5,
                            height: 1.5,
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

  // ─────────────────────────────────────────────────────────────
  // TOP BAR
  // ─────────────────────────────────────────────────────────────

  Widget _topBar(LadderSession s) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 9, 18, 9),
      child: Row(
        children: [
          _roundAction(
            Icons.close_rounded,
                () => Navigator.pop(context),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TRAINING JOURNAL',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 8,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  lDateTime(s.createdAt),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 19,
            color: _ink,
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // HERO RESULT
  // ─────────────────────────────────────────────────────────────

  Widget _hero(
      LadderSession s,
      Color accent,
      bool isRecord,
      ) {
    return Container(
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: _forest.withValues(alpha: .045),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(
          children: [
            Positioned(
              right: -40,
              top: -50,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: .13),
                      accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(
                20, 20, 20, 19,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: .11),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          s.exercise.emoji,
                          style: const TextStyle(fontSize: 21),
                        ),
                      ),

                      const SizedBox(width: 11),

                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.exercise.title,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${s.mode.title} · ${s.direction.title}'
                                  '${s.judged ? ' · судья' : ''}',
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (isRecord)
                        _recordBadge(),
                    ],
                  ),

                  const SizedBox(height: 25),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'ТВОЙ РЕЗУЛЬТАТ',
                              style: TextStyle(
                                color: _muted,
                                fontSize: 8,
                                letterSpacing: 1.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '${s.peakRung}',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 78,
                                    height: .98,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -5,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Flexible(
                                  child: Text(
                                    'СТУПЕНЬ',
                                    style: TextStyle(
                                      color: _muted,
                                      fontSize: 9,
                                      letterSpacing: 1,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      SizedBox(
                        width: 108,
                        height: 105,
                        child: CustomPaint(
                          painter: _ResultStairsPainter(
                            peak: s.peakRung,
                            accent: accent,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 19),

                  _progressLine(s.peakRung),

                  const SizedBox(height: 20),

                  Container(height: 1, color: _line),

                  const SizedBox(height: 17),

                  Row(
                    children: [
                      Expanded(
                        child: _metric(
                          'ПОВТОРЫ',
                          '${s.ownerReps}',
                          Icons.repeat_rounded,
                        ),
                      ),
                      Expanded(
                        child: _metric(
                          'ВРЕМЯ',
                          lDurShort(s.durationSec),
                          Icons.timer_outlined,
                        ),
                      ),
                      Expanded(
                        child: _metric(
                          'ОТДЫХ',
                          lDurShort(s.restSec),
                          Icons.hourglass_bottom_rounded,
                        ),
                      ),
                      Expanded(
                        child: _metric(
                          'ТОННАЖ',
                          s.tonnage <= 0
                              ? '—'
                              : s.tonnage >= 1000
                              ? '${(s.tonnage / 1000).toStringAsFixed(1)}т'
                              : '${s.tonnage.round()}кг',
                          Icons.fitness_center_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recordBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF5E9D7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.emoji_events_rounded,
            color: Color(0xFFB07B3D),
            size: 13,
          ),
          SizedBox(width: 5),
          Text(
            'РЕКОРД',
            style: TextStyle(
              color: Color(0xFF98672F),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: .5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressLine(int peak) {
    final value = (peak / 20).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'ДОСТИГНУТАЯ ВЫСОТА',
              style: TextStyle(
                color: _muted,
                fontSize: 8,
                letterSpacing: 1,
                fontWeight: FontWeight.w900,
              ),
            ),
            const Spacer(),
            Text(
              '$peak',
              style: const TextStyle(
                color: _ink,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            backgroundColor: const Color(0xFFEAEDE6),
            valueColor: const AlwaysStoppedAnimation(_forest),
          ),
        ),
      ],
    );
  }

  Widget _metric(
      String label,
      String value,
      IconData icon,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: const Color(0xFF92A092),
          size: 14,
        ),
        const SizedBox(height: 7),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              color: _ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: -.5,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          style: const TextStyle(
            color: _muted,
            fontSize: 7,
            letterSpacing: .7,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // VERSUS
  // ─────────────────────────────────────────────────────────────

  Widget _winnerCard(
      LadderSession s,
      LadderPlayer? winner,
      ) {
    final draw = winner == null;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: draw
            ? const Color(0xFFF3ECE5)
            : const Color(0xFFE9F0E7),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _paper.withValues(alpha: .85),
              shape: BoxShape.circle,
            ),
            child: Icon(
              draw
                  ? Icons.handshake_rounded
                  : Icons.emoji_events_rounded,
              color: draw ? _peach : _forest,
              size: 24,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  draw ? 'РАВНАЯ БОРЬБА' : 'ПОБЕДИТЕЛЬ',
                  style: TextStyle(
                    color: draw ? _peach : _forest,
                    fontSize: 8,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  draw
                      ? 'Ничья'
                      : '${winner.emoji} ${winner.name}',
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                  ),
                ),
                if (!draw)
                  Text(
                    'Пик ${winner.bestRung}',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _playersTable(LadderSession s) {
    final sorted = [...s.players]..sort((a, b) {
      if (a.id == s.winnerId) return -1;
      if (b.id == s.winnerId) return 1;

      final d = b.bestRung.compareTo(a.bestRung);

      return d != 0
          ? d
          : b.totalReps.compareTo(a.totalReps);
    });

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          for (int i = 0; i < sorted.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 18,
                endIndent: 18,
                color: _line,
              ),

            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 13,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 25,
                    child: Text(
                      '${i + 1}'.padLeft(2, '0'),
                      style: TextStyle(
                        color: i == 0 ? _forest : _muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),

                  Text(
                    sorted[i].emoji,
                    style: const TextStyle(fontSize: 19),
                  ),

                  const SizedBox(width: 11),

                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          sorted[i].isOwner
                              ? '${sorted[i].name} · ты'
                              : sorted[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${sorted[i].totalReps} повторений',
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Text(
                    '${sorted[i].bestRung}',
                    style: const TextStyle(
                      color: _forest,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),

                  const SizedBox(width: 5),

                  const Text(
                    'пик',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ATTEMPTS
  // ─────────────────────────────────────────────────────────────

  Widget _attemptsList(LadderSession s) {
    final mine = s.isVersus
        ? s.attemptsOf(s.owner.id)
        : s.attempts;

    if (mine.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: _paper,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Text(
          'Подходов не было',
          style: TextStyle(color: _muted),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(15, 17, 15, 17),
      decoration: BoxDecoration(
        color: _paper,
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'ПОСЛЕДОВАТЕЛЬНОСТЬ',
                style: TextStyle(
                  color: _muted,
                  fontSize: 8,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                '${mine.length} подходов',
                style: const TextStyle(
                  color: _muted,
                  fontSize: 9,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Wrap(
            spacing: 9,
            runSpacing: 11,
            children: mine.map((a) {
              final ok = a.isCompleted;
              final skipped =
                  a.result == LadderAttemptResult.skipped;

              final color = skipped
                  ? _muted
                  : ok
                  ? _forest
                  : const Color(0xFFB56F58);

              return SizedBox(
                width: 57,
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: ok
                            ? const Color(0xFFEAF1E7)
                            : skipped
                            ? const Color(0xFFF0F0EC)
                            : const Color(0xFFF6EAE5),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: color.withValues(alpha: .2),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          Text(
                            '${a.rung}',
                            style: TextStyle(
                              color: color,
                              fontSize: 17,
                              height: 1,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Icon(
                            skipped
                                ? Icons.remove_rounded
                                : ok
                                ? Icons.check_rounded
                                : Icons.close_rounded,
                            color: color,
                            size: 11,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      skipped
                          ? 'пропуск'
                          : '${a.actualReps}/${a.targetReps}',
                      maxLines: 1,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // SECTION HEADERS / BUTTONS
  // ─────────────────────────────────────────────────────────────

  Widget _sectionHeader(String title, String index) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 21,
              fontWeight: FontWeight.w900,
              letterSpacing: -.8,
            ),
          ),
        ),
        Text(
          index,
          style: const TextStyle(
            color: _muted,
            fontSize: 8,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _diaryButton(LadderSession s) {
    final saved = s.fitnessLogId != null;

    return SizedBox(
      height: 54,
      child: Material(
        color: saved
            ? const Color(0xFFE8EFE5)
            : _forest,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          borderRadius: BorderRadius.circular(17),
          onTap: saved || _saving
              ? null
              : () => _saveToDiary(s),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_saving)
                const SizedBox(
                  width: 17,
                  height: 17,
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
                  color: saved ? _forest : Colors.white,
                  size: 19,
                ),

              const SizedBox(width: 10),

              Text(
                saved
                    ? 'УЖЕ В ДНЕВНИКЕ'
                    : _saving
                    ? 'СОХРАНЯЕМ…'
                    : 'В ДНЕВНИК ТРЕНИРОВОК',
                style: TextStyle(
                  color: saved ? _forest : Colors.white,
                  fontSize: 10,
                  letterSpacing: .8,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _secondaryButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: 48,
      child: Material(
        color: _paper,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: _line),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: _forest,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 9,
                    letterSpacing: .8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _exerciseColor(Color original) {
    return Color.lerp(
      _forest,
      original,
      .45,
    )!;
  }
}

// ═══════════════════════════════════════════════════════════════
// RESULT STAIRCASE
// ═══════════════════════════════════════════════════════════════

class _ResultStairsPainter extends CustomPainter {
  final int peak;
  final Color accent;

  const _ResultStairsPainter({
    required this.peak,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final count = 7;
    final gap = 3.0;
    final stepWidth = (size.width - gap * (count - 1)) / count;
    final base = size.height - 5;
    final maxHeight = size.height * .85;
    final stepHeight = maxHeight / count;

    for (int i = 0; i < count; i++) {
      final x = i * (stepWidth + gap);
      final height = (i + 1) * stepHeight;
      final y = base - height;

      final reached = i < peak;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x,
          y,
          stepWidth,
          height,
        ),
        const Radius.circular(4),
      );

      canvas.drawRRect(
        rect,
        Paint()
          ..color = reached
              ? Color.lerp(
            accent,
            const Color(0xFF365743),
            i / count,
          )!
              : const Color(0xFFE9EDE5),
      );

      if (reached) {
        canvas.drawLine(
          Offset(x + 2, y + 1),
          Offset(x + stepWidth - 2, y + 1),
          Paint()
            ..color = Colors.white.withValues(alpha: .55)
            ..strokeWidth = 1.5
            ..strokeCap = StrokeCap.round,
        );
      }
    }

    final lastX = (count - 1) * (stepWidth + gap);
    final lastHeight = count * stepHeight;

    final point = Offset(
      lastX + stepWidth / 2,
      base - lastHeight - 4,
    );

    if (peak >= count) {
      canvas.drawCircle(
        point,
        5,
        Paint()..color = accent.withValues(alpha: .15),
      );
      canvas.drawCircle(
        point,
        2.5,
        Paint()..color = accent,
      );
    }
  }

  @override
  bool shouldRepaint(
      covariant _ResultStairsPainter oldDelegate,
      ) {
    return oldDelegate.peak != peak ||
        oldDelegate.accent != accent;
  }
}

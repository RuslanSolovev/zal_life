// features/ladder/ui/screens/ladder_session_screen.dart
//
// ZAL LIFE — LADDER / THE ASCENT
// LIVE PERFORMANCE INTERFACE
//
// Полная визуальная переработка.
// Сохранены существующие модели, методы LadderProvider и навигация.

import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/ladder_models.dart';
import '../../providers/ladder_provider.dart';
import '../../services/ladder_rules.dart';
import '../ladder_ui.dart';
import 'ladder_result_screen.dart';
import 'ladder_setup_screen.dart';

class LadderSessionScreen extends StatefulWidget {
  final String sessionId;

  const LadderSessionScreen({
    super.key,
    required this.sessionId,
  });

  @override
  State<LadderSessionScreen> createState() => _LadderSessionScreenState();
}

class _LadderSessionScreenState extends State<LadderSessionScreen>
    with TickerProviderStateMixin {
  LadderProvider? _ladder;
  bool _navigated = false;

  late final AnimationController _pulseController;
  late final AnimationController _enterController;

  static const Color _bg = Color(0xFF0A0C0E);
  static const Color _panel = Color(0xFF15191D);
  static const Color _panelRaised = Color(0xFF1D2227);
  static const Color _ink = Color(0xFFF2F0EA);
  static const Color _muted = Color(0xFF92999B);
  static const Color _line = Color(0xFF30383D);
  static const Color _red = Color(0xFFFF594D);
  static const Color _redDim = Color(0xFF351D1B);
  static const Color _gold = Color(0xFFE0B978);

  @override
  void initState() {
    super.initState();

    _ladder = context.read<LadderProvider>();
    _ladder!.addListener(_onProviderTick);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1350),
    )..repeat(reverse: true);

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..forward();
  }

  @override
  void dispose() {
    _ladder?.removeListener(_onProviderTick);
    _pulseController.dispose();
    _enterController.dispose();
    super.dispose();
  }

  void _onProviderTick() {
    if (_ladder?.consumeRestJustEnded() ?? false) {
      HapticFeedback.heavyImpact();
    }
  }

  LadderSession? _session(LadderProvider provider) {
    for (final session in provider.sessions) {
      if (session.id == widget.sessionId) return session;
    }
    return null;
  }

  Future<void> _confirmAbort(LadderProvider provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .78),
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panelRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: _line),
        ),
        title: const Text(
          'Прервать лесенку?',
          style: TextStyle(
            color: _ink,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: const Text(
          'Сделанные подходы сохранятся в истории, но сессия '
              'не попадёт в статистику и рекорды.',
          style: TextStyle(
            color: _muted,
            fontSize: 13,
            height: 1.55,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'ОСТАТЬСЯ',
              style: TextStyle(
                color: _ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'ПРЕРВАТЬ',
              style: TextStyle(
                color: _red,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.abort();
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _failSheet(
      LadderProvider provider,
      int target,
      ) async {
    var actual = target > 1 ? target - 1 : 0;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .78),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Container(
          padding: EdgeInsets.fromLTRB(
            22,
            12,
            22,
            24 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: _panelRaised,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
            border: Border(
              top: BorderSide(color: _line),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LadderSheetHandle(),
                  const SizedBox(height: 24),
                  _eyebrow('РЕЗУЛЬТАТ ПОДХОДА'),
                  const SizedBox(height: 9),
                  const Text(
                    'Сколько получилось?',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Цель — $target ${lPlural(target, 'повтор', 'повтора', 'повторов')}. '
                        'Укажи фактический результат.',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  LadderStepper(
                    label: 'ВЫПОЛНЕНО ПОВТОРЕНИЙ',
                    value: actual,
                    min: 0,
                    max: target,
                    onChanged: (value) {
                      setSheetState(() => actual = value);
                    },
                  ),
                  const SizedBox(height: 15),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: {
                      0,
                      (target / 2).floor(),
                      target - 2,
                      target - 1,
                    }
                        .where((value) => value >= 0 && value <= target)
                        .map(
                          (value) => _QuickValueChip(
                        value: value,
                        selected: actual == value,
                        onTap: () {
                          setSheetState(() => actual = value);
                        },
                      ),
                    )
                        .toList(),
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    child: _PrimaryAction(
                      label: 'ЗАПИСАТЬ РЕЗУЛЬТАТ',
                      icon: Icons.check_rounded,
                      onTap: () {
                        Navigator.pop(sheetContext);
                        HapticFeedback.mediumImpact();
                        provider.failAttempt(actual);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LadderProvider>();
    final session = _session(provider);

    if (session == null) {
      return Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: LadderEmptyState(
                icon: Icons.stairs_rounded,
                title: 'Сессия не найдена',
                subtitle: 'Возможно, она была удалена или уже завершена.',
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
          ),
        ),
      );
    }

    if (session.isFinished && !_navigated) {
      _navigated = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ladderReplace(
          context,
          LadderResultScreen(sessionId: session.id),
        );
      });
    }

    final completed = session.attempts
        .where((attempt) => attempt.isCompleted)
        .map((attempt) => attempt.rung)
        .toSet();

    final paused = session.status == LadderStatus.paused;
    final resting = session.isResting && !paused;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return FadeTransition(
                opacity: CurvedAnimation(
                  parent: _enterController,
                  curve: Curves.easeOut,
                ),
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, .018),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: _enterController,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 40,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _header(provider, session, paused: paused),
                          const SizedBox(height: 28),
                          _identityLine(session),
                          const SizedBox(height: 17),
                          _routeSection(session, completed),
                          const SizedBox(height: 22),
                          _performanceStage(
                            provider,
                            session,
                            paused: paused,
                            resting: resting,
                          ),
                          if (session.isVersus) ...[
                            const SizedBox(height: 27),
                            _queueSection(session),
                          ],
                          const SizedBox(height: 25),
                          _sessionSummary(session),
                          const SizedBox(height: 23),
                          _actionArea(
                            provider,
                            session,
                            paused: paused,
                            resting: resting,
                          ),
                          const SizedBox(height: 18),
                          Center(
                            child: _eyebrow(
                              'ZAL LIFE     /     THE ASCENT',
                              color: const Color(0xFF596166),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // HEADER

  Widget _header(
      LadderProvider provider,
      LadderSession session, {
        required bool paused,
      }) {
    return Row(
      children: [
        _IconControl(
          icon: Icons.close_rounded,
          tooltip: 'Прервать тренировку',
          onTap: () => _confirmAbort(provider),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (_, __) {
                      final opacity = paused
                          ? 1.0
                          : .48 + _pulseController.value * .52;

                      return Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: paused
                              ? _muted
                              : _red.withValues(alpha: opacity),
                          shape: BoxShape.circle,
                          boxShadow: paused
                              ? null
                              : [
                            BoxShadow(
                              color: _red.withValues(alpha: .32),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    paused ? 'SESSION PAUSED' : 'LIVE PERFORMANCE',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.65,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                session.exercise.short.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _IconControl(
          icon: paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          filled: true,
          tooltip: paused ? 'Продолжить' : 'Пауза',
          onTap: () {
            HapticFeedback.selectionClick();
            if (paused) {
              provider.resume();
            } else {
              provider.pause();
            }
          },
        ),
      ],
    );
  }

  Widget _identityLine(LadderSession session) {
    final direction = session.direction == LadderDirection.pyramid
        ? (session.turned ? 'ПИРАМИДА · СПУСК' : 'ПИРАМИДА · ПОДЪЁМ')
        : 'МАРШРУТ · ${session.direction.title.toUpperCase()}';

    return Row(
      children: [
        Expanded(
          child: Text(
            direction,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.15,
            ),
          ),
        ),
        const SizedBox(width: 10),
        _Tag(
          icon: session.isVersus
              ? Icons.groups_rounded
              : Icons.bolt_rounded,
          label: session.mode.title.toUpperCase(),
          color: session.isVersus ? _gold : _red,
        ),
      ],
    );
  }

  // ROUTE

  Widget _routeSection(
      LadderSession session,
      Set<int> completed,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _eyebrow('01   /   ROUTE MAP'),
                  const SizedBox(height: 5),
                  const Text(
                    'Твой маршрут',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.65,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${completed.length.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: _red,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'ЗАЧТЕНО',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 13),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(13, 15, 13, 15),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: _line),
          ),
          child: LadderRungTrack(
            session: session,
            completed: completed,
          ),
        ),
      ],
    );
  }

  // PERFORMANCE STAGE

  Widget _performanceStage(
      LadderProvider provider,
      LadderSession session, {
        required bool paused,
        required bool resting,
      }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(21, 21, 21, 20),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: resting ? _red.withValues(alpha: .55) : _line,
          width: resting ? 1.25 : 1,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: resting
              ? const [_redDim, _panel, _panel]
              : const [_panelRaised, _panel, _panel],
          stops: const [0, .48, 1],
        ),
      ),
      child: Column(
        children: [
          if (session.isVersus) ...[
            _currentPlayer(session),
            const SizedBox(height: 18),
            _separator(),
            const SizedBox(height: 21),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            child: paused
                ? _pausedStage(key: const ValueKey('paused'))
                : resting
                ? _restStage(
              provider,
              session,
              key: const ValueKey('rest'),
            )
                : _activeStage(
              provider,
              session,
              key: const ValueKey('active'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _currentPlayer(LadderSession session) {
    final player = session.currentPlayer;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _redDim,
            shape: BoxShape.circle,
            border: Border.all(color: _red.withValues(alpha: .42)),
          ),
          child: Text(
            player.emoji,
            style: const TextStyle(fontSize: 20),
          ),
        ),
        const SizedBox(width: 11),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _eyebrow('СЕЙЧАС ХОДИТ'),
            const SizedBox(height: 4),
            Text(
              player.isOwner ? '${player.name} · ты' : player.name,
              style: const TextStyle(
                color: _ink,
                fontSize: 14,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _activeStage(
      LadderProvider provider,
      LadderSession session, {
        Key? key,
      }) {
    final target = provider.targetReps;

    final nextRest = LadderRules.restAfter(
      ex: session.exercise,
      mode: session.mode,
      rung: session.currentRung,
      players: session.alivePlayers.length,
      roundFinished: true,
    );

    return Column(
      key: key,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _eyebrow('CURRENT RUNG'),
            const SizedBox(width: 8),
            Container(
              width: 4,
              height: 4,
              decoration: const BoxDecoration(
                color: _red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${session.currentRung}',
              style: const TextStyle(
                color: _muted,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 157,
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$target',
              style: const TextStyle(
                color: _red,
                fontSize: 154,
                fontWeight: FontWeight.w900,
                height: .88,
                letterSpacing: -9,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        Text(
          lPlural(target, 'ПОВТОР', 'ПОВТОРА', 'ПОВТОРОВ'),
          style: const TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.5,
          ),
        ),
        const SizedBox(height: 24),
        _separator(),
        const SizedBox(height: 17),
        Row(
          children: [
            Expanded(
              child: _StageMetric(
                label: 'ВРЕМЯ ПОДХОДА',
                value: lClock(provider.attemptElapsed),
                icon: Icons.timer_outlined,
              ),
            ),
            Container(
              width: 1,
              height: 43,
              color: _line,
            ),
            Expanded(
              child: _StageMetric(
                label: 'СЛЕДУЮЩИЙ ОТДЫХ',
                value: '$nextRest сек',
                icon: Icons.hourglass_bottom_rounded,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // REST

  Widget _restStage(
      LadderProvider provider,
      LadderSession session, {
        Key? key,
      }) {
    final totalRest = session.attempts.isEmpty
        ? 1
        : (session.attempts.last.restAfterSec <= 0
        ? 1
        : session.attempts.last.restAfterSec);

    final fraction = (provider.restLeft / totalRest)
        .clamp(0.0, 1.0)
        .toDouble();

    return Column(
      key: key,
      children: [
        _eyebrow('RECOVERY WINDOW'),
        const SizedBox(height: 18),
        SizedBox(
          width: 204,
          height: 204,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const SizedBox.expand(
                child: CircularProgressIndicator(
                  value: 1,
                  strokeWidth: 3,
                  color: _line,
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(end: fraction),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOut,
                builder: (_, value, __) {
                  return SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: value,
                      strokeWidth: 6,
                      strokeCap: StrokeCap.round,
                      backgroundColor: Colors.transparent,
                      valueColor:
                      const AlwaysStoppedAnimation<Color>(_red),
                    ),
                  );
                },
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${provider.restLeft}',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 68,
                      fontWeight: FontWeight.w900,
                      height: .95,
                      letterSpacing: -4,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 7),
                  _eyebrow('СЕКУНД ДО СТАРТА'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 21),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 17,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            color: _redDim,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _red.withValues(alpha: .28)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.arrow_forward_rounded,
                color: _red,
                size: 17,
              ),
              const SizedBox(width: 9),
              _eyebrow('СЛЕДУЮЩАЯ СТУПЕНЬ'),
              const SizedBox(width: 12),
              Text(
                '${session.currentRung}',
                style: lNum(size: 21, color: _red),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // PAUSED

  Widget _pausedStage({Key? key}) {
    return Column(
      key: key,
      children: [
        Container(
          width: 86,
          height: 86,
          decoration: BoxDecoration(
            color: _redDim,
            shape: BoxShape.circle,
            border: Border.all(color: _red.withValues(alpha: .4)),
          ),
          child: const Icon(
            Icons.pause_rounded,
            color: _red,
            size: 40,
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'ПАУЗА',
          style: TextStyle(
            color: _red,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.8,
          ),
        ),
        const SizedBox(height: 9),
        const Text(
          'Время остановлено',
          style: TextStyle(
            color: _ink,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -.7,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Подход и отдых поставлены на паузу. '
              'Продолжишь с того же момента.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: _muted,
            fontSize: 12,
            height: 1.55,
          ),
        ),
      ],
    );
  }

  // PLAYER QUEUE

  Widget _queueSection(LadderSession session) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _eyebrow('02   /   COMPETITION'),
                  const SizedBox(height: 5),
                  const Text(
                    'Очередь игроков',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.65,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${session.alivePlayers.length} В ИГРЕ',
              style: const TextStyle(
                color: _gold,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        LadderPlayerQueue(session: session),
      ],
    );
  }

  // SESSION SUMMARY

  Widget _sessionSummary(LadderSession session) {
    final elapsed = DateTime.now().difference(session.createdAt).inSeconds;

    return Container(
      padding: const EdgeInsets.fromLTRB(5, 15, 5, 15),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryMetric(
              label: 'ПИК',
              value: '${session.peakRung}',
              valueColor: _red,
            ),
          ),
          Container(width: 1, height: 34, color: _line),
          Expanded(
            child: _SummaryMetric(
              label: session.isVersus ? 'ВСЕГО' : 'ПОВТОРЫ',
              value: '${session.isVersus ? session.totalReps : session.ownerReps}',
            ),
          ),
          Container(width: 1, height: 34, color: _line),
          Expanded(
            child: _SummaryMetric(
              label: 'ВРЕМЯ',
              value: lClock(elapsed),
            ),
          ),
        ],
      ),
    );
  }

  // ACTIONS

  Widget _actionArea(
      LadderProvider provider,
      LadderSession session, {
        required bool paused,
        required bool resting,
      }) {
    if (paused) {
      return _PrimaryAction(
        label: 'ПРОДОЛЖИТЬ ТРЕНИРОВКУ',
        icon: Icons.play_arrow_rounded,
        onTap: () {
          HapticFeedback.selectionClick();
          provider.resume();
        },
      );
    }

    if (resting) {
      return Row(
        children: [
          Expanded(
            child: _SecondaryAction(
              label: 'ПРОПУСТИТЬ ОТДЫХ',
              icon: Icons.fast_forward_rounded,
              onTap: () => provider.skipRest(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _SecondaryAction(
              label: 'ЗАВЕРШИТЬ',
              icon: Icons.flag_rounded,
              color: _red,
              onTap: () => provider.finishNow(),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        _PrimaryAction(
          label: 'ЗАЧЕСТЬ  ·  ${provider.targetReps}',
          icon: Icons.check_rounded,
          onTap: () {
            HapticFeedback.mediumImpact();
            provider.completeAttempt();
          },
        ),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _SecondaryAction(
                label: 'НЕ СМОГ',
                icon: Icons.trending_down_rounded,
                color: _red,
                onTap: () => _failSheet(provider, provider.targetReps),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: session.isVersus
                  ? _SecondaryAction(
                label: 'ПРОПУСТИТЬ ХОД',
                icon: Icons.skip_next_rounded,
                onTap: () => provider.skipTurn(),
              )
                  : _SecondaryAction(
                label: 'ЗАВЕРШИТЬ',
                icon: Icons.flag_rounded,
                color: _red,
                onTap: () => provider.finishNow(),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _eyebrow(
      String value, {
        Color color = _muted,
      }) {
    return Text(
      value,
      style: TextStyle(
        color: color,
        fontSize: 8,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.45,
      ),
    );
  }

  Widget _separator() => Container(height: 1, color: _line);
}

// ═══════════════════════════════════════════════════════════════════
// VISUAL COMPONENTS
// ═══════════════════════════════════════════════════════════════════

class _IconControl extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  final String tooltip;

  const _IconControl({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: filled ? _SessionPalette.red : _SessionPalette.panel,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: filled ? _SessionPalette.red : _SessionPalette.line,
              ),
            ),
            child: Icon(
              icon,
              size: 19,
              color: filled ? Colors.white : _SessionPalette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _Tag({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: .25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: .7,
            ),
          ),
        ],
      ),
    );
  }
}

class _StageMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StageMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: _SessionPalette.muted),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _SessionPalette.muted,
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .45,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(
              color: _SessionPalette.ink,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _SessionPalette.muted,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: valueColor ?? _SessionPalette.ink,
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: -.4,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _PrimaryAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _SessionPalette.red,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: double.infinity,
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 21, color: Colors.white),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _SecondaryAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.color = _SessionPalette.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _SessionPalette.panel,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: color.withValues(alpha: .3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .25,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickValueChip extends StatelessWidget {
  final int value;
  final bool selected;
  final VoidCallback onTap;

  const _QuickValueChip({
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _SessionPalette.redDim : _SessionPalette.bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected
                  ? _SessionPalette.red
                  : _SessionPalette.line,
            ),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              color: selected ? _SessionPalette.red : _SessionPalette.ink,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionPalette {
  static const Color bg = Color(0xFF0A0C0E);
  static const Color panel = Color(0xFF15191D);
  static const Color ink = Color(0xFFF2F0EA);
  static const Color muted = Color(0xFF92999B);
  static const Color line = Color(0xFF30383D);
  static const Color red = Color(0xFFFF594D);
  static const Color redDim = Color(0xFF351D1B);
}
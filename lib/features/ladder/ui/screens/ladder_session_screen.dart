// features/ladder/ui/screens/ladder_session_screen.dart
//
// ZAL LIFE — LADDER PERFORMANCE MODE
// Adaptive editorial sports interface
//
// Исправлено:
// — единый вертикальный скролл вместо конкурирующих областей;
// — очередь, статистика и действия больше не выталкиваются за экран;
// — адаптивный размер главного показателя;
// — компактнее блок отдыха;
// — кнопки управления всегда доступны прокруткой;
// — добавлен импорт FontFeature.
//
// Сохранено:
// — LadderProvider и все существующие действия;
// — пауза / продолжение / отдых / пропуск отдыха;
// — зачёт и фиксация неудачного подхода;
// — очередь игроков и пропуск хода;
// — вибрация при окончании отдыха;
// — переход на экран результата;
// — прерывание сессии с подтверждением.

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
  State<LadderSessionScreen> createState() =>
      _LadderSessionScreenState();
}

class _LadderSessionScreenState extends State<LadderSessionScreen>
    with TickerProviderStateMixin {
  LadderProvider? _ladder;
  bool _navigated = false;

  late final AnimationController _pulseController;
  late final AnimationController _enterController;

  static const Color _bg = Color(0xFF090C0B);
  static const Color _surface = Color(0xFF141A17);
  static const Color _surface2 = Color(0xFF1B241F);
  static const Color _ink = Color(0xFFF2F5EF);
  static const Color _muted = Color(0xFF87938A);
  static const Color _line = Color(0xFF29332D);
  static const Color _lime = Color(0xFFD4FF83);
  static const Color _sage = Color(0xFF8DAA91);
  static const Color _coral = Color(0xFFE58C72);

  @override
  void initState() {
    super.initState();

    _ladder = context.read<LadderProvider>();
    _ladder!.addListener(_onProviderTick);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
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

  LadderSession? _session(LadderProvider p) {
    for (final session in p.sessions) {
      if (session.id == widget.sessionId) {
        return session;
      }
    }
    return null;
  }

  Future<void> _confirmAbort(LadderProvider p) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: .72),
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: _line),
        ),
        title: const Text(
          'Прервать лесенку?',
          style: TextStyle(
            color: _ink,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: const Text(
          'Сделанные подходы сохранятся в истории, но сессия не попадёт '
              'в статистику и рекорды.',
          style: TextStyle(
            color: _muted,
            fontSize: 13,
            height: 1.55,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Продолжить',
              style: TextStyle(
                color: _ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Прервать',
              style: TextStyle(
                color: _coral,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );

    if (ok == true) {
      await p.abort();

      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _failSheet(
      LadderProvider p,
      int target,
      ) async {
    var actual = target > 1 ? target - 1 : 0;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: .72),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          padding: EdgeInsets.fromLTRB(
            22,
            12,
            22,
            24 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(30),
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
                  const SizedBox(height: 22),
                  const Text(
                    'ЗАФИКСИРОВАТЬ РЕЗУЛЬТАТ',
                    style: TextStyle(
                      color: _sage,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Сколько получилось?',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.8,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Цель — $target повторений. Запишем фактический результат.',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  LadderStepper(
                    label: 'ФАКТИЧЕСКИ ВЫПОЛНЕНО',
                    value: actual,
                    min: 0,
                    max: target,
                    onChanged: (v) {
                      setSheet(() => actual = v);
                    },
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: {
                      0,
                      (target / 2).floor(),
                      target - 2,
                      target - 1,
                    }
                        .where((v) => v >= 0 && v <= target)
                        .map(
                          (v) => _QuickValueChip(
                        value: v,
                        selected: actual == v,
                        onTap: () {
                          setSheet(() => actual = v);
                        },
                      ),
                    )
                        .toList(),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: _ActionButton(
                      label: 'ЗАПИСАТЬ РЕЗУЛЬТАТ',
                      icon: Icons.check_rounded,
                      onTap: () {
                        Navigator.pop(ctx);
                        HapticFeedback.mediumImpact();
                        p.failAttempt(actual);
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
    final p = context.watch<LadderProvider>();
    final s = _session(p);

    if (s == null) {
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

    if (s.isFinished && !_navigated) {
      _navigated = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        ladderReplace(
          context,
          LadderResultScreen(sessionId: s.id),
        );
      });
    }

    final completed = s.attempts
        .where((a) => a.isCompleted)
        .map((a) => a.rung)
        .toSet();

    final accent = lInkAccent(s.exercise.accent);
    final paused = s.status == LadderStatus.paused;
    final resting = s.isResting && !paused;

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
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 32,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _header(p, s),
                          const SizedBox(height: 20),

                          _sessionMeta(s),

                          const SizedBox(height: 23),

                          _rungTrack(
                            s,
                            completed,
                            accent,
                          ),

                          const SizedBox(height: 20),

                          _mainCard(
                            p,
                            s,
                            accent,
                            paused: paused,
                            resting: resting,
                          ),

                          if (s.isVersus) ...[
                            const SizedBox(height: 23),
                            _queueHeading(s),
                            const SizedBox(height: 12),
                            LadderPlayerQueue(session: s),
                          ],

                          const SizedBox(height: 18),

                          _bottomPanel(s, accent),

                          const SizedBox(height: 18),

                          _actions(
                            p,
                            s,
                            paused: paused,
                            resting: resting,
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

  // ───────────────────────────────────────────────────────────────
  // HEADER
  // ───────────────────────────────────────────────────────────────

  Widget _header(
      LadderProvider p,
      LadderSession s,
      ) {
    final paused = s.status == LadderStatus.paused;

    return Row(
      children: [
        _RoundControl(
          icon: Icons.close_rounded,
          onTap: () => _confirmAbort(p),
          tooltip: 'Прервать тренировку',
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (_, child) {
                      return Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: paused
                              ? _muted
                              : _lime.withValues(
                            alpha: .55 +
                                _pulseController.value * .45,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: paused
                              ? null
                              : [
                            BoxShadow(
                              color: _lime.withValues(alpha: .25),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    paused ? 'SESSION PAUSED' : 'LIVE SESSION',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                s.exercise.short,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        _RoundControl(
          icon: paused
              ? Icons.play_arrow_rounded
              : Icons.pause_rounded,
          filled: true,
          onTap: () {
            if (paused) {
              p.resume();
            } else {
              p.pause();
            }
          },
          tooltip: paused ? 'Продолжить' : 'Пауза',
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────
  // SESSION META
  // ───────────────────────────────────────────────────────────────

  Widget _sessionMeta(LadderSession s) {
    final direction = s.direction == LadderDirection.pyramid
        ? (s.turned ? 'ПИРАМИДА · ВНИЗ' : 'ПИРАМИДА · ВВЕРХ')
        : 'МАРШРУТ · ${s.direction.title.toUpperCase()}';

    return Wrap(
      spacing: 7,
      runSpacing: 7,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _MetaPill(
          icon: Icons.bolt_rounded,
          label: s.mode.title.toUpperCase(),
        ),
        _MetaPill(
          icon: Icons.route_rounded,
          label: direction,
        ),
        if (s.isVersus)
          const _MetaPill(
            icon: Icons.groups_rounded,
            label: 'VERSUS',
            accent: _lime,
          ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────
  // RUNG TRACK
  // ───────────────────────────────────────────────────────────────

  Widget _rungTrack(
      LadderSession s,
      Set<int> completed,
      Color accent,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'ТВОЙ МАРШРУТ',
              style: TextStyle(
                color: _muted,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.7,
              ),
            ),
            const Spacer(),
            Text(
              '${completed.length} ЗАЧТЕНО',
              style: TextStyle(
                color: accent,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _line),
          ),
          child: LadderRungTrack(
            session: s,
            completed: completed,
          ),
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────
  // MAIN CONTENT
  // ───────────────────────────────────────────────────────────────

  Widget _mainCard(
      LadderProvider p,
      LadderSession s,
      Color accent, {
        required bool paused,
        required bool resting,
      }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 21),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(27),
        border: Border.all(
          color: resting
              ? accent.withValues(alpha: .38)
              : _line,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: resting
              ? [
            accent.withValues(alpha: .12),
            _surface,
            _surface,
          ]
              : [
            _surface2,
            _surface,
            _surface,
          ],
        ),
      ),
      child: Column(
        children: [
          if (s.isVersus) ...[
            _currentPlayer(s),
            const SizedBox(height: 19),
            Container(height: 1, color: _line),
            const SizedBox(height: 20),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            child: paused
                ? _pausedBody(key: const ValueKey('paused'))
                : resting
                ? _restBody(
              p,
              s,
              accent,
              key: const ValueKey('rest'),
            )
                : _activeBody(
              p,
              s,
              accent,
              key: const ValueKey('active'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _currentPlayer(LadderSession s) {
    final player = s.currentPlayer;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _lime.withValues(alpha: .09),
            shape: BoxShape.circle,
            border: Border.all(
              color: _lime.withValues(alpha: .25),
            ),
          ),
          child: Text(
            player.emoji,
            style: const TextStyle(fontSize: 19),
          ),
        ),
        const SizedBox(width: 11),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'СЕЙЧАС ХОДИТ',
              style: TextStyle(
                color: _muted,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              player.isOwner ? '${player.name} · ты' : player.name,
              style: const TextStyle(
                color: _ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────
  // ACTIVE RUNG
  // ───────────────────────────────────────────────────────────────

  Widget _activeBody(
      LadderProvider p,
      LadderSession s,
      Color accent, {
        Key? key,
      }) {
    return Column(
      key: key,
      children: [
        const Text(
          'ТЕКУЩАЯ СТУПЕНЬ',
          style: TextStyle(
            color: _muted,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${s.currentRung}',
          style: const TextStyle(
            color: _ink,
            fontSize: 25,
            fontWeight: FontWeight.w800,
            height: 1,
            letterSpacing: -.8,
          ),
        ),
        const SizedBox(height: 2),

        // Главный показатель занимает доступную ширину,
        // но больше не раздувает карточку по высоте.
        SizedBox(
          width: double.infinity,
          height: 112,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${p.targetReps}',
              style: TextStyle(
                color: accent,
                fontSize: 112,
                fontWeight: FontWeight.w900,
                height: .95,
                letterSpacing: -6,
                fontFeatures: const [
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 1),
        Text(
          lPlural(
            p.targetReps,
            'ПОВТОР',
            'ПОВТОРА',
            'ПОВТОРОВ',
          ),
          style: const TextStyle(
            color: _muted,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 21),
        Container(height: 1, color: _line),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _MiniMetric(
                icon: Icons.timer_outlined,
                label: 'ВРЕМЯ ПОДХОДА',
                value: lClock(p.attemptElapsed),
              ),
            ),
            Container(
              width: 1,
              height: 36,
              color: _line,
            ),
            Expanded(
              child: _MiniMetric(
                icon: Icons.hourglass_bottom_rounded,
                label: 'СЛЕДУЮЩИЙ ОТДЫХ',
                value:
                '${LadderRules.restAfter(
                  ex: s.exercise,
                  mode: s.mode,
                  rung: s.currentRung,
                  players: s.alivePlayers.length,
                  roundFinished: true,
                )} сек',
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────
  // REST
  // ───────────────────────────────────────────────────────────────

  Widget _restBody(
      LadderProvider p,
      LadderSession s,
      Color accent, {
        Key? key,
      }) {
    final totalRest = s.attempts.isEmpty
        ? 1
        : (s.attempts.last.restAfterSec <= 0
        ? 1
        : s.attempts.last.restAfterSec);

    final fraction = (p.restLeft / totalRest)
        .clamp(0.0, 1.0)
        .toDouble();

    return Column(
      key: key,
      children: [
        const Text(
          'RECOVERY TIME',
          style: TextStyle(
            color: _muted,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 17),
        SizedBox(
          width: 190,
          height: 190,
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
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOut,
                builder: (_, value, __) {
                  return SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: value,
                      strokeWidth: 5,
                      strokeCap: StrokeCap.round,
                      backgroundColor: Colors.transparent,
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  );
                },
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${p.restLeft}',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 65,
                      fontWeight: FontWeight.w900,
                      height: .95,
                      letterSpacing: -4,
                      fontFeatures: [
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'СЕКУНД',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 19),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            color: _bg.withValues(alpha: .65),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.arrow_forward_rounded,
                color: accent,
                size: 17,
              ),
              const SizedBox(width: 9),
              const Text(
                'СЛЕДУЮЩАЯ СТУПЕНЬ',
                style: TextStyle(
                  color: _muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${s.currentRung}',
                style: TextStyle(
                  color: accent,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────
  // PAUSED
  // ───────────────────────────────────────────────────────────────

  Widget _pausedBody({Key? key}) {
    return Column(
      key: key,
      children: [
        Container(
          width: 82,
          height: 82,
          decoration: BoxDecoration(
            color: _lime.withValues(alpha: .08),
            shape: BoxShape.circle,
            border: Border.all(
              color: _lime.withValues(alpha: .24),
            ),
          ),
          child: const Icon(
            Icons.pause_rounded,
            color: _lime,
            size: 39,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'ПАУЗА',
          style: TextStyle(
            color: _lime,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.5,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Время остановлено',
          style: TextStyle(
            color: _ink,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -.5,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Время подхода и отдыха остановлено. '
              'Твои результаты останутся на месте.',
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

  // ───────────────────────────────────────────────────────────────
  // QUEUE
  // ───────────────────────────────────────────────────────────────

  Widget _queueHeading(LadderSession s) {
    return Row(
      children: [
        const Text(
          'PLAYER QUEUE',
          style: TextStyle(
            color: _muted,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.8,
          ),
        ),
        const Spacer(),
        Text(
          '${s.alivePlayers.length} В ИГРЕ',
          style: const TextStyle(
            color: _sage,
            fontSize: 9,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  // ───────────────────────────────────────────────────────────────
  // SESSION STATS
  // ───────────────────────────────────────────────────────────────

  Widget _bottomPanel(
      LadderSession s,
      Color accent,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BottomMetric(
              label: 'ПИК',
              value: '${s.peakRung}',
              color: accent,
            ),
          ),
          Container(width: 1, height: 30, color: _line),
          Expanded(
            child: _BottomMetric(
              label: s.isVersus ? 'ВСЕГО' : 'ПОВТОРЫ',
              value: '${s.isVersus ? s.totalReps : s.ownerReps}',
            ),
          ),
          Container(width: 1, height: 30, color: _line),
          Expanded(
            child: _BottomMetric(
              label: 'ВРЕМЯ',
              value: lClock(
                DateTime.now().difference(s.createdAt).inSeconds,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────
  // ACTIONS
  // ───────────────────────────────────────────────────────────────

  Widget _actions(
      LadderProvider p,
      LadderSession s, {
        required bool paused,
        required bool resting,
      }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (paused)
          _ActionButton(
            label: 'ПРОДОЛЖИТЬ ТРЕНИРОВКУ',
            icon: Icons.play_arrow_rounded,
            onTap: () => p.resume(),
          )
        else if (resting)
          Row(
            children: [
              Expanded(
                child: _SecondaryAction(
                  label: 'ПРОПУСТИТЬ ОТДЫХ',
                  icon: Icons.fast_forward_rounded,
                  onTap: () => p.skipRest(),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _SecondaryAction(
                  label: 'ЗАВЕРШИТЬ',
                  icon: Icons.flag_rounded,
                  color: _coral,
                  onTap: () => p.finishNow(),
                ),
              ),
            ],
          )
        else ...[
            _ActionButton(
              label: 'ЗАЧЕСТЬ · ${p.targetReps}',
              icon: Icons.check_rounded,
              onTap: () {
                HapticFeedback.mediumImpact();
                p.completeAttempt();
              },
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: _SecondaryAction(
                    label: 'НЕ СМОГ',
                    icon: Icons.trending_down_rounded,
                    color: _coral,
                    onTap: () => _failSheet(p, p.targetReps),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: s.isVersus
                      ? _SecondaryAction(
                    label: 'ПРОПУСТИТЬ ХОД',
                    icon: Icons.skip_next_rounded,
                    onTap: () => p.skipTurn(),
                  )
                      : _SecondaryAction(
                    label: 'ЗАВЕРШИТЬ',
                    icon: Icons.flag_rounded,
                    color: _coral,
                    onTap: () => p.finishNow(),
                  ),
                ),
              ],
            ),
          ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// VISUAL COMPONENTS
// ═══════════════════════════════════════════════════════════════════

class _RoundControl extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool filled;
  final String tooltip;

  const _RoundControl({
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
        color: filled ? _LadderColors.lime : _LadderColors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 43,
            height: 43,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: filled
                    ? _LadderColors.lime
                    : _LadderColors.line,
              ),
            ),
            child: Icon(
              icon,
              size: 19,
              color: filled
                  ? _LadderColors.bg
                  : _LadderColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? accent;

  const _MetaPill({
    required this.icon,
    required this.label,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ?? _LadderColors.muted;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: _LadderColors.surface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: _LadderColors.line),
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
              letterSpacing: .65,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MiniMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13,
                color: _LadderColors.muted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _LadderColors.muted,
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            value,
            style: const TextStyle(
              color: _LadderColors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              fontFeatures: [
                FontFeature.tabularFigures(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _BottomMetric({
    required this.label,
    required this.value,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _LadderColors.muted,
            fontSize: 8,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color ?? _LadderColors.ink,
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: -.4,
            fontFeatures: const [
              FontFeature.tabularFigures(),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _LadderColors.lime,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          width: double.infinity,
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 21,
                color: _LadderColors.bg,
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _LadderColors.bg,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .8,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 17,
                color: _LadderColors.bg,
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
    this.color = _LadderColors.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _LadderColors.surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          height: 49,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: color.withValues(alpha: .25),
            ),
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
      color: selected
          ? _LadderColors.lime.withValues(alpha: .13)
          : _LadderColors.bg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected
                  ? _LadderColors.lime
                  : _LadderColors.line,
            ),
          ),
          child: Text(
            '$value',
            style: TextStyle(
              color: selected
                  ? _LadderColors.lime
                  : _LadderColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _LadderColors {
  static const Color bg = Color(0xFF090C0B);
  static const Color surface = Color(0xFF141A17);
  static const Color ink = Color(0xFFF2F5EF);
  static const Color muted = Color(0xFF87938A);
  static const Color line = Color(0xFF29332D);
  static const Color lime = Color(0xFFD4FF83);
}
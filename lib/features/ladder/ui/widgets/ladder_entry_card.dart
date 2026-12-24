// features/ladder/ui/widgets/ladder_entry_card.dart
//
// ZAL LIFE — LADDER / THE ASCENT
// Editorial performance interface.
// Full replacement. Existing provider, navigation and actions are preserved.
//
// Фон зависит от темы: тёмная — ladder_last_horizon.jpg,
// светлая — ladder_last_horizon2.jpg (плавная кросс-смена).
// Фото ЖЁСТКО растянуто на весь виджет (SizedBox.expand + BoxFit.fill):
// AnimatedSwitcher больше не даёт картинке сжаться до своих пропорций.
// Тёмная тема — лёгкое затемнение, светлая — лёгкое выбеливание.
// Карточка — на всю ширину экрана (margin по умолчанию нулевой).

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/theme/zal_theme.dart';
import '../../models/ladder_models.dart';
import '../../providers/ladder_provider.dart';
import '../ladder_ui.dart';
import '../screens/ladder_session_screen.dart';
import '../screens/ladder_setup_screen.dart';
import '../screens/ladder_stats_screen.dart';

class LadderEntryCard extends StatefulWidget {
  final bool compact;
  final EdgeInsetsGeometry margin;

  const LadderEntryCard({
    super.key,
    this.compact = false,
    this.margin = EdgeInsets.zero,
  });

  @override
  State<LadderEntryCard> createState() => _LadderEntryCardState();
}

class _LadderEntryCardState extends State<LadderEntryCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  bool _reduceMotion = false;

  static const String _bgDarkAsset = 'assets/images/ladder_last_horizon.jpg';
  static const String _bgLightAsset = 'assets/images/ladder_last_horizon2.jpg';

  bool get _dark => Zal.isDark;

  Color get _bg => _dark ? const Color(0xFF101316) : const Color(0xFFF4F1EA);
  Color get _surface => _dark ? const Color(0xFF191E22) : Colors.white;
  Color get _paper => _dark ? const Color(0xFFF4F1EA) : const Color(0xFF1A1D20);
  Color get _muted => _dark ? const Color(0xFF92999B) : const Color(0xFF5A6265);
  Color get _line => _dark ? const Color(0xFF343B3F) : const Color(0xFFD1D5D8);
  Color get _red => const Color(0xFFFF594D);
  Color get _redSoft => _dark ? const Color(0xFF351F20) : const Color(0xFFFFEBE9);

  // Светлый ореол для читаемости тёмного текста на светлом фото.
  List<Shadow>? get _halo => _dark
      ? null
      : const [
    Shadow(color: Color(0xE6FFFFFF), blurRadius: 6),
    Shadow(color: Color(0x99FFFFFF), blurRadius: 2),
  ];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1450),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _pulse.stop();
      } else {
        _pulse.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _openSetup() {
    ladderPush(context, const LadderSetupScreen());
  }

  void _openSession(String id) {
    ladderPush(context, LadderSessionScreen(sessionId: id));
  }

  void _openStats() {
    ladderPush(context, const LadderStatsScreen());
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final ladder = context.watch<LadderProvider>();
    final active = ladder.active;
    final hasActive = active != null && active.isLive;
    final history = ladder.history();
    final sessions = history.length;

    final best = LadderExercise.values
        .map((exercise) => ladder.statsFor(exercise).bestRung)
        .fold<int>(0, (maxValue, value) =>
    value > maxValue ? value : maxValue);

    final weekReps = ladder.repsInLastDays(7);
    final streak = ladder.streakDays;

    return Padding(
      padding: widget.margin,
      child: LadderPressable(
        scale: .988,
        haptic: false,
        onTap: () {
          HapticFeedback.selectionClick();
          if (hasActive) {
            _openSession(active!.id);
          } else {
            _openSetup();
          }
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.compact ? 23 : 28),
          child: DecoratedBox(
            decoration: BoxDecoration(color: _bg),
            child: Stack(
              children: [
                // Фото растянуто на ВСЕ границы карточки.
                // SizedBox.expand + StackFit.expand не дают AnimatedSwitcher
                // сжать картинку до её собственных пропорций.
                Positioned.fill(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 650),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      fit: StackFit.expand,
                      alignment: Alignment.center,
                      children: [
                        ...previousChildren,
                        if (currentChild != null) currentChild,
                      ],
                    ),
                    child: SizedBox.expand(
                      key: ValueKey(_dark ? _bgDarkAsset : _bgLightAsset),
                      child: Image.asset(
                        _dark ? _bgDarkAsset : _bgLightAsset,
                        fit: BoxFit.fill,
                        gaplessPlayback: true,
                        errorBuilder: (context, error, stackTrace) {
                          return ColoredBox(color: _bg);
                        },
                      ),
                    ),
                  ),
                ),
                // Тёмная тема — лёгкое затемнение.
                if (_dark) ...[
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.20, 0.48, 0.73, 1.0],
                            colors: [
                              const Color(0xD9101316),
                              const Color(0xAD101316),
                              const Color(0x69101316),
                              const Color(0xBD101316),
                              const Color(0xE8101316),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              const Color(0x99101316),
                              const Color(0x00101316),
                              const Color(0x38101316),
                            ],
                            stops: const [0.0, 0.58, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),
                ]
                // Светлая тема — совсем лёгкое выбеливание фото.
                else
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0.0, 0.5, 1.0],
                            colors: [
                              const Color(0x3DF4F1EA),
                              const Color(0x1AF4F1EA),
                              const Color(0x4DF4F1EA),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    widget.compact ? 17 : 21,
                    widget.compact ? 17 : 21,
                    widget.compact ? 17 : 21,
                    widget.compact ? 16 : 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _topLine(hasActive: hasActive),
                      SizedBox(height: widget.compact ? 22 : 27),
                      _headline(hasActive: hasActive),
                      SizedBox(height: widget.compact ? 18 : 23),
                      _hero(
                        hasActive: hasActive,
                        active: active,
                        sessions: sessions,
                        best: best,
                      ),
                      SizedBox(height: widget.compact ? 18 : 23),
                      if (hasActive)
                        _activeState(ladder, active!)
                      else if (sessions > 0)
                        _historyState(
                          weekReps: weekReps,
                          streak: streak,
                          sessions: sessions,
                        )
                      else
                        _firstSessionState(),
                      SizedBox(height: widget.compact ? 18 : 22),
                      _bottomActions(
                        hasActive: hasActive,
                        active: active,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _topLine({required bool hasActive}) {
    return Row(
      children: [
        _BrandMark(active: hasActive),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'ZAL LIFE   /   PERFORMANCE',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.65,
              shadows: _halo,
            ),
          ),
        ),
        if (hasActive) ...[
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final opacity =
              _reduceMotion ? 1.0 : .55 + _pulse.value * .45;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: _red.withValues(alpha: opacity),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: _red,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      shadows: _halo,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 10),
        ],
      ],
    );
  }

  Widget _headline({required bool hasActive}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hasActive ? 'НЕ СБАВЛЯЙ.' : 'THE ASCENT',
          style: TextStyle(
            color: hasActive ? _red : _paper,
            fontSize: widget.compact ? 10 : 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.8,
            shadows: _halo,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Лесенка',
          style: TextStyle(
            color: _paper,
            fontSize: widget.compact ? 29 : 35,
            height: .98,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.65,
            shadows: _halo,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          hasActive
              ? 'Твоя тренировка продолжается.'
              : 'Каждый подход — ступень выше.',
          style: TextStyle(
            color: _muted,
            fontSize: 12,
            height: 1.35,
            fontWeight: FontWeight.w500,
            shadows: _halo,
          ),
        ),
      ],
    );
  }

  Widget _hero({
    required bool hasActive,
    required LadderSession? active,
    required int sessions,
    required int best,
  }) {
    final value = hasActive
        ? '${active!.currentRung}'
        : sessions > 0
        ? '$best'
        : '01';
    final label = hasActive
        ? 'ТЕКУЩАЯ СТУПЕНЬ'
        : sessions > 0
        ? 'ТВОЯ ЛИЧНАЯ ВЫСОТА'
        : 'ПЕРВАЯ СТУПЕНЬ';
    final suffix = hasActive
        ? 'ПИК ${active!.peakRung}'
        : sessions > 0
        ? 'МАКСИМУМ'
        : 'НАЧАЛО ПУТИ';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 11,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: _muted,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.55,
                  shadows: _halo,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      color: hasActive ? _red : _paper,
                      fontSize: widget.compact ? 76 : 91,
                      height: .91,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -5.8,
                      fontFeatures: const [
                        ui.FontFeature.tabularFigures(),
                      ],
                      shadows: _halo,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      left: 9,
                      bottom: 9,
                    ),
                    child: Text(
                      suffix,
                      style: TextStyle(
                        color: hasActive ? _red : _muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.1,
                        shadows: _halo,
                      ),
                    ),
                  ),
                ],
              ),
              if (hasActive) ...[
                const SizedBox(height: 8),
                Text(
                  '${active!.exercise.title}  /  '
                      '${active.isVersus ? "КОМАНДА" : "SOLO"}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .45,
                    shadows: _halo,
                  ),
                ),
              ] else if (sessions > 0) ...[
                const SizedBox(height: 8),
                Text(
                  'РЕКОРД СРЕДИ ВСЕХ УПРАЖНЕНИЙ',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .8,
                    shadows: _halo,
                  ),
                ),
              ] else ...[
                const SizedBox(height: 8),
                Text(
                  'ОДИН ПОВТОР. ИМЕННО С ЭТОГО ВСЁ НАЧИНАЕТСЯ.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 8,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .45,
                    shadows: _halo,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 3),
        SizedBox(
          width: widget.compact ? 88 : 112,
          height: widget.compact ? 126 : 148,
          child: CustomPaint(
            painter: _AscentGlyphPainter(
              rung: hasActive
                  ? active!.currentRung
                  : sessions > 0
                  ? best
                  : 1,
              accent: hasActive ? _red : _red,
              empty: !hasActive && sessions == 0,
            ),
          ),
        ),
      ],
    );
  }

  Widget _activeState(LadderProvider ladder, LadderSession session) {
    final paused = session.status == LadderStatus.paused;
    final resting = session.isResting && !paused;
    final remaining =
    (1 - ladder.restProgress).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 43,
            height: 43,
            child: resting
                ? LadderRestRing(
              value: remaining,
              size: 43,
              stroke: 3.5,
              color: _red,
              child: Center(
                child: Text(
                  '${ladder.restLeft}',
                  style: lNum(size: 14, color: _paper),
                ),
              ),
            )
                : Center(
              child: Icon(
                paused ? Icons.pause_rounded : Icons.bolt_rounded,
                color: _red,
                size: 25,
              ),
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paused
                      ? 'ТРЕНИРОВКА НА ПАУЗЕ'
                      : resting
                      ? 'ВОССТАНОВЛЕНИЕ'
                      : 'СЛЕДУЮЩИЙ ПОДХОД',
                  style: TextStyle(
                    color: _red,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    shadows: _halo,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  session.isVersus
                      ? 'Ход: ${session.currentPlayer.emoji} '
                      '${session.currentPlayer.name}'
                      : resting
                      ? 'Готовься к ступени ${session.currentRung}'
                      : '${session.ownerReps} повторов · пик '
                      '${session.peakRung}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _paper,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    shadows: _halo,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.arrow_forward_rounded,
            color: _red,
            size: 21,
          ),
        ],
      ),
    );
  }

  Widget _historyState({
    required int weekReps,
    required int streak,
    required int sessions,
  }) {
    return Column(
      children: [
        Divider(height: 1, thickness: 1, color: _line),
        const SizedBox(height: 13),
        Row(
          children: [
            Expanded(
              child: _metric(
                value: _formatNumber(weekReps),
                label: 'ПОВТОРЕНИЙ / 7 ДНЕЙ',
                accent: _red,
              ),
            ),
            _verticalRule(),
            Expanded(
              child: _metric(
                value: '$streak',
                label: 'ДНЕЙ СЕРИИ',
                accent: _paper,
              ),
            ),
            _verticalRule(),
            Expanded(
              child: _metric(
                value: '$sessions',
                label: 'ТРЕНИРОВОК',
                accent: _paper,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _firstSessionState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(height: 1, thickness: 1, color: _line),
        const SizedBox(height: 13),
        Row(
          children: [
            const _MicroStep(),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                'Повторы растут постепенно. '
                    'Твой предел определяет только твоя форма.',
                style: TextStyle(
                  color: _paper.withValues(alpha: .76),
                  fontSize: 11,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  shadows: _halo,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _metric({
    required String value,
    required String label,
    required Color accent,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: accent,
            fontSize: widget.compact ? 21 : 24,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
            fontFeatures: const [ui.FontFeature.tabularFigures()],
            shadows: _halo,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 2,
          style: TextStyle(
            color: _muted,
            fontSize: 7,
            height: 1.2,
            fontWeight: FontWeight.w800,
            letterSpacing: .55,
            shadows: _halo,
          ),
        ),
      ],
    );
  }

  Widget _verticalRule() => Container(
    width: 1,
    height: 35,
    margin: const EdgeInsets.symmetric(horizontal: 10),
    color: _line,
  );

  Widget _bottomActions({
    required bool hasActive,
    required LadderSession? active,
  }) {
    return Row(
      children: [
        Expanded(
          child: _PrimaryAction(
            label: hasActive ? 'ПРОДОЛЖИТЬ' : 'НАЧАТЬ ПОДЪЁМ',
            onTap: () {
              HapticFeedback.mediumImpact();
              if (hasActive) {
                _openSession(active!.id);
              } else {
                _openSetup();
              }
            },
          ),
        ),
        const SizedBox(width: 10),
        if (widget.compact)
          _IconAction(
            icon: Icons.insights_rounded,
            tooltip: 'Статистика',
            onTap: _openStats,
            large: true,
          )
        else
          _SecondaryAction(
            label: 'АНАЛИТИКА',
            onTap: _openStats,
          ),
      ],
    );
  }

  String _formatNumber(int value) {
    if (value < 1000) return '$value';
    return '${(value / 1000).toStringAsFixed(1)}k';
  }
}

class _BrandMark extends StatelessWidget {
  final bool active;
  const _BrandMark({required this.active});

  @override
  Widget build(BuildContext context) {
    final dark = Zal.isDark;
    return SizedBox(
      width: 17,
      height: 17,
      child: CustomPaint(
        painter: _MiniAscentPainter(
          color: active
              ? const Color(0xFFFF594D)
              : (dark ? const Color(0xFFF4F1EA) : const Color(0xFF1A1D20)),
        ),
      ),
    );
  }
}

class _MiniAscentPainter extends CustomPainter {
  final Color color;
  const _MiniAscentPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;
    final path = Path()
      ..moveTo(1, size.height - 2)
      ..lineTo(5, size.height - 2)
      ..lineTo(5, size.height - 7)
      ..lineTo(10, size.height - 7)
      ..lineTo(10, 2)
      ..lineTo(size.width - 1, 2);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _MiniAscentPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _MicroStep extends StatelessWidget {
  const _MicroStep();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 39,
      height: 31,
      child: CustomPaint(
        painter: _AscentGlyphPainter(
          rung: 2,
          accent: const Color(0xFFFF594D),
          empty: true,
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool large;

  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    final dark = Zal.isDark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(large ? 15 : 12),
          child: Container(
            width: large ? 49 : 34,
            height: large ? 49 : 34,
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF191E22) : Colors.white,
              borderRadius: BorderRadius.circular(large ? 15 : 12),
              border: Border.all(
                  color: dark
                      ? const Color(0xFF343B3F)
                      : const Color(0xFFD1D5D8)),
            ),
            child: Icon(
              icon,
              color: dark ? const Color(0xFFF4F1EA) : const Color(0xFF1A1D20),
              size: large ? 20 : 17,
            ),
          ),
        ),
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PrimaryAction({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFF594D),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: SizedBox(
          height: 50,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF171719),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.05,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.arrow_upward_rounded,
                  color: Color(0xFF171719),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _SecondaryAction({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dark = Zal.isDark;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
                color: dark
                    ? const Color(0xFF41494D)
                    : const Color(0xFFD1D5D8)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.insights_rounded,
                color: dark
                    ? const Color(0xFFB8BDBB)
                    : const Color(0xFF5A6265),
                size: 16,
              ),
              const SizedBox(width: 7),
              Text(
                'АНАЛИТИКА',
                style: TextStyle(
                  color: dark
                      ? const Color(0xFFB8BDBB)
                      : const Color(0xFF5A6265),
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AscentGlyphPainter extends CustomPainter {
  final int rung;
  final Color accent;
  final bool empty;

  const _AscentGlyphPainter({
    required this.rung,
    required this.accent,
    required this.empty,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final count = 5;
    final gap = size.width * .035;
    final stepWidth = (size.width - gap * (count - 1)) / count;
    final maxHeight = size.height * .82;
    final base = size.height * .94;

    for (var i = 0; i < count; i++) {
      final fraction = (i + 1) / count;
      final height = maxHeight * fraction;
      final x = i * (stepWidth + gap);
      final y = base - height;
      final reached = !empty && i < rung.clamp(0, count);

      final fill = Paint()
        ..color = reached
            ? accent.withValues(alpha: i == rung.clamp(1, count) - 1 ? 1 : .55)
            : const Color(0xFF30373B);
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, stepWidth, height),
        const Radius.circular(3),
      );
      canvas.drawRRect(rrect, fill);

      final top = Paint()
        ..color = reached
            ? const Color(0xFFFFA29A)
            : const Color(0xFF51595D)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(x + 2, y + 1),
        Offset(x + stepWidth - 2, y + 1),
        top,
      );
    }

    final endpoint = Offset(
      size.width - stepWidth * .5,
      base - maxHeight,
    );
    final pointPaint = Paint()..color = accent;
    canvas.drawCircle(endpoint, size.width * .035, pointPaint);
  }

  @override
  bool shouldRepaint(covariant _AscentGlyphPainter oldDelegate) =>
      oldDelegate.rung != rung ||
          oldDelegate.accent != accent ||
          oldDelegate.empty != empty;
}
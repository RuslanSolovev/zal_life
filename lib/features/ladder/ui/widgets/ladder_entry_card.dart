
// features/ladder/ui/widgets/ladder_entry_card.dart
//
// ZAL LIFE — ATHLETIC LADDER / EDITORIAL 2026
//
// Новый визуальный язык:
// • Светлая архитектура, выразительная типографика.
// • Авторская графика лестницы вместо стандартной иконки.
// • Хвойный, графитовый и терракотовый акценты.
// • Активная сессия с живым отсчётом отдыха.
// • Сохранены все сценарии и бизнес-логика.
//
// Полная замена файла.

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/ladder_models.dart';
import '../../providers/ladder_provider.dart';
import '../ladder_ui.dart';
import '../screens/ladder_session_screen.dart';
import '../screens/ladder_setup_screen.dart';
import '../screens/ladder_stats_screen.dart';

class LadderEntryCard extends StatefulWidget {
  /// Компактная версия для плотного дашборда.
  final bool compact;
  final EdgeInsetsGeometry margin;

  const LadderEntryCard({
    super.key,
    this.compact = false,
    this.margin = const EdgeInsets.symmetric(horizontal: 18),
  });

  @override
  State<LadderEntryCard> createState() => _LadderEntryCardState();
}

class _LadderEntryCardState extends State<LadderEntryCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  bool _reduce = false;

  @override
  void initState() {
    super.initState();

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat(reverse: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final reduce =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    if (reduce != _reduce) {
      _reduce = reduce;
      reduce ? _pulse.stop() : _pulse.repeat(reverse: true);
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
    ladderPush(
      context,
      LadderSessionScreen(sessionId: id),
    );
  }

  void _openStats() {
    ladderPush(context, const LadderStatsScreen());
  }

  @override
  Widget build(BuildContext context) {
    final ladder = context.watch<LadderProvider>();
    final active = ladder.active;
    final hasActive = active != null && active.isLive;

    final sessions = ladder.history().length;

    final best = LadderExercise.values
        .map((e) => ladder.statsFor(e).bestRung)
        .fold<int>(0, (m, v) => v > m ? v : m);

    return Padding(
      padding: widget.margin,
      child: LadderPressable(
        scale: .987,
        haptic: false,
        onTap: () {
          HapticFeedback.selectionClick();

          if (hasActive) {
            _openSession(active!.id);
          } else {
            _openSetup();
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8F8F3),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: const Color(0xFFE5E8DF),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF24382C)
                    .withValues(alpha: .055),
                blurRadius: 24,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: Stack(
              children: [
                Positioned(
                  right: -48,
                  top: -62,
                  child: IgnorePointer(
                    child: Container(
                      width: 190,
                      height: 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFF9AB49A)
                                .withValues(alpha: .18),
                            const Color(0xFF9AB49A)
                                .withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Padding(
                  padding: EdgeInsets.all(
                    widget.compact ? 15 : 19,
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      _header(
                        hasActive,
                        active,
                        sessions,
                      ),

                      const SizedBox(height: 17),

                      _hero(
                        ladder,
                        hasActive,
                        active,
                        best,
                        sessions,
                      ),

                      if (hasActive) ...[
                        const SizedBox(height: 16),
                        _activeStrip(ladder, active!),
                      ] else if (sessions > 0) ...[
                        if (!widget.compact) ...[
                          const SizedBox(height: 15),
                          _recordsRow(ladder),
                        ],
                        const SizedBox(height: 15),
                        _statsStrip(ladder, best),
                      ] else ...[
                        const SizedBox(height: 15),
                        _firstRunHint(),
                      ],

                      const SizedBox(height: 17),

                      _actions(hasActive, active),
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

  // ─────────────────────────────────────────────────────────────
  // HEADER
  // ─────────────────────────────────────────────────────────────

  Widget _header(
      bool hasActive,
      LadderSession? active,
      int sessions,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: hasActive
                ? const Color(0xFFCA795C)
                : const Color(0xFF67866C),
            shape: BoxShape.circle,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            hasActive
                ? 'ТВОЯ ТРЕНИРОВКА'
                : 'ZAL LIFE  /  TRAINING METHOD',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.65,
              color: Color(0xFF778176),
            ),
          ),
        ),

        if (hasActive)
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, __) {
              final opacity =
              _reduce ? 1.0 : .65 + _pulse.value * .35;

              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5E9E2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: const Color(0xFFC87554)
                            .withValues(alpha: opacity),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'LIVE',
                      style: TextStyle(
                        color: Color(0xFFAC6248),
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              );
            },
          )
        else
          LadderRoundBtn(
            icon: Icons.insights_rounded,
            tooltip: 'Статистика лесенки',
            size: 36,
            onTap: _openStats,
          ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // HERO
  // ─────────────────────────────────────────────────────────────

  Widget _hero(
      LadderProvider ladder,
      bool hasActive,
      LadderSession? active,
      int best,
      int sessions,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          flex: 11,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Лесенка',
                style: LT.title2.copyWith(
                  fontSize: widget.compact ? 27 : 32,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.5,
                  color: const Color(0xFF202C25),
                ),
              ),

              const SizedBox(height: 8),

              Text(
                hasActive
                    ? '${active!.exercise.title} · '
                    '${active.isVersus ? "командная" : "соло"}'
                    : 'Прогресс через повторение.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF7B867B),
                  fontSize: 11,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                ),
              ),

              const SizedBox(height: 15),

              if (hasActive)
                _heroMetric(
                  label: 'ТЕКУЩАЯ СТУПЕНЬ',
                  value: '${active!.currentRung}',
                  suffix: ' / ${active.peakRung} пик',
                  accent: const Color(0xFF55775F),
                )
              else
                _heroMetric(
                  label: sessions > 0
                      ? 'ЛИЧНЫЙ РЕКОРД'
                      : 'ТВОЯ ЦЕЛЬ',
                  value: sessions > 0 ? '$best' : '∞',
                  suffix: sessions > 0
                      ? ' ступеней'
                      : ' выше и выше',
                  accent: const Color(0xFF55775F),
                ),
            ],
          ),
        ),

        const SizedBox(width: 5),

        Expanded(
          flex: 10,
          child: SizedBox(
            height: widget.compact ? 105 : 125,
            child: CustomPaint(
              painter: _LadderArtworkPainter(
                activeRung: hasActive
                    ? active!.currentRung
                    : sessions > 0
                    ? best
                    : 0,
                accent: hasActive
                    ? const Color(0xFFC47B5D)
                    : const Color(0xFF68866D),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _heroMetric({
    required String label,
    required String value,
    required String suffix,
    required Color accent,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 8,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
            color: Color(0xFF929A8F),
          ),
        ),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 31,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -1.6,
                color: accent,
                fontFeatures: const [
                  ui.FontFeature.tabularFigures(),
                ],
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                suffix,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF899187),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ACTIVE SESSION
  // ─────────────────────────────────────────────────────────────

  Widget _activeStrip(
      LadderProvider ladder,
      LadderSession s,
      ) {
    final paused = s.status == LadderStatus.paused;
    final resting = s.isResting && !paused;

    final remaining =
    (1 - ladder.restProgress).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF1E9),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFDCE5D8),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 49,
            height: 49,
            child: resting
                ? LadderRestRing(
              value: remaining,
              size: 49,
              stroke: 4.5,
              color: const Color(0xFF66866D),
              child: Center(
                child: Text(
                  '${ladder.restLeft}',
                  style: lNum(
                    size: 16,
                    color: const Color(0xFF344A3B),
                  ),
                ),
              ),
            )
                : Container(
              decoration: BoxDecoration(
                color: paused
                    ? const Color(0xFFE0E5DC)
                    : const Color(0xFF345441),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: paused
                  ? const Icon(
                Icons.pause_rounded,
                color: Color(0xFF55775F),
                size: 23,
              )
                  : Text(
                '${s.currentRung}',
                style: lNum(
                  size: 21,
                  color: const Color(0xFFD8E9C9),
                ),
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
                      : 'ТВОЙ ТЕКУЩИЙ ПОДХОД',
                  style: const TextStyle(
                    fontSize: 8,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF65806A),
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  s.isVersus
                      ? 'Ход: ${s.currentPlayer.emoji} '
                      '${s.currentPlayer.name}'
                      : resting
                      ? 'Следующая ступень ${s.currentRung}'
                      : '${s.ownerReps} повторов · пик ${s.peakRung}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF354439),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          const Icon(
            Icons.arrow_forward_rounded,
            color: Color(0xFF54745B),
            size: 22,
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // RECORDS
  // ─────────────────────────────────────────────────────────────

  Widget _recordsRow(LadderProvider ladder) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'РЕКОРДЫ ПО УПРАЖНЕНИЯМ',
          style: TextStyle(
            color: Color(0xFF929A8F),
            fontSize: 8,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 9),

        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: LadderExercise.values.map((ex) {
            final st = ladder.statsFor(ex);
            final ink = lInkAccent(ex.accent);

            return Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFE8EAE3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    ex.emoji,
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    st.isEmpty ? '—' : '${st.bestRung}',
                    style: lNum(
                      size: 13,
                      color: ink,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // STATISTICS
  // ─────────────────────────────────────────────────────────────

  Widget _statsStrip(
      LadderProvider ladder,
      int best,
      ) {
    final week = ladder.repsInLastDays(7);
    final streak = ladder.streakDays;
    final total = ladder.history().length;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 13,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF1EB),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Expanded(
            child: _stat(
              value: '$week',
              label: 'ПОВТОРОВ',
              color: const Color(0xFF52745A),
            ),
          ),

          _separator(),

          Expanded(
            child: _stat(
              value: '$streak',
              label: 'ДНЕЙ ПОДРЯД',
              color: streak > 0
                  ? const Color(0xFFBC795B)
                  : const Color(0xFF7F8980),
            ),
          ),

          _separator(),

          Expanded(
            child: _stat(
              value: '$total',
              label: 'ТРЕНИРОВОК',
              color: const Color(0xFF394A3E),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat({
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 23,
            height: 1,
            fontWeight: FontWeight.w900,
            letterSpacing: -.8,
            color: color,
            fontFeatures: const [
              ui.FontFeature.tabularFigures(),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 7,
            letterSpacing: .65,
            fontWeight: FontWeight.w800,
            color: Color(0xFF929A8F),
          ),
        ),
      ],
    );
  }

  Widget _separator() {
    return Container(
      height: 32,
      width: 1,
      color: const Color(0xFFDCE1D8),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // FIRST RUN
  // ─────────────────────────────────────────────────────────────

  Widget _firstRunHint() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF2EA),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: const BoxDecoration(
              color: Color(0xFFDDE7D8),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.trending_up_rounded,
              size: 19,
              color: Color(0xFF54745B),
            ),
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Text(
              widget.compact
                  ? '1 → 2 → 3… Поднимайся ступень за ступенью.'
                  : 'Один повтор. Отдых. Два повтора. '
                  'Постепенно увеличивай нагрузку. '
                  'Приложение само ведёт тебя по ступеням.',
              style: const TextStyle(
                fontSize: 10.5,
                height: 1.45,
                fontWeight: FontWeight.w500,
                color: Color(0xFF68766A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ACTIONS
  // ─────────────────────────────────────────────────────────────

  Widget _actions(
      bool hasActive,
      LadderSession? active,
      ) {
    return Row(
      children: [
        Expanded(
          child: LadderPrimaryButton(
            label: hasActive
                ? 'ПРОДОЛЖИТЬ'
                : 'НАЧАТЬ ЛЕСЕНКУ',
            icon: Icons.arrow_forward_rounded,
            height: 49,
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

        const SizedBox(width: 9),

        if (widget.compact)
          LadderRoundBtn(
            icon: Icons.insights_rounded,
            tooltip: 'Статистика',
            size: 49,
            onTap: _openStats,
          )
        else
          SizedBox(
            width: 112,
            child: LadderGhostButton(
              label: 'АНАЛИЗ',
              icon: Icons.insights_rounded,
              onTap: _openStats,
            ),
          ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
// CUSTOM STAIRCASE ARTWORK
// ═══════════════════════════════════════════════════════════════

class _LadderArtworkPainter extends CustomPainter {
  final int activeRung;
  final Color accent;

  const _LadderArtworkPainter({
    required this.activeRung,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stepCount = 6;
    final stepWidth = w * .115;
    final stepGap = w * .018;
    final stepHeight = h * .105;
    final baseY = h * .83;

    final muted = const Color(0xFFDDE4D9);
    final dark = const Color(0xFF4F6F58);

    // Мягкая подложка.
    final glowPaint = Paint()
      ..shader = ui.Gradient.radial(
        Offset(w * .59, h * .55),
        w * .7,
        [
          accent.withValues(alpha: .12),
          accent.withValues(alpha: 0),
        ],
      );

    canvas.drawCircle(
      Offset(w * .59, h * .55),
      w * .7,
      glowPaint,
    );

    // Ступени.
    for (int i = 0; i < stepCount; i++) {
      final x = i * (stepWidth + stepGap);
      final elevation = (i + 1) * stepHeight;
      final y = baseY - elevation;

      final rung = i + 1;
      final selected = activeRung >= rung;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          x,
          y,
          stepWidth,
          elevation,
        ),
        const Radius.circular(5),
      );

      final color = selected
          ? Color.lerp(dark, accent, .42)!
          : muted;

      final shadow = Paint()
        ..color = color.withValues(alpha: .13)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          4,
        );

      canvas.drawRRect(
        rect.shift(const Offset(0, 3)),
        shadow,
      );

      final fill = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      canvas.drawRRect(rect, fill);

      // Верхняя грань.
      final top = Paint()
        ..color = selected
            ? Color.lerp(accent, Colors.white, .35)!
            : const Color(0xFFE9EEE6)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(x + 3, y + 1),
        Offset(x + stepWidth - 3, y + 1),
        top,
      );
    }

    // Восходящая линия.
    final line = Path()
      ..moveTo(w * .03, h * .91)
      ..lineTo(w * .25, h * .91)
      ..lineTo(w * .25, h * .76)
      ..lineTo(w * .43, h * .76)
      ..lineTo(w * .43, h * .61)
      ..lineTo(w * .61, h * .61)
      ..lineTo(w * .61, h * .46)
      ..lineTo(w * .79, h * .46)
      ..lineTo(w * .79, h * .30)
      ..lineTo(w * .96, h * .30);

    final pathPaint = Paint()
      ..color = accent.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(line, pathPaint);

    // Финальная точка роста.
    final point = Offset(w * .96, h * .30);

    canvas.drawCircle(
      point,
      5,
      Paint()..color = accent.withValues(alpha: .13),
    );

    canvas.drawCircle(
      point,
      2.8,
      Paint()..color = accent,
    );

    // Декоративные отметки.
    final dotPaint = Paint()
      ..color = const Color(0xFF8DA18B)
          .withValues(alpha: .35);

    for (int i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(w * (.70 + i * .085), h * .91),
        1.7,
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(
      covariant _LadderArtworkPainter oldDelegate,
      ) {
    return oldDelegate.activeRung != activeRung ||
        oldDelegate.accent != accent;
  }
}

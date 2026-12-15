// features/onboarding/steps/welcome_step.dart
// Экран 0 · Приветствие: тёмный вход + живая лента суток.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/mini_river_preview.dart';
import '../widgets/onboarding_theme.dart';

class WelcomeStep extends StatelessWidget {
  final OnboardingController controller;

  const WelcomeStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Scaffold(
      backgroundColor: ZalTokens.forest,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Duration(milliseconds: reduce ? 0 : 600),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, child) => Opacity(
                    opacity: t,
                    child: Transform.translate(
                      offset: Offset(0, 16 * (1 - t)),
                      child: child,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Марка ──
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: ZalTokens.lime,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: Text(
                                '🌿',
                                style: TextStyle(fontSize: 16),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'ZAL LIFE',
                            style: GoogleFonts.inter(
                              color: ZalTokens.lime,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.4,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 44),

                      // ── Заголовок ──
                      Text(
                        'Собери\nсвой день',
                        style: GoogleFonts.manrope(
                          color: ZalTokens.cream,
                          fontSize: 46,
                          height: 1.0,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -2.2,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Пара минут — и приложение знает твой ритм: '
                            'подъём, работу, дорогу, еду и тренировки. '
                            'Всё можно поменять позже.',
                        style: GoogleFonts.inter(
                          color: ZalTokens.cream.withOpacity(.65),
                          fontSize: 13.5,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // ── Живая лента суток ──
                      _WelcomeRibbon(draft: controller.draft),

                      const SizedBox(height: 28),

                      // ── Ценности ──
                      _DarkValueTile(
                        emoji: '🌊',
                        title: 'Таймлайн-река',
                        subtitle:
                        'День целиком: работа, дорога, еда, зал и сон',
                        delay: 0.15,
                        reduce: reduce,
                      ),
                      const SizedBox(height: 10),
                      _DarkValueTile(
                        emoji: '⚡',
                        title: 'Батарея энергии',
                        subtitle:
                        'Нагрузка и восстановление считаются честно',
                        delay: 0.25,
                        reduce: reduce,
                      ),
                      const SizedBox(height: 10),
                      _DarkValueTile(
                        emoji: '🎯',
                        title: 'Нормы под тебя',
                        subtitle:
                        'Калории, сон и шаги — из твоего веса и графика',
                        delay: 0.35,
                        reduce: reduce,
                      ),
                      const SizedBox(height: 28),

                      // ── Футер ──
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: ZalTokens.cream.withOpacity(.5),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '~3 минуты · черновик сохраняется сам',
                            style: GoogleFonts.inter(
                              color: ZalTokens.cream.withOpacity(.5),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── CTA внизу ──
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: _WelcomeCTA(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    controller.next();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// ЖИВАЯ ЛЕНТА СУТОК
// ============================================================
class _WelcomeRibbon extends StatefulWidget {
  final OnboardingDraft draft;
  const _WelcomeRibbon({required this.draft});

  @override
  State<_WelcomeRibbon> createState() => _WelcomeRibbonState();
}

class _WelcomeRibbonState extends State<_WelcomeRibbon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    final reduce = WidgetsBinding
        .instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: reduce ? 0 : 1500),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final segs = buildDayPreview(widget.draft);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ZalTokens.nightSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZalTokens.nightLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'ТВОЙ ДЕНЬ',
                style: GoogleFonts.inter(
                  color: ZalTokens.cream.withOpacity(.5),
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const Spacer(),
              Text(
                '24 часа',
                style: GoogleFonts.inter(
                  color: ZalTokens.cream.withOpacity(.5),
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── Горизонтальная лента ──
          SizedBox(
            height: 54,
            child: LayoutBuilder(builder: (ctx, cons) {
              final W = cons.maxWidth;
              return Stack(
                children: [
                  // Track
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: ZalTokens.cream.withOpacity(.06),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                  // Segments
                  for (var i = 0; i < segs.length; i++)
                    ..._spans(segs[i], i, W),
                ],
              );
            }),
          ),
          const SizedBox(height: 12),

          // ── Легенда ──
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              _legend('🌅', 'подъём', ZalTokens.yellow),
              _legend('💼', 'работа', ZalTokens.forest),
              _legend('🍽', 'еда', ZalTokens.peach),
              _legend('💪', 'спорт', ZalTokens.sage),
              _legend('😴', 'сон', ZalTokens.blue),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _spans(PreviewSegment s, int index, double W) {
    // Обрабатываем wrap вокруг полуночи (сон с 23:00 до 07:00 и т.п.)
    final pieces = <(double, double)>[];
    final startF = (s.start / 1440).clamp(0.0, 1.0);
    final endF = (s.end / 1440).clamp(0.0, 2.0);
    if (endF <= 1.0) {
      pieces.add((startF, endF));
    } else {
      pieces.add((startF, 1.0));
      pieces.add((0.0, (endF - 1.0).clamp(0.0, 1.0)));
    }

    // Ступенчатое появление
    final appearAt = 0.1 + (index / 8) * 0.6;
    final t = Curves.easeOutCubic.transform(
      ((_ctrl.value - appearAt) / 0.25).clamp(0.0, 1.0),
    );

    return pieces.map((p) {
      final (a, b) = p;
      final w = ((b - a) * W).clamp(2.0, W);
      return Positioned(
        left: a * W,
        top: 0,
        bottom: 0,
        width: w,
        child: Opacity(
          opacity: t,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: s.color.withOpacity(.32),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: s.color.withOpacity(.45),
                width: 1,
              ),
            ),
            alignment: Alignment.center,
            child: w >= 28
                ? Text(s.emoji, style: const TextStyle(fontSize: 12))
                : null,
          ),
        ),
      );
    }).toList();
  }

  Widget _legend(String emoji, String label, Color c) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: GoogleFonts.inter(
            color: ZalTokens.cream.withOpacity(.7),
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// ТЁМНЫЙ VALUE TILE
// ============================================================
class _DarkValueTile extends StatefulWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final double delay;
  final bool reduce;

  const _DarkValueTile({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.delay,
    required this.reduce,
  });

  @override
  State<_DarkValueTile> createState() => _DarkValueTileState();
}

class _DarkValueTileState extends State<_DarkValueTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.reduce ? 0 : 460),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    Future.delayed(
      Duration(milliseconds: (widget.delay * 1000).round()),
          () {
        if (mounted) _ctrl.forward();
      },
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, 10 * (1 - _anim.value)),
        child: Opacity(
          opacity: _anim.value,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: ZalTokens.nightSoft.withOpacity(.55),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: ZalTokens.nightLine.withOpacity(.8),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: ZalTokens.cream.withOpacity(.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    widget.emoji,
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: GoogleFonts.manrope(
                          color: ZalTokens.cream,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.subtitle,
                        style: GoogleFonts.inter(
                          color: ZalTokens.cream.withOpacity(.55),
                          fontSize: 10.5,
                          height: 1.4,
                        ),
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
}

// ============================================================
// CTA (lime на тёмном)
// ============================================================
class _WelcomeCTA extends StatefulWidget {
  final VoidCallback onTap;
  const _WelcomeCTA({required this.onTap});

  @override
  State<_WelcomeCTA> createState() => _WelcomeCTAState();
}

class _WelcomeCTAState extends State<_WelcomeCTA> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: double.infinity,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ZalTokens.lime,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            'НАЧАТЬ',
            style: GoogleFonts.inter(
              color: ZalTokens.forest,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}
// features/onboarding/steps/welcome_step.dart
// Экран 0 · Приветствие: ценность флоу и вход в настройку.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

class _Zal {
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const line = Color(0xFFEBEDE6);
  static const forest = Color(0xFF2A3B2E);
  static const lime = Color(0xFFD6E99E);
  static const sage = Color(0xFF7BA184);
  static const peach = Color(0xFFC89272);
  static const blue = Color(0xFF8CA6C9);
}

class WelcomeStep extends StatelessWidget {
  final OnboardingController controller;

  const WelcomeStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: controller,
      nextLabel: 'Начать',
      child: Stack(
        children: [
          // ── Фон: единственное очень тихое пятно ──
          Positioned(
            right: -100,
            top: -100,
            child: IgnorePointer(
              child: Container(
                width: 320,
                height: 320,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _Zal.sage.withOpacity(.06),
                      _Zal.sage.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── КОНТЕНТ ──
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: reduce ? 0 : 600),
                curve: Curves.easeOutCubic,
                builder: (_, t, __) => Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 16 * (1 - t)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Марка
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: _Zal.forest,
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
                                color: _Zal.forest,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2.4,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 44),

                        // Заголовок
                        Text(
                          'Собери\nсвой день',
                          style: GoogleFonts.manrope(
                            color: _Zal.ink,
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
                            color: _Zal.muted,
                            fontSize: 13.5,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 36),

                        // Ценности
                        _ValueTile(
                          emoji: '🌊',
                          accent: _Zal.sage,
                          title: 'Таймлайн-река',
                          subtitle:
                          'День целиком: работа, дорога, еда, зал и сон',
                          delay: 0.10,
                          reduce: reduce,
                        ),
                        const SizedBox(height: 10),
                        _ValueTile(
                          emoji: '⚡',
                          accent: _Zal.peach,
                          title: 'Батарея энергии',
                          subtitle:
                          'Нагрузка и восстановление считаются честно',
                          delay: 0.20,
                          reduce: reduce,
                        ),
                        const SizedBox(height: 10),
                        _ValueTile(
                          emoji: '🎯',
                          accent: _Zal.blue,
                          title: 'Нормы под тебя',
                          subtitle:
                          'Калории, сон и шаги — из твоего веса и графика',
                          delay: 0.30,
                          reduce: reduce,
                        ),
                        const SizedBox(height: 32),

                        // Футер
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 14,
                              color: _Zal.muted,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '~3 минуты · черновик сохраняется сам',
                              style: GoogleFonts.inter(
                                color: _Zal.muted,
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
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueTile extends StatefulWidget {
  final String emoji;
  final Color accent;
  final String title;
  final String subtitle;
  final double delay;
  final bool reduce;

  const _ValueTile({
    required this.emoji,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.delay,
    required this.reduce,
  });

  @override
  State<_ValueTile> createState() => _ValueTileState();
}

class _ValueTileState extends State<_ValueTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.reduce ? 0 : 500),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    Future.delayed(
      Duration(milliseconds: (widget.delay * 1000).round()),
          () {
        if (mounted) _controller.forward();
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) => Transform.translate(
        offset: Offset(0, 12 * (1 - _animation.value)),
        child: Opacity(
          opacity: _animation.value,
          child: Material(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => HapticFeedback.selectionClick(),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _Zal.line),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: widget.accent.withOpacity(.10),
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
                              color: _Zal.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.2,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.subtitle,
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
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
        ),
      ),
    );
  }
}
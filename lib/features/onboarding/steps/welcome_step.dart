// features/onboarding/steps/welcome_step.dart
// Экран 0 · Приветствие: ценность флоу и вход в настройку.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const blue = Color(0xFF7296C6);
  static const peach = Color(0xFFC98760);
}

class WelcomeStep extends StatelessWidget {
  final OnboardingController controller;

  const WelcomeStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return OnboardingScaffold(
      controller: controller,
      nextLabel: 'Начать',
      child: Stack(
        children: [
          // Мягкие радиальные пятна фона.
          Positioned(
            right: -70,
            top: -40,
            child: IgnorePointer(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _Zal.sage.withOpacity(.14),
                      _Zal.sage.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: -80,
            bottom: -60,
            child: IgnorePointer(
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _Zal.lime.withOpacity(.16),
                      _Zal.lime.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── МАРКА ──
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: _Zal.forest,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Center(
                          child: Text(
                            '🌿',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 9),
                      Text(
                        'ZAL LIFE',
                        style: GoogleFonts.inter(
                          color: _Zal.forest,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 34),
                  // ── ЗАГОЛОВОК ──
                  Text(
                    'Собери\nсвой день',
                    style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 44,
                      height: 1.02,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -2.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Пара минут — и приложение знает твой ритм: '
                        'подъём, работу, дорогу, еду и тренировки. '
                        'Всё можно поменять позже в настройках.',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 13.5,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 34),
                  _valueTile(
                    emoji: '🌊',
                    accent: _Zal.sage,
                    title: 'Таймлайн-река',
                    subtitle: 'День целиком: работа, дорога, еда, зал и сон',
                  ),
                  const SizedBox(height: 10),
                  _valueTile(
                    emoji: '⚡',
                    accent: _Zal.peach,
                    title: 'Батарея энергии',
                    subtitle: 'Нагрузка и восстановление считаются честно',
                  ),
                  const SizedBox(height: 10),
                  _valueTile(
                    emoji: '🎯',
                    accent: _Zal.blue,
                    title: 'Нормы под тебя',
                    subtitle: 'Калории, сон и шаги — из твоего веса и графика',
                  ),
                  const SizedBox(height: 30),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: _Zal.muted,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '~3 минуты · черновик сохраняется сам',
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _valueTile({
    required String emoji,
    required Color accent,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _Zal.line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF344333).withOpacity(.04),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent.withOpacity(.13),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withOpacity(.28)),
            ),
            child: Text(emoji, style: const TextStyle(fontSize: 19)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 10.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
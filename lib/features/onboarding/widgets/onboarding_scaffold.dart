// features/onboarding/widgets/onboarding_scaffold.dart
// Каркас шага онбординга: прогресс по главам, назад/пропустить,
// заголовок шага и нижняя CTA-кнопка. Светлый editorial, как основной экран.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../onboarding_controller.dart';

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
}

class OnboardingScaffold extends StatelessWidget {
  final OnboardingController controller;
  final Widget child;

  /// Переопределение подписи кнопки (например, «СОБРАТЬ МОЙ ДЕНЬ»).
  final String? nextLabel;

  /// Переопределение действия кнопки (коммит в финале).
  final VoidCallback? onNextOverride;

  /// Спрятать нижнюю кнопку (шаг рисует свою).
  final bool hideNext;

  /// Вызов при «назад» на первом шаге (выход из флоу).
  final VoidCallback? onExit;

  const OnboardingScaffold({
    super.key,
    required this.controller,
    required this.child,
    this.nextLabel,
    this.onNextOverride,
    this.hideNext = false,
    this.onExit,
  });

  bool get _canSkip =>
      controller.step.skippable && !controller.isLast;

  String get _counter {
    final first = controller.chapterFirstIndex;
    final last = controller.chapterLastIndex;
    final cur = controller.stepIndex - first + 1;
    return '${controller.chapter.label} · $cur/${last - first + 1}';
  }

  @override
  Widget build(BuildContext context) {
    // ← ДОБАВЬ ЭТУ ОБЁРТКУ
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final viewInsets = MediaQuery.viewInsetsOf(context).bottom;
        final reduce =
            MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        final step = controller.step;

        return Scaffold(
          backgroundColor: _Zal.canvas,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ── ВЕРХ: назад · счётчик · пропустить ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      _circleBtn(
                        icon: Icons.arrow_back_rounded,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          if (controller.isFirst) {
                            onExit?.call();
                          } else {
                            controller.back();
                          }
                        },
                      ),
                      const Spacer(),
                      Text(
                        _counter,
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const Spacer(),
                      if (_canSkip)
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.next(force: true);
                          },
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: Text(
                                'мимо',
                                style: TextStyle(
                                  color: _Zal.muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(width: 44, height: 44),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // ── ПРОГРЕСС ПО ГЛАВАМ ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: List.generate(controller.chaptersCount, (i) {
                      final double fill = i < controller.chapterIndex
                          ? 1.0
                          : (i == controller.chapterIndex
                          ? controller.chapterProgress
                          : 0.0);
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: i == controller.chaptersCount - 1 ? 0 : 5,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: SizedBox(
                              height: 3,
                              child: Stack(
                                children: [
                                  const Positioned.fill(
                                    child: ColoredBox(color: _Zal.line),
                                  ),
                                  AnimatedFractionallySizedBox(
                                    duration: Duration(
                                      milliseconds: reduce ? 0 : 320,
                                    ),
                                    curve: Curves.easeOutCubic,
                                    widthFactor: fill.clamp(0.0, 1.0),
                                    child: const ColoredBox(
                                      color: _Zal.forest,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                // ── ЗАГОЛОВОК ШАГА ──
                if (step.title.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 30,
                            height: 1.05,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.4,
                          ),
                        ),
                        if (step.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            step.subtitle,
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                // ── КОНТЕНТ ШАГА ──
                Expanded(child: child),
                // ── CTA ──
                if (!hideNext)
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 8, 20, 16 + viewInsets),
                    child: SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton(
                        onPressed: controller.canNext
                            ? () {
                          HapticFeedback.lightImpact();
                          if (onNextOverride != null) {
                            onNextOverride!();
                          } else {
                            controller.next();
                          }
                        }
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: _Zal.ink,
                          disabledBackgroundColor: _Zal.line,
                          foregroundColor: _Zal.canvas,
                          disabledForegroundColor: _Zal.muted,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: Text(
                          nextLabel ?? 'Далее',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SizedBox(height: 16 + viewInsets),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _circleBtn({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _Zal.paper,
      shape: const CircleBorder(side: BorderSide(color: _Zal.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 19, color: _Zal.ink),
        ),
      ),
    );
  }
}
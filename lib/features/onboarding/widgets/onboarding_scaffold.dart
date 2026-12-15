// features/onboarding/widgets/onboarding_scaffold.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../onboarding_controller.dart';
import 'onboarding_theme.dart';

class OnboardingScaffold extends StatelessWidget {
  final OnboardingController controller;
  final Widget child;
  final String? nextLabel;
  final VoidCallback? onNextOverride;
  final bool hideNext;
  final bool hideTitle;
  final VoidCallback? onExit;

  const OnboardingScaffold({
    super.key,
    required this.controller,
    required this.child,
    this.nextLabel,
    this.onNextOverride,
    this.hideNext = false,
    this.hideTitle = false,
    this.onExit,
  });

  bool get _canSkip => controller.step.skippable && !controller.isLast;

  String get _counter {
    final first = controller.chapterFirstIndex;
    final last = controller.chapterLastIndex;
    final cur = controller.stepIndex - first + 1;
    return '${controller.chapter.label} · $cur/${last - first + 1}';
  }

  @override
  Widget build(BuildContext context) {
    final reduce =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final step = controller.step;
    final accent = chapterColor(controller.chapter);

    return Scaffold(
      backgroundColor: ZalTokens.canvas,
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
                  AnimatedDefaultTextStyle(
                    duration: Duration(milliseconds: reduce ? 0 : 260),
                    style: GoogleFonts.inter(
                      color: accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                    child: Text(_counter),
                  ),
                  const Spacer(),
                  if (_canSkip)
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.next(force: true);
                      },
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: Text(
                            'мимо',
                            style: GoogleFonts.inter(
                              color: ZalTokens.muted,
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

            // ── ПРОГРЕСС ПО ГЛАВАМ (5 цветных сегментов) ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: List.generate(controller.chaptersCount, (i) {
                  final chapter = OnboardingChapter.values[i];
                  final c = chapterColor(chapter);
                  final double fill = i < controller.chapterIndex
                      ? 1.0
                      : (i == controller.chapterIndex
                      ? controller.chapterProgress
                      : 0.0);
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right:
                        i == controller.chaptersCount - 1 ? 0 : 5,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: SizedBox(
                          height: 3,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: ColoredBox(
                                  color: c.withOpacity(.15),
                                ),
                              ),
                              AnimatedFractionallySizedBox(
                                duration: Duration(
                                  milliseconds: reduce ? 0 : 320,
                                ),
                                curve: Curves.easeOutCubic,
                                widthFactor: fill.clamp(0.0, 1.0),
                                child: ColoredBox(color: c),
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
            if (!hideTitle && step.title.isNotEmpty) ...[
              const SizedBox(height: 26),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: GoogleFonts.manrope(
                        color: ZalTokens.ink,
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
                          color: ZalTokens.muted,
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
            Flexible(
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: child,
                  ),
                ),
              ),
            ),

            // ── CTA ──
            if (!hideNext)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: _MotionCTA(
                  label: nextLabel ?? 'Далее',
                  enabled: controller.canNext,
                  onTap: () {
                    if (onNextOverride != null) {
                      onNextOverride!();
                    } else {
                      controller.next();
                    }
                  },
                ),
              )
            else
              const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: ZalTokens.paper,
      shape: const CircleBorder(
        side: BorderSide(color: ZalTokens.line),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 19, color: ZalTokens.ink),
        ),
      ),
    );
  }
}

// ============================================================
// MOTION CTA
// ============================================================
class _MotionCTA extends StatefulWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _MotionCTA({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  State<_MotionCTA> createState() => _MotionCTAState();
}

class _MotionCTAState extends State<_MotionCTA> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.enabled ? ZalTokens.ink : ZalTokens.line;
    final fg = widget.enabled ? ZalTokens.canvas : ZalTokens.muted;

    return GestureDetector(
      onTapDown: widget.enabled
          ? (_) => setState(() => _pressed = true)
          : null,
      onTapUp: widget.enabled
          ? (_) => setState(() => _pressed = false)
          : null,
      onTapCancel:
      widget.enabled ? () => setState(() => _pressed = false) : null,
      onTap: widget.enabled
          ? () {
        HapticFeedback.lightImpact();
        widget.onTap();
      }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: double.infinity,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            widget.label,
            style: GoogleFonts.inter(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}
// features/onboarding/steps/preview_step.dart
// Экран · Финал: река-герой, капсула, коммит и мостик к программам.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/mini_river_preview.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';

class PreviewStep extends StatefulWidget {
  final OnboardingController controller;
  final Future<bool> Function() onCommit;
  final VoidCallback onOpenNutrition;
  final VoidCallback onOpenFitness;
  final VoidCallback onDone;

  const PreviewStep({
    super.key,
    required this.controller,
    required this.onCommit,
    required this.onOpenNutrition,
    required this.onOpenFitness,
    required this.onDone,
  });

  @override
  State<PreviewStep> createState() => _PreviewStepState();
}

class _PreviewStepState extends State<PreviewStep> {
  bool _committing = false;
  bool _done = false;

  Future<void> _commit() async {
    if (_committing) return;
    HapticFeedback.mediumImpact();
    setState(() => _committing = true);

    final ok = await widget.onCommit();
    if (!mounted) return;

    setState(() {
      _committing = false;
      _done = ok;
    });

    if (ok) {
      HapticFeedback.heavyImpact();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Не удалось сохранить. Попробуй ещё раз.',
            style: GoogleFonts.inter(
              color: ZalTokens.ink,
              fontSize: 12,
            ),
          ),
          backgroundColor: ZalTokens.paper,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: widget.controller,
      hideNext: true,
      hideTitle: true,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduce ? 0 : 500),
          curve: Curves.easeOutCubic,
          builder: (_, t, __) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 14 * (1 - t)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),

                  // ── Поэтический заголовок ──
                  Text(
                    'Твой ритм\nсобран',
                    style: GoogleFonts.manrope(
                      color: ZalTokens.ink,
                      fontSize: 34,
                      height: 1.02,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.6,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Проверь превью — и нажми «Собрать день».',
                    style: GoogleFonts.inter(
                      color: ZalTokens.muted,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // ── РЕКА-ГЕРОЙ ──
                  _HeroRiver(
                    draft: d,
                    done: _done,
                    reduce: reduce,
                  ),
                  const SizedBox(height: 12),

                  // Пульс-подтверждение после коммита
                  AnimatedSize(
                    duration: Duration(milliseconds: reduce ? 0 : 320),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _done
                        ? Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 15,
                            color: ZalTokens.sage,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Ритм сохранён · сегодняшний день собран',
                            style: GoogleFonts.inter(
                              color: ZalTokens.ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 16),

                  // ── Сводка ──
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SummaryChip(
                        icon: Icons.local_fire_department_rounded,
                        label: '${d.kcalGoal}',
                        sub: 'ккал',
                        color: ZalTokens.peach,
                      ),
                      _SummaryChip(
                        icon: Icons.bedtime_rounded,
                        label: (d.sleepGoalMin / 60).toStringAsFixed(1),
                        sub: 'ч сна',
                        color: ZalTokens.blue,
                      ),
                      _SummaryChip(
                        icon: Icons.wb_sunny_rounded,
                        label: formatDayMinutes(d.wakeMin),
                        sub: 'подъём',
                        color: ZalTokens.forest,
                      ),
                      _SummaryChip(
                        icon: Icons.fitness_center_rounded,
                        label: '${d.workoutsPerWeek}',
                        sub: d.workoutsPerWeek > 0 ? 'трен/нед' : 'отдых',
                        color: ZalTokens.sage,
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),

                  AnimatedSwitcher(
                    duration: Duration(milliseconds: reduce ? 0 : 400),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.06),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child:
                    _done ? _buildBridgeSection() : _buildFormSection(d),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ── ФОРМА: капсула времени + коммит ──
  Widget _buildFormSection(OnboardingDraft d) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      key: const ValueKey('form'),
      children: [
        const _SectionLabel('Капсула времени · по желанию'),
        const SizedBox(height: 12),
        TextField(
          maxLines: 3,
          onChanged: (v) =>
              widget.controller.update((dd) => dd.capsuleText = v),
          style: GoogleFonts.inter(
            color: ZalTokens.ink,
            fontSize: 13.5,
            height: 1.55,
          ),
          cursorColor: ZalTokens.forest,
          decoration: InputDecoration(
            hintText: 'Чего ты хочешь от завтрашнего дня?\n'
                'Это сообщение останется только для тебя.',
            hintStyle: GoogleFonts.inter(
              color: ZalTokens.muted.withOpacity(.6),
              fontSize: 12.5,
              height: 1.55,
            ),
            filled: true,
            fillColor: ZalTokens.paper,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: ZalTokens.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: ZalTokens.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: ZalTokens.forest.withOpacity(.5),
                width: 1.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        _MotionCTA(
          enabled: !_committing,
          busy: _committing,
          label: 'СОБРАТЬ МОЙ ДЕНЬ',
          icon: Icons.arrow_forward_rounded,
          background: ZalTokens.forest,
          foreground: ZalTokens.lime,
          onTap: _commit,
        ),
      ],
    );
  }

  // ── МОСТИК: программы питания и тренировок ──
  Widget _buildBridgeSection() {
    return Column(
      key: const ValueKey('bridge'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BridgeCard(
          emoji: '🍽',
          title: 'Программа питания',
          subtitle: 'Блюда встанут в часы дня на таймлайне',
          accent: ZalTokens.peach,
          onTap: widget.onOpenNutrition,
        ),
        const SizedBox(height: 10),
        _BridgeCard(
          emoji: '💪',
          title: 'Программа тренировок',
          subtitle: 'Логи сами придут на таймлайн',
          accent: ZalTokens.sage,
          onTap: widget.onOpenFitness,
        ),
        const SizedBox(height: 24),
        _MotionCTA(
          enabled: true,
          busy: false,
          label: 'В ПРИЛОЖЕНИЕ',
          icon: Icons.arrow_forward_rounded,
          background: ZalTokens.ink,
          foreground: ZalTokens.lime,
          onTap: widget.onDone,
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            'Программы можно создать позже из профиля',
            style: GoogleFonts.inter(
              color: ZalTokens.muted,
              fontSize: 10.5,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// HERO RIVER — с пульсом завершённости
// ============================================================
class _HeroRiver extends StatelessWidget {
  final OnboardingDraft draft;
  final bool done;
  final bool reduce;

  const _HeroRiver({
    required this.draft,
    required this.done,
    required this.reduce,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor =
    done ? ZalTokens.sage.withOpacity(.6) : ZalTokens.line;
    return AnimatedContainer(
      duration: Duration(milliseconds: reduce ? 0 : 380),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.zero,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: done ? 1.5 : 1),
        boxShadow: done
            ? [
          BoxShadow(
            color: ZalTokens.sage.withOpacity(.18),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ]
            : null,
      ),
      child: MiniRiverPreview(
        draft: draft,
        animateIn: true,
      ),
    );
  }
}

// ============================================================
// SMALL PARTS
// ============================================================
class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: GoogleFonts.inter(
      color: ZalTokens.muted,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.8,
    ),
  );
}

class _SummaryChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final Color color;

  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: BoxDecoration(
        color: ZalTokens.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ZalTokens.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.manrope(
                  color: ZalTokens.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  letterSpacing: -.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                style: GoogleFonts.inter(
                  color: ZalTokens.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BridgeCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _BridgeCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZalTokens.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ZalTokens.line),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withOpacity(.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.manrope(
                        color: ZalTokens.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        color: ZalTokens.muted,
                        fontSize: 10.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: ZalTokens.muted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// MOTION CTA (с поддержкой busy + кастомных цветов)
// ============================================================
class _MotionCTA extends StatefulWidget {
  final bool enabled;
  final bool busy;
  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _MotionCTA({
    required this.enabled,
    required this.busy,
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  @override
  State<_MotionCTA> createState() => _MotionCTAState();
}

class _MotionCTAState extends State<_MotionCTA> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !widget.busy;
    return GestureDetector(
      onTapDown:
      active ? (_) => setState(() => _pressed = true) : null,
      onTapUp:
      active ? (_) => setState(() => _pressed = false) : null,
      onTapCancel:
      active ? () => setState(() => _pressed = false) : null,
      onTap: active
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
            color: active ? widget.background : ZalTokens.line,
            borderRadius: BorderRadius.circular(18),
          ),
          child: widget.busy
              ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: widget.foreground,
            ),
          )
              : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.label,
                style: GoogleFonts.inter(
                  color: active
                      ? widget.foreground
                      : ZalTokens.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                widget.icon,
                size: 17,
                color: active
                    ? widget.foreground
                    : ZalTokens.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
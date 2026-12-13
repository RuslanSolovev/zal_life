// features/onboarding/steps/preview_step.dart
// Экран · Финал: превью-река, капсула времени, коммит и мостик.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/mini_river_preview.dart';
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
    if (ok) HapticFeedback.heavyImpact();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: widget.controller,
      hideNext: true,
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
                  Text(
                    'Твой ритм\nсобран',
                    style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 32,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Проверь превью — и нажми «Собрать день».',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 26),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _Zal.paper,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _Zal.line),
                    ),
                    child: MiniRiverPreview(draft: d),
                  ),
                  const SizedBox(height: 16),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SummaryChip(
                        icon: Icons.local_fire_department_rounded,
                        label: '${d.kcalGoal}',
                        sub: 'ккал',
                        color: _Zal.peach,
                      ),
                      _SummaryChip(
                        icon: Icons.bedtime_rounded,
                        label: (d.sleepGoalMin / 60).toStringAsFixed(1),
                        sub: 'ч сна',
                        color: _Zal.blue,
                      ),
                      _SummaryChip(
                        icon: Icons.wb_sunny_rounded,
                        label: formatDayMinutes(d.wakeMin),
                        sub: 'подъём',
                        color: _Zal.forest,
                      ),
                      _SummaryChip(
                        icon: Icons.fitness_center_rounded,
                        label: '${d.workoutsPerWeek}',
                        sub: d.workoutsPerWeek > 0 ? 'трен/нед' : 'отдых',
                        color: _Zal.sage,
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
            color: _Zal.ink,
            fontSize: 13.5,
            height: 1.55,
          ),
          cursorColor: _Zal.forest,
          decoration: InputDecoration(
            hintText: 'Чего ты хочешь от завтрашнего дня?\n'
                'Это сообщение останется только для тебя.',
            hintStyle: GoogleFonts.inter(
              color: _Zal.muted.withOpacity(.6),
              fontSize: 12.5,
              height: 1.55,
            ),
            filled: true,
            fillColor: _Zal.paper,
            contentPadding: const EdgeInsets.all(16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: _Zal.line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: _Zal.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: _Zal.forest.withOpacity(.5),
                width: 1.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton(
            onPressed: _committing ? null : _commit,
            style: FilledButton.styleFrom(
              backgroundColor: _Zal.forest,
              disabledBackgroundColor: _Zal.line,
              foregroundColor: _Zal.lime,
              disabledForegroundColor: _Zal.muted,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: _committing
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: _Zal.lime,
              ),
            )
                : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'СОБРАТЬ МОЙ ДЕНЬ',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 17),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBridgeSection() {
    return Column(
      key: const ValueKey('bridge'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.check_circle_rounded,
                size: 16,
                color: _Zal.sage,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Базовый ритм сохранён. Теперь можно настроить детали.',
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _BridgeCard(
          emoji: '🍽',
          title: 'Программа питания',
          subtitle: 'Блюда встанут в часы дня на таймлайне',
          accent: _Zal.peach,
          onTap: widget.onOpenNutrition,
        ),
        const SizedBox(height: 10),
        _BridgeCard(
          emoji: '💪',
          title: 'Программа тренировок',
          subtitle: 'Логи сами придут на таймлайн',
          accent: _Zal.blue,
          onTap: widget.onOpenFitness,
        ),
        const SizedBox(height: 26),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton(
            onPressed: widget.onDone,
            style: FilledButton.styleFrom(
              backgroundColor: _Zal.ink,
              foregroundColor: _Zal.lime,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'В ПРИЛОЖЕНИЕ',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, size: 17),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Text(
            'Программы можно создать позже из профиля',
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 10.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: GoogleFonts.inter(
      color: _Zal.muted,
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
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _Zal.line),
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
                  color: _Zal.ink,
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
                  color: _Zal.muted,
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
      color: _Zal.paper,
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
            border: Border.all(color: _Zal.line),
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
                        color: _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.1,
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
              const Icon(
                Icons.chevron_right_rounded,
                color: _Zal.muted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
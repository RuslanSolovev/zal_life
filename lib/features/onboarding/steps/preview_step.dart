// features/onboarding/steps/preview_step.dart
// Экран 13 · Финал: превью-река, капсула, коммит и мостик к программам.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../onboarding_controller.dart';
import '../widgets/mini_river_preview.dart';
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
  static const peach = Color(0xFFC98760);
}

class PreviewStep extends StatefulWidget {
  final OnboardingController controller;

  /// Коммит черновика в провайдеры/БД. Возвращает успех.
  final Future<bool> Function() onCommit;

  /// Мостик к билдерам программ (после коммита).
  final VoidCallback onOpenNutrition;
  final VoidCallback onOpenFitness;

  /// Вход в приложение.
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
    setState(() => _committing = true);
    final ok = await widget.onCommit();
    if (!mounted) return;
    setState(() {
      _committing = false;
      _done = ok;
    });
    if (ok) HapticFeedback.mediumImpact();
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _Zal.line),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          color: _Zal.ink,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _bridgeCard(
      String emoji,
      String title,
      String subtitle,
      VoidCallback onTap,
      ) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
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
                  color: _Zal.sage.withOpacity(.12),
                  borderRadius: BorderRadius.circular(14),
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
                      style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10,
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

  @override
  Widget build(BuildContext context) {
    final d = widget.controller.draft;
    return OnboardingScaffold(
      controller: widget.controller,
      hideNext: true,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            MiniRiverPreview(draft: d),
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _chip('${d.kcalGoal} ккал'),
                _chip('сон ${(d.sleepGoalMin / 60).toStringAsFixed(1)} ч'),
                _chip('подъём ${formatDayMinutes(d.wakeMin)}'),
                _chip(
                  d.workoutsPerWeek > 0
                      ? '${d.workoutsPerWeek} трен/нед'
                      : 'без тренировок',
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (!_done) ...[
              Text(
                'КАПСУЛА ВРЕМЕНИ · ПО ЖЕЛАНИЮ',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                maxLines: 2,
                onChanged: (v) =>
                    widget.controller.update((dd) => dd.capsuleText = v),
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 13,
                  height: 1.4,
                ),
                decoration: InputDecoration(
                  hintText: 'Чего ты хочешь от завтрашнего дня?',
                  hintStyle: GoogleFonts.inter(
                    color: _Zal.muted.withOpacity(.7),
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: _Zal.paper,
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),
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
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _Zal.lime,
                    ),
                  )
                      : Text(
                    'СОБРАТЬ МОЙ ДЕНЬ',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ] else ...[
              _bridgeCard(
                '🍽',
                'Собрать программу питания',
                'Блюда встанут в часы дня на таймлайне',
                widget.onOpenNutrition,
              ),
              const SizedBox(height: 9),
              _bridgeCard(
                '💪',
                'Собрать программу тренировок',
                'Логи сами придут на таймлайн',
                widget.onOpenFitness,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: widget.onDone,
                  style: FilledButton.styleFrom(
                    backgroundColor: _Zal.ink,
                    foregroundColor: _Zal.canvas,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: Text(
                    'В ПРИЛОЖЕНИЕ',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Программы можно создать позже из дома',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
          ],
        ),
      ),
    );
  }
}
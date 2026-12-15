// features/onboarding/steps/body_basics_step.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';
import '../widgets/ruler_picker.dart';

class BodyBasicsStep extends StatefulWidget {
  final OnboardingController controller;

  const BodyBasicsStep({super.key, required this.controller});

  @override
  State<BodyBasicsStep> createState() => _BodyBasicsStepState();
}

class _BodyBasicsStepState extends State<BodyBasicsStep> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.draft.age == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.controller.update((d) => d.age = 30);
        }
      });
    }
  }

  void _pickGender(OnboardingGender g) {
    HapticFeedback.selectionClick();
    widget.controller.update((d) {
      d.gender = d.gender == g ? null : g;
    });
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: widget.controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 20),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduce ? 0 : 420),
          curve: Curves.easeOutCubic,
          builder: (_, t, __) => Opacity(
            opacity: t,
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - t)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  const _SectionLabel('Пол'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _GenderCard(
                          symbol: '♂',
                          title: 'Мужской',
                          sub: '+5 ккал',
                          accent: ZalTokens.blue,
                          selected: draft.gender == OnboardingGender.male,
                          reduce: reduce,
                          onTap: () => _pickGender(OnboardingGender.male),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _GenderCard(
                          symbol: '♀',
                          title: 'Женский',
                          sub: '−161 ккал',
                          accent: ZalTokens.peach,
                          selected: draft.gender == OnboardingGender.female,
                          reduce: reduce,
                          onTap: () => _pickGender(OnboardingGender.female),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  const _SectionLabel('Возраст'),
                  const SizedBox(height: 14),
                  RulerPicker(
                    value: (draft.age ?? 30).toDouble(),
                    onChanged: (v) =>
                        widget.controller.update((d) => d.age = v.round()),
                    min: 14,
                    max: 90,
                    step: 1,
                    majorEvery: 10,
                    unit: 'лет',
                    fractionDigits: 0,
                    buttonStep: 1,
                    pixelsPerStep: 9,
                    rulerExtent: 104,
                    accent: ZalTokens.forest,
                  ),
                  const SizedBox(height: 28),
                  _BmrCard(draft: draft, reduce: reduce),
                  const SizedBox(height: 24),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: ZalTokens.muted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Пол и возраст уточняют базовый обмен. Можно '
                              'пропустить — возьмём среднюю поправку. '
                              'Повторный тап по карточке снимает выбор.',
                          style: GoogleFonts.inter(
                            color: ZalTokens.muted,
                            fontSize: 10.5,
                            height: 1.5,
                          ),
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
      color: ZalTokens.muted,
      fontSize: 9.5,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.8,
    ),
  );
}

// ============================================================
// GENDER CARD — крупный символ как герой
// ============================================================
class _GenderCard extends StatelessWidget {
  final String symbol;
  final String title;
  final String sub;
  final Color accent;
  final bool selected;
  final bool reduce;
  final VoidCallback onTap;

  const _GenderCard({
    required this.symbol,
    required this.title,
    required this.sub,
    required this.accent,
    required this.selected,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dur = Duration(milliseconds: reduce ? 0 : 220);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          decoration: BoxDecoration(
            color: selected ? accent.withOpacity(.06) : ZalTokens.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected
                  ? accent.withOpacity(.55)
                  : ZalTokens.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: dur,
                    curve: Curves.easeOutCubic,
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(selected ? .20 : .10),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      symbol,
                      style: GoogleFonts.manrope(
                        color: accent,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                  const Spacer(),
                  AnimatedScale(
                    duration: dur,
                    curve: Curves.easeOutCubic,
                    scale: selected ? 1 : 0,
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 20,
                      color: accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: GoogleFonts.manrope(
                  color: ZalTokens.ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                sub,
                style: GoogleFonts.inter(
                  color: ZalTokens.muted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// BMR CARD
// ============================================================
class _BmrCard extends StatelessWidget {
  final OnboardingDraft draft;
  final bool reduce;

  const _BmrCard({required this.draft, required this.reduce});

  @override
  Widget build(BuildContext context) {
    final dur = Duration(milliseconds: reduce ? 0 : 520);
    final g = draft.gender;

    final String chipText;
    final Color chipColor;
    if (g == OnboardingGender.male) {
      chipText = '+5 ккал';
      chipColor = ZalTokens.blue;
    } else if (g == OnboardingGender.female) {
      chipText = '−161 ккал';
      chipColor = ZalTokens.peach;
    } else {
      chipText = 'средняя −78';
      chipColor = ZalTokens.muted;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: ZalTokens.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZalTokens.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'БАЗОВЫЙ ОБМЕН',
                style: GoogleFonts.inter(
                  color: ZalTokens.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: Duration(milliseconds: reduce ? 0 : 220),
                child: Text(
                  chipText,
                  key: ValueKey(chipText),
                  style: GoogleFonts.inter(
                    color: g == null ? ZalTokens.muted : chipColor,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8, right: 6),
                child: Text(
                  '≈',
                  style: GoogleFonts.manrope(
                    color: ZalTokens.muted,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: draft.bmr.toDouble()),
                duration: dur,
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Text(
                  '${v.round()}',
                  style: GoogleFonts.manrope(
                    color: ZalTokens.ink,
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    letterSpacing: -2.0,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'ккал',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Предварительно · уточнится после роста и веса',
            style: GoogleFonts.inter(
              color: ZalTokens.muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
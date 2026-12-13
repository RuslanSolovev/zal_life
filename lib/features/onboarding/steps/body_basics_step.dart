// features/onboarding/steps/body_basics_step.dart
// Экран · Пол и возраст: уточняют BMR (Mifflin-St Jeor).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/ruler_picker.dart';

class _Zal {
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const line = Color(0xFFEBEDE6);
  static const forest = Color(0xFF2A3B2E);
  static const sage = Color(0xFF7BA184);
  static const blue = Color(0xFF8CA6C9);
  static const peach = Color(0xFFC89272);
}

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
                          accent: _Zal.blue,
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
                          accent: _Zal.peach,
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
                    accent: _Zal.forest,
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
                          color: _Zal.muted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Пол и возраст уточняют базовый обмен. Можно '
                              'пропустить — возьмём среднюю поправку. '
                              'Повторный тап по карточке снимает выбор.',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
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
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: GoogleFonts.inter(
        color: _Zal.muted,
        fontSize: 9.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.8,
      ),
    );
  }
}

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
    final dur = Duration(milliseconds: reduce ? 0 : 200);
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
            color: selected ? accent.withOpacity(.06) : _Zal.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? accent.withOpacity(.55) : _Zal.line,
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(selected ? .16 : .08),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      symbol,
                      style: GoogleFonts.manrope(
                        color: accent,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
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
                      size: 18,
                      color: accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                sub,
                style: GoogleFonts.inter(
                  color: _Zal.muted,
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
      chipColor = _Zal.blue;
    } else if (g == OnboardingGender.female) {
      chipText = '−161 ккал';
      chipColor = _Zal.peach;
    } else {
      chipText = 'средняя −78';
      chipColor = _Zal.muted;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'БАЗОВЫЙ ОБМЕН',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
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
                    color: g == null ? _Zal.muted : chipColor,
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
                padding: const EdgeInsets.only(bottom: 6, right: 6),
                child: Text(
                  '≈',
                  style: GoogleFonts.manrope(
                    color: _Zal.muted,
                    fontSize: 20,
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
                    color: _Zal.ink,
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    letterSpacing: -1.8,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'ккал',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 11,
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
              color: _Zal.muted,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
// features/onboarding/steps/work_profile_step.dart
// Экран · Профессия и MET: пресеты + точная подстройка.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/work_profile.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

class _Zal {
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const line = Color(0xFFEBEDE6);
  static const forest = Color(0xFF2A3B2E);
  static const sage = Color(0xFF7BA184);
}

class WorkProfileStep extends StatelessWidget {
  final OnboardingController controller;

  const WorkProfileStep({super.key, required this.controller});

  String _getMetDescription(double met) {
    if (met < 1.5) return 'Сидячая работа, минимум движений';
    if (met < 2.5) return 'Лёгкая активность, периодические прогулки';
    if (met < 4.0) return 'Умеренная нагрузка, работа на ногах';
    if (met < 6.0) return 'Активная работа, частые перемещения';
    return 'Тяжёлый физический труд, высокие нагрузки';
  }

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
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
                  const _SectionLabel('Профессия'),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kWorkPresets.map((p) {
                      final selected = d.workPresetId == p.id;
                      return _PresetChip(
                        preset: p,
                        selected: selected,
                        reduce: reduce,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          controller.update((dd) {
                            dd.workPresetId = p.id;
                            dd.workMet = p.met;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                  const _SectionLabel('Точная подстройка'),
                  const SizedBox(height: 14),
                  _MetSlider(
                    currentMet: d.workMet,
                    description: _getMetDescription(d.workMet),
                    reduce: reduce,
                    onChanged: (v) {
                      controller.update((dd) => dd.workMet = v);
                    },
                  ),
                  const SizedBox(height: 26),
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
                          'MET участвует в расчёте «Батареи энергии»: чем '
                              'тяжелее работа, тем быстрее расход в течение дня. '
                              'Это можно будет скорректировать позже.',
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

class _PresetChip extends StatelessWidget {
  final dynamic preset;
  final bool selected;
  final bool reduce;
  final VoidCallback onTap;

  const _PresetChip({
    required this.preset,
    required this.selected,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dur = Duration(milliseconds: reduce ? 0 : 180);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _Zal.sage.withOpacity(.08) : _Zal.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? _Zal.sage.withOpacity(.55) : _Zal.line,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(preset.emoji, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 8),
              Text(
                preset.name,
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? _Zal.sage.withOpacity(.15)
                      : _Zal.canvas,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  preset.met.toStringAsFixed(1),
                  style: GoogleFonts.inter(
                    color: _Zal.sage,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetSlider extends StatelessWidget {
  final double currentMet;
  final String description;
  final bool reduce;
  final ValueChanged<double> onChanged;

  const _MetSlider({
    required this.currentMet,
    required this.description,
    required this.reduce,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Интенсивность',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(end: currentMet),
              duration: Duration(milliseconds: reduce ? 0 : 250),
              curve: Curves.easeOutCubic,
              builder: (_, val, __) => Text(
                val.toStringAsFixed(1),
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  letterSpacing: -.4,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 5,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 9,
            ),
            overlayShape: const RoundSliderOverlayShape(
              overlayRadius: 16,
            ),
            activeTrackColor: _Zal.ink,
            inactiveTrackColor: _Zal.line,
            thumbColor: _Zal.paper,
            overlayColor: _Zal.ink.withOpacity(.06),
          ),
          child: Slider(
            value: currentMet.clamp(1.0, 9.0),
            min: 1.0,
            max: 9.0,
            divisions: 16,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '1.0',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '9.0',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.trending_up_rounded,
                size: 15,
                color: _Zal.sage,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  description,
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
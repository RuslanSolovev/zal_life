// features/onboarding/steps/work_profile_step.dart
// Экран · Профессия и MET: пресеты + точная подстройка.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/work_profile.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';

// ── Цвет интенсивности по MET ──
Color _metColor(double met) {
  if (met < 1.5) return ZalTokens.sage;
  if (met < 2.5) return ZalTokens.sage;
  if (met < 4.0) return ZalTokens.yellow;
  if (met < 6.0) return ZalTokens.peach;
  return ZalTokens.rose;
}

String _metLabel(double met) {
  if (met < 1.5) return 'минимум';
  if (met < 2.5) return 'лёгкая';
  if (met < 4.0) return 'умеренная';
  if (met < 6.0) return 'активная';
  return 'тяжёлая';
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
                          color: ZalTokens.muted,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'MET участвует в расчёте «Батареи энергии»: чем '
                              'тяжелее работа, тем быстрее расход в течение дня. '
                              'Это можно будет скорректировать позже.',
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
// PRESET CHIP
// ============================================================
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
    final dur = Duration(milliseconds: reduce ? 0 : 200);
    final met = (preset.met as num).toDouble();
    final c = _metColor(met);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(12, 9, 10, 9),
          decoration: BoxDecoration(
            color: selected ? c.withOpacity(.08) : ZalTokens.paper,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? c.withOpacity(.55) : ZalTokens.line,
              width: selected ? 1.4 : 1,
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
                  color: ZalTokens.ink,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              // MET-бейдж окрашен по интенсивности
              AnimatedContainer(
                duration: dur,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? c.withOpacity(.18)
                      : c.withOpacity(.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  met.toStringAsFixed(1),
                  style: GoogleFonts.inter(
                    color: c,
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

// ============================================================
// MET SLIDER — с живой зоной интенсивности
// ============================================================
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
    final c = _metColor(currentMet);
    final label = _metLabel(currentMet);
    final dur = Duration(milliseconds: reduce ? 0 : 260);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Заголовок + цифра + метка ──
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Интенсивность',
                    style: GoogleFonts.inter(
                      color: ZalTokens.muted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedSwitcher(
                    duration: dur,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: child,
                    ),
                    child: Container(
                      key: ValueKey(label),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: c.withOpacity(.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        label,
                        style: GoogleFonts.inter(
                          color: c,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            TweenAnimationBuilder<double>(
              tween: Tween(end: currentMet),
              duration: Duration(milliseconds: reduce ? 0 : 250),
              curve: Curves.easeOutCubic,
              builder: (_, val, __) => Text(
                val.toStringAsFixed(1),
                style: GoogleFonts.manrope(
                  color: ZalTokens.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  letterSpacing: -.6,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // ── Слайдер ──
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 5,
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 9,
            ),
            overlayShape: const RoundSliderOverlayShape(
              overlayRadius: 16,
            ),
            activeTrackColor: c,
            inactiveTrackColor: ZalTokens.line,
            thumbColor: ZalTokens.paper,
            overlayColor: c.withOpacity(.12),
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

        // ── Мини-шкала интенсивности (4 зоны) ──
        _MetZones(met: currentMet, reduce: reduce),

        const SizedBox(height: 16),

        // ── Описание — окрашено в цвет зоны ──
        AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.withOpacity(.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: c.withOpacity(.20)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.trending_up_rounded,
                size: 15,
                color: c,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  description,
                  style: GoogleFonts.inter(
                    color: ZalTokens.ink,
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

// ============================================================
// MET ZONES — 4-цветная полоса интенсивности
// ============================================================
class _MetZones extends StatelessWidget {
  final double met;
  final bool reduce;

  const _MetZones({required this.met, required this.reduce});

  static const _zones = <({String label, double from, double to, Color c})>[
    (label: 'покой', from: 1.0, to: 1.5, c: ZalTokens.sage),
    (label: 'лёгкая', from: 1.5, to: 2.5, c: ZalTokens.sage),
    (label: 'умеренно', from: 2.5, to: 4.0, c: ZalTokens.yellow),
    (label: 'активно', from: 4.0, to: 9.0, c: ZalTokens.rose),
  ];

  @override
  Widget build(BuildContext context) {
    final dur = Duration(milliseconds: reduce ? 0 : 260);
    final t = ((met - 1.0) / 8.0).clamp(0.0, 1.0);

    return Column(
      children: [
        LayoutBuilder(builder: (ctx, cons) {
          final W = cons.maxWidth;
          final totalW = W - 20;
          final left = 10 + totalW * t;

          return SizedBox(
            height: 14,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Дорожка зон
                Positioned(
                  left: 10,
                  right: 10,
                  top: 5,
                  child: Row(
                    children: [
                      for (var i = 0; i < _zones.length; i++) ...[
                        if (i > 0) const SizedBox(width: 2),
                        Expanded(
                          flex:
                          ((_zones[i].to - _zones[i].from) * 100)
                              .round(),
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: _zones[i].c.withOpacity(.55),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Маркер
                AnimatedPositioned(
                  duration: dur,
                  curve: Curves.easeOutCubic,
                  left: left - 7,
                  top: -1,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: ZalTokens.paper,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _metColor(met),
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              for (var i = 0; i < _zones.length; i++)
                Expanded(
                  flex: ((_zones[i].to - _zones[i].from) * 100).round(),
                  child: Text(
                    _zones[i].label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: ZalTokens.muted,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: .2,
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
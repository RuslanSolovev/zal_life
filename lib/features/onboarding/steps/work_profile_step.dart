// features/onboarding/steps/work_profile_step.dart
// Экран 7 · Профессия и MET: пресеты + точная подстройка.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/work_profile.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const sage = Color(0xFF5C9975);
}

class WorkProfileStep extends StatelessWidget {
  final OnboardingController controller;

  const WorkProfileStep({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
    return OnboardingScaffold(
      controller: controller,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text(
              'ПРОФЕССИЯ',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kWorkPresets.map((p) {
                final selected = d.workPresetId == p.id;
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.update((dd) {
                      dd.workPresetId = p.id;
                      dd.workMet = p.met;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? _Zal.sage.withOpacity(.15)
                          : _Zal.paper,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? _Zal.sage : _Zal.line,
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(p.emoji, style: const TextStyle(fontSize: 15)),
                        const SizedBox(width: 7),
                        Text(
                          p.name,
                          style: GoogleFonts.inter(
                            color: selected ? _Zal.ink : _Zal.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          p.met.toStringAsFixed(1),
                          style: GoogleFonts.inter(
                            color: _Zal.sage,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 26),
            Row(
              children: [
                Text(
                  'ТОЧНАЯ ПОДСТРОЙКА',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                  ),
                ),
                const Spacer(),
                Text(
                  'MET ${d.workMet.toStringAsFixed(1)}',
                  style: GoogleFonts.manrope(
                    color: _Zal.sage,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 7,
                ),
                overlayShape: const RoundSliderOverlayShape(
                  overlayRadius: 14,
                ),
              ),
              child: Slider(
                value: d.workMet.clamp(1.0, 9.0),
                min: 1,
                max: 9,
                divisions: 16,
                activeColor: _Zal.sage,
                inactiveColor: _Zal.line,
                onChanged: (v) => controller.update((dd) => dd.workMet = v),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'сидячая',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                  ),
                ),
                Text(
                  'тяжёлая физическая',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _Zal.sage.withOpacity(.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _Zal.sage.withOpacity(.25)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    color: _Zal.sage,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'MET участвует в расчёте батареи дня: '
                          'чем тяжелее работа, тем больше расход',
                      style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 10.5,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
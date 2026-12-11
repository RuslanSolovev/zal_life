// features/onboarding/steps/schedule_step.dart
// Экран 8 · График: пресеты расписания, свой график, часы работы.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/models/day_template.dart';
import '../../day_feed/ui/widgets/day_time_picker.dart';
import '../models/onboarding_draft.dart';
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
  static const peach = Color(0xFFC98760);
}

const _wdLabels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

class ScheduleStep extends StatelessWidget {
  final OnboardingController controller;

  const ScheduleStep({super.key, required this.controller});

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
            _label('ГРАФИК'),
            const SizedBox(height: 10),
            for (final s in WorkSchedule.values) ...[
              _scheduleCard(s),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 10),
            _customCard(d),
            const SizedBox(height: 24),
            _label('ЧАСЫ РАБОТЫ'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _timeCard(
                    'НАЧАЛО',
                    d.workStartMin,
                    _Zal.sage,
                        () async {
                      final r = await showDayTimePicker(
                        context,
                        initialMin: d.workStartMin,
                        title: 'Начало работы',
                      );
                      if (r != null) {
                        controller.update((dd) => dd.workStartMin = r);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _timeCard(
                    'КОНЕЦ',
                    d.workEndMin,
                    _Zal.peach,
                        () async {
                      final r = await showDayTimePicker(
                        context,
                        initialMin: d.workEndMin,
                        title: 'Конец работы',
                      );
                      if (r != null) {
                        controller.update((dd) => dd.workEndMin = r);
                      }
                    },
                  ),
                ),
              ],
            ),
            if (d.workEndMin <= d.workStartMin) ...[
              const SizedBox(height: 10),
              Text(
                'Конец раньше начала — проверь часы перед сборкой дня',
                style: GoogleFonts.inter(
                  color: _Zal.peach,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _label(String t) => Text(
    t,
    style: GoogleFonts.inter(
      color: _Zal.muted,
      fontSize: 9,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.4,
    ),
  );

  Widget _scheduleCard(WorkSchedule s) {
    final selected =
        !controller.draft.useCustomSchedule && controller.draft.schedule == s;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        controller.update((d) {
          d.schedule = s;
          d.useCustomSchedule = false;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? _Zal.sage.withOpacity(.10) : _Zal.paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? _Zal.sage : _Zal.line,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.displayName,
                    style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    s.description,
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 9.5,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: selected ? 1 : 0,
              child: const Icon(
                Icons.check_circle_rounded,
                color: _Zal.sage,
                size: 19,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _customCard(OnboardingDraft d) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: d.useCustomSchedule ? _Zal.peach : _Zal.line,
          width: d.useCustomSchedule ? 1.4 : 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                color: _Zal.peach,
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Свой график',
                      style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'выбрать рабочие дни вручную',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 9.5,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: d.useCustomSchedule,
                activeColor: _Zal.peach,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  controller.update((dd) => dd.useCustomSchedule = v);
                },
              ),
            ],
          ),
          if (d.useCustomSchedule) ...[
            const SizedBox(height: 10),
            Row(
              children: List.generate(7, (i) {
                final wd = i + 1;
                final on = d.customWorkdays.contains(wd);
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      controller.update((dd) {
                        if (on) {
                          dd.customWorkdays.remove(wd);
                        } else {
                          dd.customWorkdays.add(wd);
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: on
                            ? _Zal.peach.withOpacity(.15)
                            : _Zal.canvas,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: on
                              ? _Zal.peach.withOpacity(.5)
                              : _Zal.line,
                        ),
                      ),
                      child: Text(
                        _wdLabels[i],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: on ? _Zal.peach : _Zal.muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _timeCard(
      String label,
      int value,
      Color accent,
      VoidCallback onTap,
      ) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _Zal.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  color: accent,
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                formatDayMinutes(value),
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 24,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'изменить',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
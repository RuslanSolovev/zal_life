// features/onboarding/steps/schedule_step.dart
// Экран · График: пресеты расписания, свой график, часы работы.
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
  static const canvas = Color(0xFFFAFAF7);
  static const paper = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1B211B);
  static const muted = Color(0xFF909690);
  static const line = Color(0xFFEBEDE6);
  static const forest = Color(0xFF2A3B2E);
  static const lime = Color(0xFFD6E99E);
  static const sage = Color(0xFF7BA184);
  static const peach = Color(0xFFC89272);
  static const yellow = Color(0xFFC9A94E);
}

const _wdLabels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

class ScheduleStep extends StatelessWidget {
  final OnboardingController controller;

  const ScheduleStep({super.key, required this.controller});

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
                  const _SectionLabel('График'),
                  const SizedBox(height: 14),
                  for (final s in WorkSchedule.values) ...[
                    _ScheduleCard(
                      schedule: s,
                      selected: !d.useCustomSchedule && d.schedule == s,
                      reduce: reduce,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.update((dd) {
                          dd.schedule = s;
                          dd.useCustomSchedule = false;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 6),
                  _CustomCard(
                    draft: d,
                    reduce: reduce,
                    onToggle: (v) {
                      HapticFeedback.selectionClick();
                      controller.update((dd) => dd.useCustomSchedule = v);
                    },
                    onDayToggle: (wd) {
                      HapticFeedback.selectionClick();
                      controller.update((dd) {
                        if (dd.customWorkdays.contains(wd)) {
                          dd.customWorkdays.remove(wd);
                        } else {
                          dd.customWorkdays.add(wd);
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 28),
                  const _SectionLabel('Часы работы'),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _TimeCard(
                          label: 'НАЧАЛО',
                          value: d.workStartMin,
                          icon: Icons.wb_sunny_rounded,
                          accent: _Zal.sage,
                          reduce: reduce,
                          onTap: () async {
                            HapticFeedback.selectionClick();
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
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TimeCard(
                          label: 'КОНЕЦ',
                          value: d.workEndMin,
                          icon: Icons.nightlight_rounded,
                          accent: _Zal.peach,
                          reduce: reduce,
                          onTap: () async {
                            HapticFeedback.selectionClick();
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
                    const SizedBox(height: 14),
                    const _ValidationAlert(),
                  ],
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

class _ScheduleCard extends StatelessWidget {
  final WorkSchedule schedule;
  final bool selected;
  final bool reduce;
  final VoidCallback onTap;

  const _ScheduleCard({
    required this.schedule,
    required this.selected,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dur = Duration(milliseconds: reduce ? 0 : 200);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            color: selected ? _Zal.sage.withOpacity(.06) : _Zal.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? _Zal.sage.withOpacity(.55) : _Zal.line,
              width: selected ? 1.3 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.displayName,
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      schedule.description,
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedScale(
                duration: dur,
                curve: Curves.easeOutCubic,
                scale: selected ? 1.0 : 0.0,
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: _Zal.sage,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomCard extends StatelessWidget {
  final OnboardingDraft draft;
  final bool reduce;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onDayToggle;

  const _CustomCard({
    required this.draft,
    required this.reduce,
    required this.onToggle,
    required this.onDayToggle,
  });

  @override
  Widget build(BuildContext context) {
    final dur = Duration(milliseconds: reduce ? 0 : 240);
    final active = draft.useCustomSchedule;

    return AnimatedContainer(
      duration: dur,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _Zal.peach.withOpacity(.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.calendar_month_rounded,
                  color: _Zal.peach,
                  size: 17,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Свой график',
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'выбрать рабочие дни вручную',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: active,
                activeColor: _Zal.peach,
                onChanged: onToggle,
              ),
            ],
          ),
          if (active) ...[
            const SizedBox(height: 14),
            Row(
              children: List.generate(7, (i) {
                final wd = i + 1;
                final on = draft.customWorkdays.contains(wd);
                return Expanded(
                  child: GestureDetector(
                    onTap: () => onDayToggle(wd),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: reduce ? 0 : 160),
                      curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: on
                            ? _Zal.peach.withOpacity(.10)
                            : _Zal.canvas,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: on
                              ? _Zal.peach.withOpacity(.45)
                              : _Zal.line,
                          width: on ? 1.2 : 1,
                        ),
                      ),
                      child: Text(
                        _wdLabels[i],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: on ? _Zal.peach : _Zal.muted,
                          fontSize: 10,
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
}

class _TimeCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color accent;
  final bool reduce;
  final VoidCallback onTap;

  const _TimeCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _Zal.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 14, color: accent),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween(end: value.toDouble()),
                duration: Duration(milliseconds: reduce ? 0 : 250),
                curve: Curves.easeOutCubic,
                builder: (_, val, __) => Text(
                  '${formatDayMinutes(val.round() % 1440)}'
                      '${val.round() >= 1440 ? '⁺¹' : ''}',
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 26,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.edit_rounded,
                    size: 12,
                    color: _Zal.muted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'изменить',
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
        ),
      ),
    );
  }
}

class _ValidationAlert extends StatelessWidget {
  const _ValidationAlert();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Zal.yellow.withOpacity(.06),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              size: 15,
              color: _Zal.yellow,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Время конца работы раньше начала. '
                  'Проверь часы перед сборкой дня.',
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
    );
  }
}
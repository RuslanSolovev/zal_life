// features/onboarding/steps/notifications_step.dart
// Экран 12 · Напоминания: будильник на подъём + умный отбой.
// Разрешения запрашиваются контекстно на шаге коммита.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/models/day_feed_models.dart';
import '../../day_feed/ui/widgets/day_time_picker.dart';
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
  static const blue = Color(0xFF7296C6);
  static const yellow = Color(0xFFC49B42);
}

const _wdLabels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

class NotificationsStep extends StatelessWidget {
  final OnboardingController controller;

  const NotificationsStep({super.key, required this.controller});

  String _fmt(int min) =>
      '${formatDayMinutes(min % 1440)}${min >= 1440 ? '⁺¹' : ''}';

  int get _bedtime {
    final d = controller.draft;
    return (d.wakeMin + 1440 - d.sleepGoalMin).clamp(0, 1795);
  }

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
            // ── БУДИЛЬНИК ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: d.alarmEnabled
                      ? _Zal.yellow.withOpacity(.45)
                      : _Zal.line,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.alarm_rounded,
                        color: _Zal.yellow,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Будильник на подъём',
                              style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            GestureDetector(
                              onTap: () async {
                                final r = await showDayTimePicker(
                                  context,
                                  initialMin: d.wakeMin,
                                  title: 'Будильник',
                                );
                                if (r != null) {
                                  controller.update(
                                        (dd) => dd.wakeMin = r,
                                  );
                                }
                              },
                              child: Text(
                                _fmt(d.wakeMin),
                                style: GoogleFonts.manrope(
                                  color: _Zal.yellow,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: d.alarmEnabled,
                        activeColor: _Zal.yellow,
                        onChanged: (v) {
                          HapticFeedback.selectionClick();
                          controller.update((dd) => dd.alarmEnabled = v);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: List.generate(7, (i) {
                      final wd = i + 1;
                      final on = d.alarmWeekdays.contains(wd);
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.update((dd) {
                              if (on) {
                                dd.alarmWeekdays.remove(wd);
                              } else {
                                dd.alarmWeekdays.add(wd);
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            margin: const EdgeInsets.symmetric(
                              horizontal: 2,
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: on
                                  ? _Zal.yellow.withOpacity(.15)
                                  : _Zal.canvas,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: on
                                    ? _Zal.yellow.withOpacity(.5)
                                    : _Zal.line,
                              ),
                            ),
                            child: Text(
                              _wdLabels[i],
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                color: on ? _Zal.yellow : _Zal.muted,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 9),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.update(
                              (dd) => dd.alarmWeekdays =
                          List<int>.from(dd.workdays),
                        );
                      },
                      child: Text(
                        'как рабочие дни',
                        style: GoogleFonts.inter(
                          color: _Zal.sage,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // ── УМНЫЙ ОТБОЙ ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: d.bedtimeReminderEnabled
                      ? _Zal.blue.withOpacity(.45)
                      : _Zal.line,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.bedtime_rounded,
                    color: _Zal.blue,
                    size: 19,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Умный отбой',
                          style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_fmt(_bedtime)} · подъём − цель сна',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: d.bedtimeReminderEnabled,
                    activeColor: _Zal.blue,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      controller.update(
                            (dd) => dd.bedtimeReminderEnabled = v,
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: _Zal.muted,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Разрешения на уведомления и точные будильники '
                        'запросим, когда соберёшь день',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10.5,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
// features/onboarding/steps/notifications_step.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../day_feed/ui/widgets/day_time_picker.dart';
import '../models/onboarding_draft.dart';
import '../onboarding_controller.dart';
import '../widgets/onboarding_scaffold.dart';
import '../widgets/onboarding_theme.dart';

const _weekdayLabels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

class NotificationsStep extends StatelessWidget {
  final OnboardingController controller;

  const NotificationsStep({super.key, required this.controller});

  int get _bedtime {
    final draft = controller.draft;
    return (draft.wakeMin + 1440 - draft.sleepGoalMin).clamp(0, 1795).toInt();
  }

  @override
  Widget build(BuildContext context) {
    final draft = controller.draft;
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return OnboardingScaffold(
      controller: controller,
      hideTitle: true,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 22),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: Duration(milliseconds: reduce ? 0 : 420),
          curve: Curves.easeOutCubic,
          builder: (_, progress, child) => Opacity(
            opacity: progress,
            child: Transform.translate(
              offset: Offset(0, 10 * (1 - progress)),
              child: child,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Text(
                'День начинается\nс заботы о себе',
                style: GoogleFonts.manrope(
                  color: ZalTokens.ink,
                  fontSize: 28,
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.1,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Мягкие напоминания помогут держать ритм без лишнего шума.',
                style: GoogleFonts.inter(
                  color: ZalTokens.muted,
                  fontSize: 12.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 28),

              const _SectionLabel('01 · Утро'),
              const SizedBox(height: 14),
              _AlarmCard(
                draft: draft,
                reduce: reduce,
                onTimeChange: (value) {
                  HapticFeedback.selectionClick();
                  controller.update((d) => d.wakeMin = value);
                },
                onToggle: (value) {
                  HapticFeedback.selectionClick();
                  controller.update((d) => d.alarmEnabled = value);
                },
                onWeekdayToggle: (weekday) {
                  HapticFeedback.selectionClick();
                  controller.update((d) {
                    if (d.alarmWeekdays.contains(weekday)) {
                      d.alarmWeekdays.remove(weekday);
                    } else {
                      d.alarmWeekdays.add(weekday);
                    }
                  });
                },
                onSetWorkdays: () {
                  HapticFeedback.selectionClick();
                  controller.update(
                        (d) => d.alarmWeekdays = List<int>.from(d.workdays),
                  );
                },
              ),
              const SizedBox(height: 24),

              const _SectionLabel('02 · Вечер'),
              const SizedBox(height: 14),
              _BedtimeCard(
                draft: draft,
                bedtime: _bedtime,
                reduce: reduce,
                onToggle: (value) {
                  HapticFeedback.selectionClick();
                  controller.update((d) => d.bedtimeReminderEnabled = value);
                },
              ),
              const SizedBox(height: 20),
              const _PermissionNote(),
            ],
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
// ALARM CARD
// ============================================================
class _AlarmCard extends StatelessWidget {
  final OnboardingDraft draft;
  final bool reduce;
  final ValueChanged<int> onTimeChange;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onWeekdayToggle;
  final VoidCallback onSetWorkdays;

  const _AlarmCard({
    required this.draft,
    required this.reduce,
    required this.onTimeChange,
    required this.onToggle,
    required this.onWeekdayToggle,
    required this.onSetWorkdays,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = draft.alarmEnabled;
    final dur = Duration(milliseconds: reduce ? 0 : 220);

    return AnimatedContainer(
      duration: dur,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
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
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ZalTokens.yellow.withOpacity(.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.wb_sunny_rounded,
                  color: ZalTokens.yellow,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Подъём',
                      style: GoogleFonts.manrope(
                        color: ZalTokens.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      enabled ? 'Будильник активен' : 'Будильник выключен',
                      style: GoogleFonts.inter(
                        color: ZalTokens.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: enabled,
                activeColor: ZalTokens.yellow,
                onChanged: onToggle,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _TimeDisplay(
            value: draft.wakeMin,
            label: 'ВРЕМЯ ПОДЪЁМА',
            reduce: reduce,
            onTap: () async {
              HapticFeedback.selectionClick();
              final result = await showDayTimePicker(
                context,
                initialMin: draft.wakeMin,
                title: 'Будильник',
              );
              if (result != null) onTimeChange(result);
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  'ПОВТОРЯТЬ',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onSetWorkdays,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Text(
                    'Рабочие дни',
                    style: GoogleFonts.inter(
                      color: ZalTokens.sage,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(7, (index) {
              final weekday = index + 1;
              final selected = draft.alarmWeekdays.contains(weekday);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: index == 6 ? 0 : 5),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onWeekdayToggle(weekday),
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: reduce ? 0 : 180),
                      curve: Curves.easeOutCubic,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? ZalTokens.ink
                            : ZalTokens.canvas,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: selected
                              ? ZalTokens.ink
                              : ZalTokens.line,
                        ),
                      ),
                      child: Text(
                        _weekdayLabels[index],
                        style: GoogleFonts.inter(
                          color: selected
                              ? ZalTokens.yellow
                              : ZalTokens.muted,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .2,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// BEDTIME CARD
// ============================================================
class _BedtimeCard extends StatelessWidget {
  final OnboardingDraft draft;
  final int bedtime;
  final bool reduce;
  final ValueChanged<bool> onToggle;

  const _BedtimeCard({
    required this.draft,
    required this.bedtime,
    required this.reduce,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = draft.bedtimeReminderEnabled;
    final dur = Duration(milliseconds: reduce ? 0 : 220);
    final sleepHours = (draft.sleepGoalMin / 60).toStringAsFixed(1);

    return AnimatedContainer(
      duration: dur,
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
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
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ZalTokens.forest.withOpacity(.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.nights_stay_rounded,
                  color: ZalTokens.forest,
                  size: 17,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Умный отбой',
                      style: GoogleFonts.manrope(
                        color: ZalTokens.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      enabled
                          ? 'Напомним подготовиться ко сну'
                          : 'Напоминание выключено',
                      style: GoogleFonts.inter(
                        color: ZalTokens.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: enabled,
                activeColor: ZalTokens.forest,
                onChanged: onToggle,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
            decoration: BoxDecoration(
              color: ZalTokens.canvas,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Text(
                  'ПОРА ЗАВЕРШАТЬ ДЕНЬ',
                  style: GoogleFonts.inter(
                    color: ZalTokens.muted,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: bedtime.toDouble()),
                      duration: Duration(milliseconds: reduce ? 0 : 320),
                      curve: Curves.easeOutCubic,
                      builder: (_, value, __) => Text(
                        _formatTime(value.round()),
                        style: GoogleFonts.manrope(
                          color: ZalTokens.ink,
                          fontSize: 34,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: ZalTokens.forest.withOpacity(.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$sleepHours ч сна',
                        style: GoogleFonts.inter(
                          color: ZalTokens.forest,
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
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
                  'Напомним за 30 минут до расчётного времени отбоя.',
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
    );
  }
}

String _formatTime(int minutes) {
  final normalized = minutes % 1440;
  final hour = (normalized ~/ 60).toString().padLeft(2, '0');
  final minute = (normalized % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}

class _TimeDisplay extends StatelessWidget {
  final int value;
  final String label;
  final bool reduce;
  final VoidCallback onTap;

  const _TimeDisplay({
    required this.value,
    required this.label,
    required this.reduce,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: ZalTokens.canvas,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.inter(
                      color: ZalTokens.muted,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: value.toDouble()),
                    duration: Duration(milliseconds: reduce ? 0 : 300),
                    curve: Curves.easeOutCubic,
                    builder: (_, animated, __) => Text(
                      _formatTime(animated.round()),
                      style: GoogleFonts.manrope(
                        color: ZalTokens.ink,
                        fontSize: 32,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.edit_rounded,
              color: ZalTokens.muted,
              size: 16,
            ),
          ],
        ),
      ),
    ),
  );
}

class _PermissionNote extends StatelessWidget {
  const _PermissionNote();

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Padding(
        padding: EdgeInsets.only(top: 1),
        child: Icon(
          Icons.shield_outlined,
          size: 13,
          color: ZalTokens.muted,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          'Разрешения на уведомления и точные будильники запросим '
              'только при завершении настройки — когда ты нажмёшь '
              '«Собрать день».',
          style: GoogleFonts.inter(
            color: ZalTokens.muted,
            fontSize: 10.5,
            height: 1.5,
          ),
        ),
      ),
    ],
  );
}
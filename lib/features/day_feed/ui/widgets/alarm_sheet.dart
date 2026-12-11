// Настройки времени: точный будильник, умный отбой, напоминания дня.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/day_feed_models.dart';
import '../../providers/day_feed_provider.dart';
import '../../services/day_alarm_service.dart';
import 'day_time_picker.dart';

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const lime = Color(0xFFD4FF83);
  static const sage = Color(0xFF8CD9B4);
  static const rose = Color(0xFFFF8F9B);
  static const blue = Color(0xFF8EB8FF);
  static const yellow = Color(0xFFF0D477);
}

const _wdLabels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

Future<void> showAlarmSheet(
    BuildContext context, DayFeedProvider feed) async {
  HapticFeedback.selectionClick();
  final service = DayAlarmService.instance;
  await service.init();
  await service.loadDay(feed.selectedDayKey);

  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final ctrl = TextEditingController();
        var newTime = feed.nowMinutes + 60;

        final wake = service.wakeAlarm;
        final bed = service.bedtime;
        final wakeMin = wake?.timeMin ?? feed.plan?.wakePlannedMin ?? 420;
        final weekdays = wake?.weekdays ?? const [1, 2, 3, 4, 5];
        final wakeOn = wake?.enabled ?? false;
        final bedWake = feed.plan?.wakePlannedMin ?? 420;
        final bedGoal = feed.plan?.sleepGoalMin ?? 480;
        final bedMin = bed?.timeMin ?? (bedWake + 1440 - bedGoal);
        final bedOn = bed?.enabled ?? false;

        return Container(
          height: MediaQuery.sizeOf(ctx).height * 0.86,
          decoration: const BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
          padding: const EdgeInsets.fromLTRB(19, 11, 19, 12),
          child: SafeArea(
            top: false,
            child: Column(children: [
              Container(
                  width: 38, height: 4,
                  decoration: BoxDecoration(
                      color: _Zal.line,
                      borderRadius: BorderRadius.circular(5))),
              const SizedBox(height: 14),
              Row(children: [
                Text('Время дня',
                    style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w900)),
                const Spacer(),
                if (!service.exactAllowed)
                  Material(
                    color: _Zal.rose.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () => service.ensureExactPermission(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 6),
                        child: Text('ТОЧНЫЕ НЕ РАЗРЕШЕНЫ',
                            style: GoogleFonts.inter(
                                color: _Zal.rose,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .6)),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    // ── БУДИЛЬНИК ──
                    _blockLabel('БУДИЛЬНИК · ТОЧНЫЙ'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: wakeOn
                                  ? _Zal.yellow.withOpacity(0.4)
                                  : _Zal.line)),
                      child: Column(children: [
                        Row(children: [
                          GestureDetector(
                            onTap: () async {
                              final r = await showDayTimePicker(ctx,
                                  initialMin: wakeMin, title: 'Подъём');
                              if (r == null) return;
                              await service.setWakeAlarm(
                                  timeMin: r,
                                  weekdays: weekdays,
                                  enabled: wakeOn);
                              if (bedOn) {
                                await service.setBedtime(
                                    timeMin: r + 1440 - bedGoal,
                                    enabled: true);
                              }
                              setSheet(() {});
                            },
                            child: Text(
                                '${formatDayMinutes(wakeMin)}${wakeMin >= 1440 ? '⁺¹' : ''}',
                                style: GoogleFonts.manrope(
                                    color: _Zal.yellow,
                                    fontSize: 34,
                                    fontWeight: FontWeight.w900,
                                    height: 1)),
                          ),
                          const Spacer(),
                          Switch(
                            value: wakeOn,
                            activeColor: _Zal.yellow,
                            onChanged: (v) async {
                              HapticFeedback.selectionClick();
                              await service.setWakeAlarm(
                                  timeMin: wakeMin,
                                  weekdays: weekdays,
                                  enabled: v);
                              setSheet(() {});
                            },
                          ),
                        ]),
                        const SizedBox(height: 8),
                        Row(
                            children: List.generate(7, (i) {
                              final wd = i + 1;
                              final on = weekdays.contains(wd);
                              return Expanded(
                                child: GestureDetector(
                                  onTap: () async {
                                    HapticFeedback.selectionClick();
                                    final next = List<int>.from(weekdays);
                                    on ? next.remove(wd) : next.add(wd);
                                    await service.setWakeAlarm(
                                        timeMin: wakeMin,
                                        weekdays: next,
                                        enabled: wakeOn);
                                    setSheet(() {});
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 2),
                                    padding:
                                    const EdgeInsets.symmetric(vertical: 7),
                                    decoration: BoxDecoration(
                                      color: on
                                          ? _Zal.yellow.withOpacity(0.16)
                                          : _Zal.canvas,
                                      borderRadius: BorderRadius.circular(9),
                                      border: Border.all(
                                          color: on
                                              ? _Zal.yellow.withOpacity(0.5)
                                              : _Zal.line),
                                    ),
                                    child: Text(_wdLabels[i],
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.inter(
                                            color: on ? _Zal.yellow : _Zal.muted,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800)),
                                  ),
                                ),
                              );
                            })),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(
                            child: _testBtn('🔔 Тест через 2 мин', () async {
                              await service.testAlarm();
                              ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(
                                content: Text('Тестовый будильник через 2 минуты',
                                    style: GoogleFonts.inter(
                                        color: _Zal.ink, fontSize: 12)),
                                backgroundColor: _Zal.paper,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ));
                            }),
                          ),
                          const SizedBox(width: 8),
                          Text(
                              service.exactAllowed
                                  ? 'режим alarmClock'
                                  : 'fallback: exact',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted, fontSize: 9)),
                        ]),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    // ── ОТБОЙ ──
                    _blockLabel('УМНЫЙ ОТБОЙ'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                              color: bedOn
                                  ? _Zal.blue.withOpacity(0.4)
                                  : _Zal.line)),
                      child: Row(children: [
                        const Icon(Icons.bedtime_rounded,
                            color: _Zal.blue, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${formatDayMinutes(bedMin % 1440)}${bedMin >= 1440 ? '⁺¹' : ''}',
                                    style: GoogleFonts.manrope(
                                        color: _Zal.ink,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800)),
                                Text(
                                    'подъём ${formatDayMinutes(bedWake)} − цель ${(bedGoal / 60).toStringAsFixed(1)} ч',
                                    style: GoogleFonts.inter(
                                        color: _Zal.muted, fontSize: 10)),
                              ]),
                        ),
                        Switch(
                          value: bedOn,
                          activeColor: _Zal.blue,
                          onChanged: (v) async {
                            HapticFeedback.selectionClick();
                            await service.setBedtime(
                                timeMin: bedMin, enabled: v);
                            setSheet(() {});
                          },
                        ),
                      ]),
                    ),
                    const SizedBox(height: 18),
                    // ── НАПОМИНАНИЯ ДНЯ ──
                    _blockLabel('НАПОМИНАНИЯ · ${feed.selectedDayKey}'),
                    const SizedBox(height: 8),
                    ...service.dayReminders.map((r) => Container(
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: _Zal.line)),
                      child: Row(children: [
                        Text(formatDayMinutes(r.timeMin),
                            style: GoogleFonts.manrope(
                                color: _Zal.sage,
                                fontSize: 13,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(r.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                  color: _Zal.ink, fontSize: 12)),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            await service.removeReminder(r.id);
                            setSheet(() {});
                          },
                          icon: const Icon(Icons.close_rounded,
                              size: 15, color: _Zal.rose),
                        ),
                      ]),
                    )),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: _Zal.canvas,
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: _Zal.line)),
                      child: Row(children: [
                        GestureDetector(
                          onTap: () async {
                            final r = await showDayTimePicker(ctx,
                                initialMin: newTime, title: 'Напоминание');
                            if (r != null) setSheet(() => newTime = r);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 7),
                            decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: _Zal.line)),
                            child: Text(formatDayMinutes(newTime),
                                style: GoogleFonts.manrope(
                                    color: _Zal.sage,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: ctrl,
                            style: GoogleFonts.inter(
                                color: _Zal.ink, fontSize: 12),
                            decoration: InputDecoration(
                              hintText: 'Текст напоминания',
                              hintStyle: GoogleFonts.inter(
                                  color: _Zal.muted, fontSize: 11),
                              isDense: true,
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        Material(
                          color: _Zal.sage,
                          borderRadius: BorderRadius.circular(9),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () async {
                              final text = ctrl.text.trim();
                              if (text.isEmpty) return;
                              HapticFeedback.lightImpact();
                              await service.addReminder(
                                  dayKey: feed.selectedDayKey,
                                  timeMin: newTime,
                                  title: text);
                              ctrl.clear();
                              setSheet(() {});
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 11, vertical: 8),
                              child: Icon(Icons.add_rounded,
                                  size: 16, color: Color(0xFF10160D)),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ]),
          ),
        );
      },
    ),
  );
}

Widget _blockLabel(String t) => Text(t,
    style: GoogleFonts.inter(
        color: _Zal.muted,
        fontSize: 9,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.5));

Widget _testBtn(String label, VoidCallback onTap) => Material(
  color: _Zal.yellow.withOpacity(0.12),
  borderRadius: BorderRadius.circular(11),
  child: InkWell(
    borderRadius: BorderRadius.circular(11),
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: _Zal.yellow.withOpacity(0.35))),
      child: Center(
        child: Text(label,
            style: GoogleFonts.inter(
                color: _Zal.yellow,
                fontSize: 11,
                fontWeight: FontWeight.w800)),
      ),
    ),
  ),
);
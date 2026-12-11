// Применение графика работы к неделе: 5/2, 2/2, студент и т.д.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/day_template.dart';
import '../../providers/day_feed_provider.dart';

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const sage = Color(0xFF8CD9B4);
  static const peach = Color(0xFFFFB17A);
}

Future<void> showApplyScheduleSheet(
    BuildContext context,
    DayFeedProvider feed,
    ) async {
  HapticFeedback.selectionClick();

  final workTemplates = feed.templates.where((t) => t.isWorkday).toList();
  final weekendTemplates = feed.templates.where((t) => !t.isWorkday).toList();

  DayTemplate? selectedWork = workTemplates.isNotEmpty ? workTemplates.first : null;
  DayTemplate? selectedWeekend = weekendTemplates.isNotEmpty ? weekendTemplates.first : null;
  var schedule = WorkSchedule.standard52;
  var weekStart = feed.selectedDate.subtract(Duration(days: feed.selectedDate.weekday - 1));

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        return Container(
          height: MediaQuery.sizeOf(ctx).height * 0.82,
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
                      color: _Zal.line, borderRadius: BorderRadius.circular(5))),
              const SizedBox(height: 14),
              Text('Применить график к неделе',
                  style: GoogleFonts.manrope(
                      color: _Zal.ink, fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Заполнить 7 дней шаблонами',
                  style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    // ── График ──
                    _sectionLabel('ГРАФИК РАБОТЫ'),
                    const SizedBox(height: 8),
                    ...WorkSchedule.values.map((s) {
                      final sel = s == schedule;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Material(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(13),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setSheet(() => schedule = s);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(13),
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(color: sel ? _Zal.sage : _Zal.line, width: sel ? 2 : 1)),
                              child: Row(children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(s.displayName,
                                        style: GoogleFonts.inter(
                                            color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w700)),
                                    Text(s.description,
                                        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                                  ]),
                                ),
                                if (sel)
                                  const Icon(Icons.check_circle_rounded, color: _Zal.sage, size: 20),
                              ]),
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 16),
                    // ── Шаблон для рабочих дней ──
                    _sectionLabel('ШАБЛОН ДЛЯ РАБОЧИХ ДНЕЙ'),
                    const SizedBox(height: 8),
                    if (workTemplates.isEmpty)
                      _emptyTemplateHint('Создай рабочий шаблон')
                    else
                      _templateDropdown(workTemplates, selectedWork, (v) {
                        setSheet(() => selectedWork = v);
                      }),
                    const SizedBox(height: 16),
                    // ── Шаблон для выходных ──
                    _sectionLabel('ШАБЛОН ДЛЯ ВЫХОДНЫХ'),
                    const SizedBox(height: 8),
                    if (weekendTemplates.isEmpty)
                      _emptyTemplateHint('Создай шаблон выходного')
                    else
                      _templateDropdown(weekendTemplates, selectedWeekend, (v) {
                        setSheet(() => selectedWeekend = v);
                      }),
                    const SizedBox(height: 16),
                    // ── Превью недели ──
                    _sectionLabel('ПРЕВЬЮ НЕДЕЛИ'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _Zal.line)),
                      child: Column(
                        children: List.generate(7, (i) {
                          final date = weekStart.add(Duration(days: i));
                          final isWorkday = schedule.workdays.contains(date.weekday);
                          final tpl = isWorkday ? selectedWork : selectedWeekend;
                          final dayLabel = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'][i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(children: [
                              Text(dayLabel,
                                  style: GoogleFonts.inter(
                                      color: _Zal.muted, fontSize: 10, fontWeight: FontWeight.w700)),
                              const SizedBox(width: 8),
                              Text('${date.day}.${date.month}',
                                  style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11)),
                              const Spacer(),
                              if (tpl != null)
                                Row(mainAxisSize: MainAxisSize.min, children: [
                                  Text(tpl.emoji, style: const TextStyle(fontSize: 13)),
                                  const SizedBox(width: 4),
                                  Text(tpl.name,
                                      style: GoogleFonts.inter(
                                          color: _Zal.muted, fontSize: 10, fontWeight: FontWeight.w600)),
                                ])
                              else
                                Text('—', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                            ]),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: double.infinity, height: 52,
                child: FilledButton(
                  onPressed: () async {
                    HapticFeedback.lightImpact();
                    final nav = Navigator.of(ctx);
                    await feed.applyWorkSchedule(
                        schedule, selectedWork, selectedWeekend, weekStart);
                    nav.pop();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text('График "${schedule.displayName}" применён',
                          style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12)),
                      backgroundColor: _Zal.paper,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ));
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _Zal.sage,
                    foregroundColor: const Color(0xFF10160D),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                  child: Text('ПРИМЕНИТЬ',
                      style: GoogleFonts.inter(fontWeight: FontWeight.w900, letterSpacing: 1)),
                ),
              ),
            ]),
          ),
        );
      },
    ),
  );
}

Widget _sectionLabel(String t) => Text(t,
    style: GoogleFonts.inter(
        color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4));

Widget _emptyTemplateHint(String hint) => Container(
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: _Zal.line)),
  child: Row(children: [
    const Icon(Icons.info_outline_rounded, color: _Zal.muted, size: 18),
    const SizedBox(width: 10),
    Text(hint, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
  ]),
);

Widget _templateDropdown(
    List<DayTemplate> templates,
    DayTemplate? selected,
    ValueChanged<DayTemplate?> onChanged,
    ) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: _Zal.line)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<DayTemplate>(
          value: selected,
          isExpanded: true,
          dropdownColor: _Zal.paper,
          style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _Zal.muted),
          items: templates.map((t) {
            return DropdownMenuItem(
              value: t,
              child: Row(children: [
                Text(t.emoji, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Text(t.name, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13)),
              ]),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
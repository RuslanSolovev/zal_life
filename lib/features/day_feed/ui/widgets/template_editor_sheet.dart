
// features/day_feed/ui/widgets/day_template_editor.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';

import '../../models/day_feed_models.dart';
import '../../models/day_template.dart';
import '../../providers/day_feed_provider.dart';
import 'day_time_picker.dart';
import 'segment_sheet.dart' show segmentTypeColor;

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const elevated = Color(0xFF1B241F);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const lime = Color(0xFFD4FF83);
  static const sage = Color(0xFF8CD9B4);
  static const peach = Color(0xFFFFB17A);
  static const rose = Color(0xFFFF8F9B);
  static const blue = Color(0xFF8EB8FF);
  static const yellow = Color(0xFFF0D477);
}

const _emojis = [
  '📅', '💼', '🌴', '💪', '🎓',
  '🏠', '🚶', '🌅', '⚡', '🎉',
  '🧠', '☀️', '🌿', '🏃', '🎯',
];

const _colors = [
  _Zal.sage,
  _Zal.peach,
  _Zal.lime,
  _Zal.blue,
  _Zal.yellow,
  _Zal.rose,
  Color(0xFF9B83D8),
  Color(0xFF6FC79A),
];

Future<void> showTemplateEditor(
    BuildContext context,
    DayFeedProvider feed, {
      DayTemplate? template,
    }) async {
  HapticFeedback.selectionClick();

  final editing = template != null;
  final nameCtrl = TextEditingController(text: template?.name ?? '');

  var emoji = template?.emoji ?? '📅';
  var accent = template?.accentColor ?? _Zal.sage;
  var wakeMin = template?.wakePlannedMin ?? 420;
  var sleepMin = template?.sleepPlannedMin ?? 1380;
  var sleepGoal = template?.sleepGoalMin ?? 480;
  var isWorkday = template?.isWorkday ?? false;
  var segments = List<DaySegment>.from(template?.segments ?? []);

  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.72),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final viewInsets = MediaQuery.of(ctx).viewInsets.bottom;
          final screenH = MediaQuery.sizeOf(ctx).height;

          final sheetH = math.min(
            screenH * 0.93,
            math.max(300.0, screenH - viewInsets - 8),
          );

          final sleepHours = sleepGoal ~/ 60;
          final sleepMinutes = sleepGoal % 60;

          String sleepLabel() {
            if (sleepMinutes == 0) return '$sleepHours ч';
            return '$sleepHours ч $sleepMinutes мин';
          }

          Widget sectionTitle(
              String number,
              String title, {
                String? trailing,
              }) {
            return Row(
              children: [
                Text(
                  number,
                  style: GoogleFonts.manrope(
                    color: accent.withOpacity(0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.35,
                  ),
                ),
                const Spacer(),
                if (trailing != null)
                  Text(
                    trailing,
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            );
          }

          Widget previewHeader() {
            return Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: _Zal.line),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: accent.withOpacity(0.32),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 29),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          editing ? 'ШАБЛОН ДНЯ' : 'НОВЫЙ СЦЕНАРИЙ',
                          style: GoogleFonts.inter(
                            color: accent,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.7,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          nameCtrl.text.trim().isEmpty
                              ? 'Мой день'
                              : nameCtrl.text.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isWorkday
                              ? 'Рабочий сценарий'
                              : 'Личный сценарий',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withOpacity(0.5),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          Widget timeCard({
            required String label,
            required int value,
            required Color color,
            required IconData icon,
            required VoidCallback onTap,
          }) {
            return Expanded(
              child: Material(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(21),
                child: InkWell(
                  borderRadius: BorderRadius.circular(21),
                  onTap: onTap,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(13, 14, 12, 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(21),
                      border: Border.all(color: _Zal.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(icon, size: 14, color: color),
                            const SizedBox(width: 6),
                            Text(
                              label,
                              style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const Spacer(),
                            const Icon(
                              Icons.edit_rounded,
                              color: _Zal.muted,
                              size: 12,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          formatDayMinutes(value),
                          style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 26,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          value >= 1440
                              ? 'Следующий день'
                              : 'Изменить время',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          Widget sleepPanel() {
            return Container(
              padding: const EdgeInsets.fromLTRB(15, 15, 15, 10),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _Zal.line),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 37,
                        height: 37,
                        decoration: BoxDecoration(
                          color: _Zal.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.nights_stay_rounded,
                          color: _Zal.blue,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ЦЕЛЬ СНА',
                              style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Время на восстановление',
                              style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        sleepLabel(),
                        style: GoogleFonts.manrope(
                          color: _Zal.blue,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  SliderTheme(
                    data: SliderTheme.of(ctx).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 15,
                      ),
                    ),
                    child: Slider(
                      value: sleepGoal.toDouble(),
                      min: 360,
                      max: 600,
                      divisions: 8,
                      activeColor: _Zal.blue,
                      inactiveColor: _Zal.line,
                      onChanged: (value) {
                        HapticFeedback.selectionClick();
                        setSheet(() => sleepGoal = value.round());
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _smallText('6 часов'),
                        _smallText('8 часов'),
                        _smallText('10 часов'),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          Widget workdayPanel() {
            return Material(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(21),
              child: InkWell(
                borderRadius: BorderRadius.circular(21),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setSheet(() => isWorkday = !isWorkday);
                },
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(21),
                    border: Border.all(
                      color: isWorkday
                          ? _Zal.peach.withOpacity(0.45)
                          : _Zal.line,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _Zal.peach.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.work_outline_rounded,
                          color: _Zal.peach,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Рабочий день',
                              style: GoogleFonts.manrope(
                                color: _Zal.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Учитывать в графике 5/2',
                              style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: isWorkday,
                        activeColor: _Zal.sage,
                        onChanged: (value) {
                          HapticFeedback.selectionClick();
                          setSheet(() => isWorkday = value);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          Widget segmentTile(int index, DaySegment segment) {
            final color = segmentTypeColor(segment.type);
            final title = (segment.title?.trim().isNotEmpty ?? false)
                ? segment.title!.trim()
                : segment.type.displayName;

            final start = segment.plannedStartMin != null
                ? formatDayMinutes(segment.plannedStartMin!)
                : '—';

            final end = segment.plannedEndMin != null
                ? formatDayMinutes(segment.plannedEndMin!)
                : '—';

            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 48,
                    child: Column(
                      children: [
                        Text(
                          start,
                          style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Container(
                            width: 2,
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: color.withOpacity(0.25)),
                    ),
                    child: Center(
                      child: Text(
                        segment.type.emoji,
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Material(
                      color: _Zal.paper,
                      borderRadius: BorderRadius.circular(17),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(17),
                        onTap: () async {
                          final updated = await _pickTemplateSegment(
                            ctx,
                            existing: segment,
                          );

                          if (updated != null) {
                            setSheet(() => segments[index] = updated);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(17),
                            border: Border.all(color: _Zal.line),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        color: _Zal.ink,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '$start — $end',
                                      style: GoogleFonts.inter(
                                        color: _Zal.muted,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 5),
                              const Icon(
                                Icons.edit_rounded,
                                size: 14,
                                color: _Zal.muted,
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  HapticFeedback.mediumImpact();
                                  setSheet(() => segments.removeAt(index));
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(3),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: _Zal.rose,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.only(bottom: viewInsets),
            child: Container(
              height: sheetH,
              decoration: const BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(34),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _Zal.line,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 17, 15, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'DAY STUDIO  /  ${editing ? 'EDIT' : 'CREATE'}',
                                  style: GoogleFonts.inter(
                                    color: _Zal.lime,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  editing
                                      ? 'Сценарий дня'
                                      : 'Создай свой день',
                                  style: GoogleFonts.manrope(
                                    color: _Zal.ink,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (editing)
                            _CircleButton(
                              icon: Icons.delete_outline_rounded,
                              color: _Zal.rose,
                              onTap: () async {
                                final confirmed = await _confirm(
                                  ctx,
                                  'Удалить шаблон?',
                                  '«${template!.name}» будет удалён без возможности восстановления.',
                                );

                                if (confirmed == true && ctx.mounted) {
                                  await feed.deleteTemplate(template.id);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
                        children: [
                          previewHeader(),
                          const SizedBox(height: 24),

                          sectionTitle('01', 'НАЗВАНИЕ СЦЕНАРИЯ'),
                          const SizedBox(height: 10),
                          TextField(
                            controller: nameCtrl,
                            onChanged: (_) => setSheet(() {}),
                            style: GoogleFonts.inter(
                              color: _Zal.ink,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                            cursorColor: _Zal.lime,
                            decoration: _inputDecoration(
                              hint: 'Например, Рабочий день',
                            ),
                          ),

                          const SizedBox(height: 24),
                          sectionTitle('02', 'ХАРАКТЕР ДНЯ'),
                          const SizedBox(height: 11),
                          Text(
                            'Выбери символ',
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _emojis.map((item) {
                              final selected = item == emoji;

                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setSheet(() => emoji = item);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 170),
                                  width: 43,
                                  height: 43,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? accent.withOpacity(0.16)
                                        : _Zal.paper,
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: selected ? accent : _Zal.line,
                                      width: selected ? 1.4 : 1,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      item,
                                      style: const TextStyle(fontSize: 21),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Цветовая метка',
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 13,
                            children: _colors.map((color) {
                              final selected = color.value == accent.value;

                              return GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setSheet(() => accent = color);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 35,
                                  height: 35,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: selected
                                          ? _Zal.ink
                                          : Colors.transparent,
                                      width: 2.5,
                                    ),
                                    boxShadow: selected
                                        ? [
                                      BoxShadow(
                                        color: color.withOpacity(0.38),
                                        blurRadius: 13,
                                      ),
                                    ]
                                        : null,
                                  ),
                                  child: selected
                                      ? const Icon(
                                    Icons.check_rounded,
                                    color: _Zal.canvas,
                                    size: 17,
                                  )
                                      : null,
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 26),
                          sectionTitle('03', 'РИТМ ДНЯ'),
                          const SizedBox(height: 11),
                          Row(
                            children: [
                              timeCard(
                                label: 'ПОДЪЁМ',
                                value: wakeMin,
                                color: _Zal.yellow,
                                icon: Icons.wb_sunny_rounded,
                                onTap: () async {
                                  final result = await showDayTimePicker(
                                    ctx,
                                    initialMin: wakeMin,
                                    title: 'Время подъёма',
                                  );
                                  if (result != null) {
                                    setSheet(() => wakeMin = result);
                                  }
                                },
                              ),
                              const SizedBox(width: 10),
                              timeCard(
                                label: 'ОТБОЙ',
                                value: sleepMin,
                                color: _Zal.blue,
                                icon: Icons.nights_stay_rounded,
                                onTap: () async {
                                  final result = await showDayTimePicker(
                                    ctx,
                                    initialMin: sleepMin,
                                    title: 'Время отхода ко сну',
                                  );
                                  if (result != null) {
                                    setSheet(() => sleepMin = result);
                                  }
                                },
                              ),
                            ],
                          ),

                          const SizedBox(height: 13),
                          sleepPanel(),

                          const SizedBox(height: 24),
                          sectionTitle('04', 'ТИП ДНЯ'),
                          const SizedBox(height: 11),
                          workdayPanel(),

                          const SizedBox(height: 27),
                          sectionTitle(
                            '05',
                            'СЦЕНАРИЙ ПО ЧАСАМ',
                            trailing: '${segments.length} СОБЫТИЙ',
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Добавь активности, которые повторяются в этом дне.',
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 10,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 14),

                          if (segments.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 24,
                              ),
                              decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: _Zal.line),
                              ),
                              child: Column(
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: accent.withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.view_timeline_rounded,
                                      color: accent,
                                      size: 25,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Пока здесь свободно',
                                    style: GoogleFonts.manrope(
                                      color: _Zal.ink,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Добавь работу, тренировки, дорогу или отдых.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.inter(
                                      color: _Zal.muted,
                                      fontSize: 10,
                                      height: 1.5,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...segments.asMap().entries.map(
                                  (entry) => segmentTile(
                                entry.key,
                                entry.value,
                              ),
                            ),

                          const SizedBox(height: 7),
                          Material(
                            color: accent.withOpacity(0.09),
                            borderRadius: BorderRadius.circular(18),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () async {
                                final segment =
                                await _pickTemplateSegment(ctx);

                                if (segment != null) {
                                  setSheet(() {
                                    segments.add(segment);
                                    segments.sort((a, b) =>
                                        (a.plannedStartMin ?? 0).compareTo(
                                          b.plannedStartMin ?? 0,
                                        ));
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                  horizontal: 15,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: accent.withOpacity(0.3),
                                    style: BorderStyle.solid,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.add_circle_outline_rounded,
                                      color: accent,
                                      size: 19,
                                    ),
                                    const SizedBox(width: 9),
                                    Text(
                                      'Добавить событие',
                                      style: GoogleFonts.inter(
                                        color: _Zal.ink,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                      decoration: BoxDecoration(
                        color: _Zal.canvas,
                        border: Border(
                          top: BorderSide(
                            color: _Zal.line.withOpacity(0.75),
                          ),
                        ),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          onPressed: () async {
                            final name = nameCtrl.text.trim();
                            if (name.isEmpty) {
                              HapticFeedback.vibrate();
                              return;
                            }

                            HapticFeedback.lightImpact();
                            final navigator = Navigator.of(ctx);

                            final result = DayTemplate(
                              id: template?.id ?? const Uuid().v4(),
                              name: name,
                              emoji: emoji,
                              accentColor: accent,
                              wakePlannedMin: wakeMin,
                              sleepPlannedMin: sleepMin,
                              sleepGoalMin: sleepGoal,
                              segments: segments,
                              isWorkday: isWorkday,
                            );

                            if (editing) {
                              await feed.updateTemplate(result);
                            } else {
                              await feed.addTemplate(result);
                            }

                            if (ctx.mounted) navigator.pop();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            foregroundColor: const Color(0xFF10160D),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(19),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                editing
                                    ? Icons.check_rounded
                                    : Icons.add_rounded,
                                size: 19,
                              ),
                              const SizedBox(width: 9),
                              Text(
                                editing
                                    ? 'СОХРАНИТЬ ШАБЛОН'
                                    : 'СОЗДАТЬ ШАБЛОН',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  } finally {
    nameCtrl.dispose();
  }
}

// ─────────────────────────────────────────────────────────────
// TEMPLATE SEGMENT PICKER
// Самостоятельный пикер, не использует DayFeedProvider.
// ─────────────────────────────────────────────────────────────

Future<DaySegment?> _pickTemplateSegment(
    BuildContext context, {
      DaySegment? existing,
    }) async {
  var type = existing?.type ?? SegmentType.work;

  final titleCtrl = TextEditingController(
    text: existing?.title ?? '',
  );

  var startMin = existing?.plannedStartMin ?? 540;
  var endMin = existing?.plannedEndMin ?? 1080;

  double? met = existing?.met ??
      (type == SegmentType.work
          ? 1.5
          : type == SegmentType.workout
          ? 5.0
          : null);

  try {
    return await showModalBottomSheet<DaySegment>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.72),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final viewInsets = MediaQuery.of(ctx).viewInsets.bottom;
          final screenH = MediaQuery.sizeOf(ctx).height;

          final sheetH = math.min(
            screenH * 0.76,
            math.max(280.0, screenH - viewInsets - 8),
          );

          final showMet =
              type == SegmentType.work || type == SegmentType.workout;

          final color = segmentTypeColor(type);

          Widget typeOption(SegmentType item) {
            final selected = item == type;
            final itemColor = segmentTypeColor(item);

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setSheet(() {
                    type = item;

                    if (type == SegmentType.work) {
                      met ??= 1.5;
                    } else if (type == SegmentType.workout) {
                      met ??= 5.0;
                    } else {
                      met = null;
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? itemColor.withOpacity(0.14)
                        : _Zal.paper,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: selected ? itemColor : _Zal.line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.emoji,
                        style: const TextStyle(fontSize: 15),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        item.displayName,
                        style: GoogleFonts.inter(
                          color: selected ? _Zal.ink : _Zal.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 5),
                        Icon(
                          Icons.check_rounded,
                          color: itemColor,
                          size: 13,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }

          Widget timeCard(
              String label,
              int value,
              Color accent,
              VoidCallback onTap,
              ) {
            return Expanded(
              child: Material(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(13),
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
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Изменить',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.only(bottom: viewInsets),
            child: Container(
              height: sheetH,
              decoration: const BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _Zal.line,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 17, 20, 13),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'DAY STUDIO  /  EVENT',
                                  style: GoogleFonts.inter(
                                    color: color,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  existing == null
                                      ? 'Новое событие'
                                      : 'Изменить событие',
                                  style: GoogleFonts.manrope(
                                    color: _Zal.ink,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.13),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Center(
                              child: Text(
                                type.emoji,
                                style: const TextStyle(fontSize: 22),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                        children: [
                          _label('ТИП АКТИВНОСТИ'),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: SegmentType.values
                                .where(
                                  (item) =>
                              item != SegmentType.wake &&
                                  item != SegmentType.sleep,
                            )
                                .map(typeOption)
                                .toList(),
                          ),
                          const SizedBox(height: 22),
                          _label('НАЗВАНИЕ'),
                          const SizedBox(height: 10),
                          TextField(
                            controller: titleCtrl,
                            style: GoogleFonts.inter(
                              color: _Zal.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            cursorColor: _Zal.lime,
                            decoration: _inputDecoration(
                              hint: 'Например, глубокая работа',
                            ),
                          ),
                          const SizedBox(height: 22),
                          _label('ВРЕМЕННОЙ ИНТЕРВАЛ'),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              timeCard(
                                'НАЧАЛО',
                                startMin,
                                _Zal.sage,
                                    () async {
                                  final result = await showDayTimePicker(
                                    ctx,
                                    initialMin: startMin,
                                    title: 'Начало',
                                  );
                                  if (result != null) {
                                    setSheet(() => startMin = result);
                                  }
                                },
                              ),
                              const SizedBox(width: 10),
                              timeCard(
                                'ЗАВЕРШЕНИЕ',
                                endMin,
                                _Zal.peach,
                                    () async {
                                  final result = await showDayTimePicker(
                                    ctx,
                                    initialMin: endMin,
                                    title: 'Конец',
                                  );
                                  if (result != null) {
                                    setSheet(() => endMin = result);
                                  }
                                },
                              ),
                            ],
                          ),
                          if (showMet) ...[
                            const SizedBox(height: 22),
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                15,
                                14,
                                15,
                                10,
                              ),
                              decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: _Zal.line),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.bolt_rounded,
                                        color: _Zal.sage,
                                        size: 17,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'ИНТЕНСИВНОСТЬ · MET',
                                        style: GoogleFonts.inter(
                                          color: _Zal.muted,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.1,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        (met ?? 1.5).toStringAsFixed(1),
                                        style: GoogleFonts.manrope(
                                          color: _Zal.sage,
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Slider(
                                    value: (met ?? 1.5).clamp(1.0, 9.0),
                                    min: 1,
                                    max: 9,
                                    divisions: 16,
                                    activeColor: _Zal.sage,
                                    inactiveColor: _Zal.line,
                                    onChanged: (value) {
                                      setSheet(() => met = value);
                                    },
                                  ),
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      _smallText('Низкая'),
                                      _smallText('Умеренная'),
                                      _smallText('Высокая'),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: () {
                            var start = startMin;
                            var end = endMin;

                            if (end < start) {
                              final temp = start;
                              start = end;
                              end = temp;
                            }

                            final title = titleCtrl.text.trim();

                            HapticFeedback.lightImpact();

                            Navigator.pop(
                              ctx,
                              DaySegment(
                                id: existing?.id ?? const Uuid().v4(),
                                dayKey: 'template',
                                type: type,
                                source: SegmentSource.manual,
                                status: SegmentStatus.planned,
                                title: title.isEmpty ? null : title,
                                plannedStartMin: start,
                                plannedEndMin: end,
                                met: showMet ? met : null,
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            foregroundColor: const Color(0xFF10160D),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Text(
                            existing == null
                                ? 'ДОБАВИТЬ СОБЫТИЕ'
                                : 'СОХРАНИТЬ СОБЫТИЕ',
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  } finally {
    titleCtrl.dispose();
  }
}

// ─────────────────────────────────────────────────────────────
// SHARED UI
// ─────────────────────────────────────────────────────────────

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CircleButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Zal.line),
          ),
          child: Icon(icon, color: color, size: 19),
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration({required String hint}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(
      color: _Zal.muted.withOpacity(0.85),
      fontSize: 12,
    ),
    filled: true,
    fillColor: _Zal.paper,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 16,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: _Zal.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: const BorderSide(color: _Zal.lime, width: 1.1),
    ),
  );
}

Widget _label(String text) {
  return Text(
    text,
    style: GoogleFonts.inter(
      color: _Zal.muted,
      fontSize: 9,
      fontWeight: FontWeight.w900,
      letterSpacing: 1.4,
    ),
  );
}

Widget _smallText(String text) {
  return Text(
    text,
    style: GoogleFonts.inter(
      color: _Zal.muted,
      fontSize: 9,
      fontWeight: FontWeight.w600,
    ),
  );
}

Future<bool?> _confirm(
    BuildContext context,
    String title,
    String message,
    ) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: _Zal.elevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      title: Text(
        title,
        style: GoogleFonts.manrope(
          color: _Zal.ink,
          fontSize: 17,
          fontWeight: FontWeight.w900,
        ),
      ),
      content: Text(
        message,
        style: GoogleFonts.inter(
          color: _Zal.muted,
          fontSize: 12,
          height: 1.5,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(
            'ОТМЕНА',
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(
            'УДАЛИТЬ',
            style: GoogleFonts.inter(
              color: _Zal.rose,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ),
  );
}

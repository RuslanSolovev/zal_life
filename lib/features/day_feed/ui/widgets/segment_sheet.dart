import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/day_feed_models.dart';
import '../../providers/day_feed_provider.dart';
import 'day_time_picker.dart';
import 'work_profile_sheet.dart';

// ═══════════════════════════════════════════════════════════════════
// ZAL LIFE · DAY COMPOSER
// Editorial dark · Intentional spacing · Soft geometry
//
// ФИКСЫ:
//   1. ratingOption больше НЕ возвращает Expanded — вызывающий код
//      уже оборачивает его в Expanded + Padding. Двойной Expanded
//      внутри Padding давал краш BoxParentData → FlexParentData.
//   2. timeCard: height 91 вместо minHeight — Spacer внутри Column
//      теперь получает ограниченную высоту (иначе краш unbounded flex).
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const elevated = Color(0xFF1A221D);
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

Color segmentTypeColor(SegmentType type) {
  switch (type) {
    case SegmentType.wake:
      return _Zal.yellow;
    case SegmentType.meal:
      return _Zal.peach;
    case SegmentType.commute:
      return _Zal.blue;
    case SegmentType.work:
      return _Zal.muted;
    case SegmentType.pause:
      return _Zal.sage;
    case SegmentType.workout:
      return _Zal.lime;
    case SegmentType.leisure:
      return _Zal.rose;
    case SegmentType.chores:
      return _Zal.peach;
    case SegmentType.rest:
      return _Zal.sage;
    case SegmentType.sleep:
      return _Zal.blue;
    case SegmentType.custom:
      return _Zal.muted;
  }
}

const _ratingEmoji = ['😞', '🙁', '😐', '🙂', '😄'];

({String emoji, String name, int def}) _commuteMeta(CommuteMode mode) {
  switch (mode) {
    case CommuteMode.walk:
      return (emoji: '🚶', name: 'Пешком', def: 15);
    case CommuteMode.bus:
      return (emoji: '🚌', name: 'Автобус', def: 20);
    case CommuteMode.metro:
      return (emoji: '🚇', name: 'Метро', def: 15);
    case CommuteMode.train:
      return (emoji: '🚆', name: 'Электричка', def: 30);
    case CommuteMode.car:
      return (emoji: '🚗', name: 'Авто', def: 20);
    case CommuteMode.bike:
      return (emoji: '🚴', name: 'Велосипед', def: 15);
    case CommuteMode.taxi:
      return (emoji: '🚕', name: 'Такси', def: 15);
    case CommuteMode.other:
      return (emoji: '🚏', name: 'Другое', def: 10);
  }
}

// ═══════════════════════════════════════════════════════════════════
// ENTRY POINT
// ═══════════════════════════════════════════════════════════════════

Future<void> showSegmentSheet(
    BuildContext context,
    DayFeedProvider feed, {
      DaySegment? segment,
      int? initialStartMin,
      int? initialEndMin,
    }) async {
  HapticFeedback.selectionClick();

  final editing = segment != null;

  var type = segment?.type ?? SegmentType.work;
  var startMin = segment?.plannedStartMin ?? initialStartMin;
  var endMin = segment?.plannedEndMin ?? initialEndMin;
  var rating = segment?.rating;
  var status = segment?.status ?? SegmentStatus.planned;

  final titleCtrl = TextEditingController(text: segment?.title ?? '');
  final commentCtrl = TextEditingController(text: segment?.comment ?? '');

  var legs = <Map<String, dynamic>>[];

  final rawLegs = segment?.extra['legs'];
  if (rawLegs is List) {
    for (final leg in rawLegs) {
      if (leg is Map) {
        legs.add({
          'mode': leg['mode']?.toString() ?? 'walk',
          'minutes': (leg['minutes'] as num?)?.toInt() ?? 10,
        });
      }
    }
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.72),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setSheet) {
          final profile = feed.workProfile;
          final viewInsets = MediaQuery.of(ctx).viewInsets.bottom;
          final screenHeight = MediaQuery.sizeOf(ctx).height;

          final sheetHeight = math.min(
            screenHeight * 0.91,
            math.max(260.0, screenHeight - viewInsets - 8),
          );

          int legsTotal() {
            return legs.fold<int>(
              0,
                  (sum, leg) => sum + ((leg['minutes'] as int?) ?? 0),
            );
          }

          int walkTotal() {
            return legs
                .where((leg) => leg['mode'] == 'walk')
                .fold<int>(
              0,
                  (sum, leg) => sum + ((leg['minutes'] as int?) ?? 0),
            );
          }

          void syncEndFromLegs() {
            if (type == SegmentType.commute &&
                startMin != null &&
                legs.isNotEmpty) {
              endMin = startMin! + legsTotal();
            }
          }

          Future<void> pickTime(bool isStart) async {
            final fallback = isStart
                ? 540
                : (startMin != null ? startMin! + 60 : 1080);

            final result = await showDayTimePicker(
              ctx,
              initialMin: (isStart ? startMin : endMin) ?? fallback,
              title: isStart ? 'Начало события' : 'Конец события',
            );

            if (result == null) return;

            setSheet(() {
              if (isStart) {
                startMin = result;
                syncEndFromLegs();
              } else {
                endMin = result;
              }
            });
          }

          void clearTime(bool isStart) {
            setSheet(() {
              if (isStart) {
                startMin = null;
              } else {
                endMin = null;
              }
            });
          }

          Widget eyebrow(String text) {
            return Text(
              text.toUpperCase(),
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            );
          }

          Widget timeCard({
            required String label,
            required int? value,
            required VoidCallback onTap,
            required VoidCallback onClear,
            required IconData icon,
          }) {
            final hasValue = value != null;

            return Material(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  // ФИКС: фиксированная высота вместо minHeight.
                  // Spacer внутри Column требует ограниченных constraints,
                  // а в SingleChildScrollView высота неограничена.
                  height: 91,
                  padding: const EdgeInsets.fromLTRB(14, 13, 11, 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: hasValue ? _Zal.line : _Zal.line.withOpacity(0.7),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, size: 13, color: _Zal.muted),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const Spacer(),
                          if (hasValue)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: onClear,
                              child: const Padding(
                                padding: EdgeInsets.all(3),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                  color: _Zal.muted,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            hasValue ? formatDayMinutes(value) : '—:—',
                            style: GoogleFonts.manrope(
                              color: hasValue ? _Zal.ink : _Zal.muted,
                              fontSize: 27,
                              height: 1,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.1,
                            ),
                          ),
                          if (hasValue && value >= 1440)
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 3),
                              child: Text(
                                '+1',
                                style: GoogleFonts.inter(
                                  color: _Zal.sage,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          const Spacer(),
                          const Icon(
                            Icons.edit_rounded,
                            size: 14,
                            color: _Zal.muted,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          Widget sectionHeading(
              String title, {
                String? trailing,
              }) {
            return Row(
              children: [
                eyebrow(title),
                const Spacer(),
                if (trailing != null)
                  Text(
                    trailing,
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            );
          }

          Widget typeChip(SegmentType item) {
            final selected = item == type;
            final color = segmentTypeColor(item);

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setSheet(() {
                    type = item;
                    syncEndFromLegs();
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? color.withOpacity(0.14)
                        : _Zal.paper,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected ? color.withOpacity(0.85) : _Zal.line,
                      width: selected ? 1.2 : 1,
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
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.check_rounded,
                          color: color,
                          size: 13,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }

          Widget commuteModeChip(CommuteMode mode) {
            final meta = _commuteMeta(mode);

            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setSheet(() {
                    legs.add({
                      'mode': mode.name,
                      'minutes': meta.def,
                    });
                    syncEndFromLegs();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(meta.emoji, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(
                        meta.name,
                        style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.add_rounded,
                        size: 14,
                        color: _Zal.blue,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          Widget commuteLegTile(int index, Map<String, dynamic> leg) {
            final mode = CommuteMode.values.firstWhere(
                  (item) => item.name == leg['mode'],
              orElse: () => CommuteMode.other,
            );

            final meta = _commuteMeta(mode);
            final minutes = (leg['minutes'] as int?) ?? 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(19),
                border: Border.all(color: _Zal.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 39,
                    height: 39,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _Zal.blue.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(
                      meta.emoji,
                      style: const TextStyle(fontSize: 18),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meta.name,
                          style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Этап ${index + 1}',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _stepBtn(
                    Icons.remove_rounded,
                        () {
                      setSheet(() {
                        leg['minutes'] = math.max(5, minutes - 5);
                        syncEndFromLegs();
                      });
                    },
                  ),
                  SizedBox(
                    width: 51,
                    child: Column(
                      children: [
                        Text(
                          '$minutes',
                          style: GoogleFonts.manrope(
                            color: _Zal.blue,
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'МИН',
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _stepBtn(
                    Icons.add_rounded,
                        () {
                      setSheet(() {
                        leg['minutes'] = minutes + 5;
                        syncEndFromLegs();
                      });
                    },
                  ),
                  const SizedBox(width: 9),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.mediumImpact();
                      setSheet(() {
                        legs.removeAt(index);
                        syncEndFromLegs();
                      });
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: _Zal.rose,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          Widget workProfileCard() {
            final hasProfile = profile != null;

            return Material(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(22),
              child: InkWell(
                borderRadius: BorderRadius.circular(22),
                onTap: () async {
                  await showWorkProfileSheet(ctx, feed);
                  setSheet(() {});
                },
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 43,
                        height: 43,
                        decoration: BoxDecoration(
                          color: _Zal.sage.withOpacity(0.11),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.work_outline_rounded,
                          color: _Zal.sage,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasProfile ? profile.name : 'Профиль работы',
                              style: GoogleFonts.manrope(
                                color: _Zal.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              hasProfile
                                  ? 'MET ${profile.met.toStringAsFixed(1)} · расход энергии'
                                  : 'Настрой профессию и нагрузку',
                              style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        hasProfile ? 'ИЗМЕНИТЬ' : 'НАСТРОИТЬ',
                        style: GoogleFonts.inter(
                          color: _Zal.sage,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: _Zal.muted,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          Widget statusOption(SegmentStatus item) {
            final selected = status == item;

            final label = item == SegmentStatus.planned
                ? 'План'
                : item == SegmentStatus.done
                ? 'Сделано'
                : 'Пропущено';

            final icon = item == SegmentStatus.planned
                ? Icons.schedule_rounded
                : item == SegmentStatus.done
                ? Icons.check_circle_outline_rounded
                : Icons.remove_circle_outline_rounded;

            final color = item == SegmentStatus.done
                ? _Zal.sage
                : item == SegmentStatus.planned
                ? _Zal.blue
                : _Zal.rose;

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setSheet(() => status = item);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? color.withOpacity(0.13) : _Zal.paper,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected ? color : _Zal.line,
                      width: selected ? 1.2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        icon,
                        color: selected ? color : _Zal.muted,
                        size: 18,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        label,
                        style: GoogleFonts.inter(
                          color: selected ? _Zal.ink : _Zal.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          // ФИКС: возвращаем контент БЕЗ Expanded.
          // Вызывающий код уже оборачивает в Expanded + Padding.
          Widget ratingOption(int index) {
            final value = index - 2;
            final selected = rating == value;

            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setSheet(() {
                  rating = selected ? null : value;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 53,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? _Zal.lime.withOpacity(0.13)
                      : _Zal.paper,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? _Zal.lime : _Zal.line,
                    width: selected ? 1.2 : 1,
                  ),
                ),
                child: Text(
                  _ratingEmoji[index],
                  style: const TextStyle(fontSize: 21),
                ),
              ),
            );
          }

          final duration = startMin != null && endMin != null
              ? endMin! - startMin!
              : null;

          return Padding(
            padding: EdgeInsets.only(bottom: viewInsets),
            child: Container(
              height: sheetHeight,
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
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 15, 14, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  editing ? 'РЕДАКТОР СОБЫТИЯ' : 'ПЛАНИРОВАНИЕ ДНЯ',
                                  style: GoogleFonts.inter(
                                    color: _Zal.muted,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  editing ? 'Сегмент дня' : 'Новое событие',
                                  style: GoogleFonts.manrope(
                                    color: _Zal.ink,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (editing)
                            _RoundAction(
                              icon: Icons.delete_outline_rounded,
                              color: _Zal.rose,
                              onTap: () async {
                                final navigator = Navigator.of(ctx);
                                HapticFeedback.mediumImpact();
                                await feed.deleteSegment(segment!.id);
                                if (navigator.mounted) navigator.pop();
                              },
                            ),
                          const SizedBox(width: 7),
                          _RoundAction(
                            icon: Icons.close_rounded,
                            onTap: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: _Zal.line.withOpacity(0.7),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 19, 20, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            sectionHeading(
                              'Тип события',
                              trailing: 'ВЫБЕРИ ОДИН',
                            ),
                            const SizedBox(height: 11),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: SegmentType.values
                                  .where(
                                    (item) =>
                                item != SegmentType.wake &&
                                    item != SegmentType.sleep,
                              )
                                  .map(typeChip)
                                  .toList(),
                            ),

                            const SizedBox(height: 23),

                            sectionHeading('Название'),
                            const SizedBox(height: 10),
                            TextField(
                              controller: titleCtrl,
                              textCapitalization: TextCapitalization.sentences,
                              style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              decoration: _fieldDecoration(
                                hint: type.displayName,
                                icon: Icons.edit_note_rounded,
                              ),
                            ),

                            const SizedBox(height: 23),

                            sectionHeading(
                              'Время события',
                              trailing: duration == null
                                  ? 'НЕ УКАЗАНО'
                                  : duration >= 0
                                  ? _durationLabel(duration)
                                  : 'ПРОВЕРЬ ИНТЕРВАЛ',
                            ),
                            const SizedBox(height: 11),
                            Row(
                              children: [
                                Expanded(
                                  child: timeCard(
                                    label: 'НАЧАЛО',
                                    value: startMin,
                                    icon: Icons.play_arrow_rounded,
                                    onTap: () => pickTime(true),
                                    onClear: () => clearTime(true),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 17,
                                    color: _Zal.muted.withOpacity(0.7),
                                  ),
                                ),
                                Expanded(
                                  child: timeCard(
                                    label: 'ЗАВЕРШЕНИЕ',
                                    value: endMin,
                                    icon: Icons.flag_rounded,
                                    onTap: () => pickTime(false),
                                    onClear: () => clearTime(false),
                                  ),
                                ),
                              ],
                            ),

                            if (!editing && initialStartMin != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 13,
                                      color: _Zal.sage,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      'Подобрано из свободного окна дня',
                                      style: GoogleFonts.inter(
                                        color: _Zal.sage,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            if (startMin != null &&
                                endMin != null &&
                                endMin! < startMin!)
                              Padding(
                                padding: const EdgeInsets.only(top: 9),
                                child: _Notice(
                                  icon: Icons.info_outline_rounded,
                                  color: _Zal.rose,
                                  text:
                                  'Конец раньше начала. При сохранении время будет автоматически переставлено.',
                                ),
                              ),

                            if (type == SegmentType.commute) ...[
                              const SizedBox(height: 25),
                              sectionHeading(
                                'Маршрут',
                                trailing: 'ДОБАВЬ ЭТАПЫ',
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Собери дорогу из нескольких видов транспорта.',
                                style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 11,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 7,
                                runSpacing: 7,
                                children: CommuteMode.values
                                    .map(commuteModeChip)
                                    .toList(),
                              ),
                              if (legs.isNotEmpty) ...[
                                const SizedBox(height: 13),
                                ...legs.asMap().entries.map(
                                      (entry) => commuteLegTile(
                                    entry.key,
                                    entry.value,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: _Zal.blue.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(19),
                                    border: Border.all(
                                      color: _Zal.blue.withOpacity(0.22),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: _Zal.blue.withOpacity(0.12),
                                          borderRadius:
                                          BorderRadius.circular(12),
                                        ),
                                        child: const Icon(
                                          Icons.route_rounded,
                                          color: _Zal.blue,
                                          size: 17,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${legsTotal()} минут в пути',
                                              style: GoogleFonts.manrope(
                                                color: _Zal.ink,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              'Пешком ≈ ${walkTotal() * 100} шагов',
                                              style: GoogleFonts.inter(
                                                color: _Zal.muted,
                                                fontSize: 10,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (startMin == null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 9),
                                    child: Text(
                                      'Укажи начало маршрута — конец рассчитается автоматически.',
                                      style: GoogleFonts.inter(
                                        color: _Zal.muted,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                              ] else
                                const _EmptyRoute(),
                            ],

                            if (type == SegmentType.work) ...[
                              const SizedBox(height: 25),
                              sectionHeading('Нагрузка и профессия'),
                              const SizedBox(height: 11),
                              workProfileCard(),
                            ],

                            if (editing) ...[
                              const SizedBox(height: 25),
                              sectionHeading('Статус события'),
                              const SizedBox(height: 11),
                              Row(
                                children: [
                                  statusOption(SegmentStatus.planned),
                                  const SizedBox(width: 8),
                                  statusOption(SegmentStatus.done),
                                  const SizedBox(width: 8),
                                  statusOption(SegmentStatus.skipped),
                                ],
                              ),

                              const SizedBox(height: 25),

                              sectionHeading(
                                'Влияние на энергию',
                                trailing: 'ТВОЁ ОЩУЩЕНИЕ',
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Как этот отрезок дня повлиял на твоё состояние?',
                                style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 10.5,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 11),
                              Row(
                                children: List.generate(5, (index) {
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsets.only(
                                        right: index == 4 ? 0 : 8,
                                      ),
                                      child: ratingOption(index),
                                    ),
                                  );
                                }),
                              ),

                              const SizedBox(height: 24),

                              sectionHeading('Заметка'),
                              const SizedBox(height: 10),
                              TextField(
                                controller: commentCtrl,
                                maxLines: 3,
                                minLines: 2,
                                textCapitalization:
                                TextCapitalization.sentences,
                                style: GoogleFonts.inter(
                                  color: _Zal.ink,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                                decoration: _fieldDecoration(
                                  hint: 'Что важно запомнить об этом событии?',
                                  icon: Icons.notes_rounded,
                                  alignTop: true,
                                ),
                              ),
                            ],

                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),

                    // Sticky action area.
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                      decoration: BoxDecoration(
                        color: _Zal.canvas,
                        border: Border(
                          top: BorderSide(
                            color: _Zal.line.withOpacity(0.8),
                          ),
                        ),
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: FilledButton(
                          onPressed: () async {
                            final navigator = Navigator.of(ctx);

                            var start = startMin;
                            var end = endMin;

                            if (start != null &&
                                end != null &&
                                end < start) {
                              final temp = start;
                              start = end;
                              end = temp;
                            }

                            final title = titleCtrl.text.trim();
                            final comment = commentCtrl.text.trim();
                            final met = type == SegmentType.work
                                ? profile?.met
                                : null;

                            final extra = Map<String, dynamic>.from(
                              segment?.extra ?? const {},
                            );

                            if (type == SegmentType.commute) {
                              extra['legs'] = legs
                                  .map(
                                    (leg) => {
                                  'mode': leg['mode'],
                                  'minutes': leg['minutes'],
                                },
                              )
                                  .toList();
                            } else {
                              extra.remove('legs');
                            }

                            HapticFeedback.lightImpact();

                            if (!editing) {
                              final created = await feed.addSegment(
                                type: type,
                                title: title.isEmpty ? null : title,
                                plannedStartMin: start,
                                plannedEndMin: end,
                                met: met,
                              );

                              if (rating != null ||
                                  comment.isNotEmpty ||
                                  status != SegmentStatus.planned ||
                                  extra.isNotEmpty) {
                                await feed.updateSegment(
                                  created.copyWith(
                                    status: status,
                                    rating: rating,
                                    comment:
                                    comment.isEmpty ? null : comment,
                                    extra: extra,
                                    actualStartMin:
                                    status == SegmentStatus.done
                                        ? start
                                        : null,
                                    actualEndMin:
                                    status == SegmentStatus.done
                                        ? end
                                        : null,
                                  ),
                                );
                              }
                            } else {
                              await feed.updateSegment(
                                segment!.copyWith(
                                  type: type,
                                  title: title,
                                  plannedStartMin: start,
                                  clearPlannedStart: start == null,
                                  plannedEndMin: end,
                                  clearPlannedEnd: end == null,
                                  met: met,
                                  clearMet: met == null,
                                  status: status,
                                  rating: rating,
                                  clearRating: rating == null,
                                  comment: comment,
                                  extra: extra,
                                  clearActual: status != SegmentStatus.done,
                                  actualStartMin:
                                  status == SegmentStatus.done
                                      ? (segment.actualStartMin ?? start)
                                      : null,
                                  actualEndMin:
                                  status == SegmentStatus.done
                                      ? (segment.actualEndMin ?? end)
                                      : null,
                                ),
                              );
                            }

                            if (navigator.mounted) navigator.pop();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            foregroundColor: const Color(0xFF10160D),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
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
                                editing ? 'СОХРАНИТЬ ИЗМЕНЕНИЯ' : 'ДОБАВИТЬ В ДЕНЬ',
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
      );
    },
  );

  titleCtrl.dispose();
  commentCtrl.dispose();
}

// ═══════════════════════════════════════════════════════════════════
// SUPPORTING COMPONENTS
// ═══════════════════════════════════════════════════════════════════

InputDecoration _fieldDecoration({
  required String hint,
  required IconData icon,
  bool alignTop = false,
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(
      color: _Zal.muted,
      fontSize: 12,
      fontWeight: FontWeight.w500,
    ),
    prefixIcon: Padding(
      padding: EdgeInsets.only(
        left: 14,
        right: 10,
        top: alignTop ? 13 : 0,
      ),
      child: Icon(icon, color: _Zal.muted, size: 18),
    ),
    prefixIconConstraints: const BoxConstraints(
      minWidth: 42,
      minHeight: 42,
    ),
    filled: true,
    fillColor: _Zal.paper,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 15,
      vertical: 15,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(19),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(19),
      borderSide: const BorderSide(color: _Zal.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(19),
      borderSide: const BorderSide(
        color: _Zal.lime,
        width: 1.2,
      ),
    ),
  );
}

String _durationLabel(int minutes) {
  if (minutes < 60) return '$minutes МИН';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;

  if (rest == 0) return '$hours Ч';
  return '$hours Ч $rest МИН';
}

Widget _stepBtn(IconData icon, VoidCallback onTap) {
  return Material(
    color: _Zal.canvas,
    borderRadius: BorderRadius.circular(11),
    child: InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(11),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: _Zal.line),
        ),
        child: Icon(
          icon,
          size: 15,
          color: _Zal.ink,
        ),
      ),
    ),
  );
}

class _RoundAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _RoundAction({
    required this.icon,
    required this.onTap,
    this.color = _Zal.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Zal.paper,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 19,
            color: color,
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _Notice({
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                color: _Zal.ink,
                fontSize: 10,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyRoute extends StatelessWidget {
  const _EmptyRoute();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: _Zal.paper.withOpacity(0.65),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _Zal.line,
          style: BorderStyle.solid,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.add_road_rounded,
            color: _Zal.blue,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Добавь первый этап маршрута выше',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
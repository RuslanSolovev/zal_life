// ZAL LIFE — ЧЕК ДНЯ (факт): питание + тренировки + итог под полосой шагов.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../fitness/models/enums.dart';
import '../../../fitness/providers/fitness_provider.dart';
import '../../../nutrition/models/nutrition_program.dart';
import '../../../nutrition/providers/nutrition_provider.dart';
import '../../providers/day_feed_provider.dart';
import '../../services/day_segment_meta.dart';

class DayReceiptExtras extends StatelessWidget {
  final DayFeedProvider feed;
  final NutritionProvider? nutrition;
  final FitnessProvider? fitness;
  const DayReceiptExtras({
    super.key,
    required this.feed,
    required this.nutrition,
    required this.fitness,
  });

  @override
  Widget build(BuildContext context) {
    final n = nutrition;
    final f = fitness;
    final date = feed.selectedDate;
    final today = feed.isTodaySelected;

    final totals = n != null ? liveDayTotals(n, date) : null;

    // Тренировки за день — только завершённые.
    final logs = f
        ?.getLogsForDate(date)
        .where((l) => l.status == WorkoutDayStatus.completed)
        .toList() ??
        const [];
    final merged = <String, double>{};
    var minutes = 0;
    for (final l in logs) {
      final m = l.totalByMetric ??
          (l.totalVolume != null && l.totalVolume! > 0
              ? {'kg': l.totalVolume!}
              : <String, double>{});
      m.forEach((k, v) => merged[k] = (merged[k] ?? 0) + v);
      if (l.startTime != null && l.endTime != null) {
        minutes += l.endTime!.difference(l.startTime!).inMinutes;
      }
    }
    final metric = primaryMetricLabel(merged);

    // Тип дня из активной программы питания.
    PlanDayType? dayType;
    if (n != null) {
      final day = n.planDays
          .where((d) =>
      d.date.year == date.year &&
          d.date.month == date.month &&
          d.date.day == date.day)
          .firstOrNull;
      if (day != null && day.dayType != PlanDayType.regular) {
        dayType = day.dayType;
      }
    }

    final hasAnything = totals != null || logs.isNotEmpty;
    if (!hasAnything) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        const _TearLine(),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              today ? 'ЧЕК ДНЯ · ПРОМЕЖУТОЧНО' : 'ЧЕК ДНЯ · ФАКТ',
              style: GoogleFonts.inter(
                color: DayMetaPalette.muted,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
                child:
                Container(height: 1, color: DayMetaPalette.line)),
            if (dayType != null) ...[
              const SizedBox(width: 9),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: DayMetaPalette.peach.withOpacity(.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color:
                      DayMetaPalette.peach.withOpacity(.3)),
                ),
                child: Text(
                  '${dayType.emoji} ${dayType.label.toUpperCase()}',
                  style: GoogleFonts.inter(
                    color: DayMetaPalette.peach,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .6,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (totals != null) ...[
          const SizedBox(height: 13),
          _nutritionRow(totals),
        ],
        if (logs.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Container(height: 1, color: DayMetaPalette.line),
          ),
          _trainingRow(logs.length, minutes, metric),
        ],
        const SizedBox(height: 13),
        Container(height: 1, color: DayMetaPalette.line),
        const SizedBox(height: 11),
        Row(
          children: [
            _footerChip(
              'ПО ПЛАНУ · ${(feed.adherence * 100).round()}%',
              DayMetaPalette.sage,
            ),
            const SizedBox(width: 7),
            if (today)
              _footerChip(
                'ЭНЕРГИЯ · ${feed.battery.percent}%',
                feed.battery.isCritical
                    ? DayMetaPalette.rose
                    : feed.battery.isLow
                    ? DayMetaPalette.yellow
                    : DayMetaPalette.sage,
              ),
            const Spacer(),
            Text(
              'ZAL LIFE',
              style: GoogleFonts.inter(
                color: DayMetaPalette.muted.withOpacity(.6),
                fontSize: 7.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _nutritionRow(
      ({double kcal, double p, double f, double c, int waterMl}) t) {
    final empty = t.kcal <= 0 && t.waterMl <= 0;
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: DayMetaPalette.peach.withOpacity(.12),
            shape: BoxShape.circle,
            border: Border.all(
                color: DayMetaPalette.peach.withOpacity(.3)),
          ),
          child: const Icon(Icons.restaurant_rounded,
              size: 19, color: DayMetaPalette.peach),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ПИТАНИЕ · ФАКТ',
                  style: GoogleFonts.inter(
                      color: DayMetaPalette.muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2)),
              const SizedBox(height: 3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    empty ? '—' : '${t.kcal.round()}',
                    style: GoogleFonts.manrope(
                      color: DayMetaPalette.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: -1.2,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text('ккал',
                        style: GoogleFonts.inter(
                            color: DayMetaPalette.muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              if (!empty) ...[
                const SizedBox(height: 5),
                Row(
                  children: [
                    _macroDot('Б', t.p, DayMetaPalette.sage),
                    const SizedBox(width: 10),
                    _macroDot('Ж', t.f, DayMetaPalette.peach),
                    const SizedBox(width: 10),
                    _macroDot('У', t.c, DayMetaPalette.blue),
                  ],
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text('Нет записей за этот день',
                      style: GoogleFonts.inter(
                          color: DayMetaPalette.muted,
                          fontSize: 9.5)),
                ),
            ],
          ),
        ),
        if (t.waterMl > 0)
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: DayMetaPalette.blue.withOpacity(.10),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                  color: DayMetaPalette.blue.withOpacity(.28)),
            ),
            child: Text(
              '💧 ${fmtDecimal(t.waterMl / 1000, 1)} л',
              style: GoogleFonts.inter(
                color: DayMetaPalette.blue,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }

  Widget _macroDot(String label, double v, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration:
          BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text('$label ${v.round()}г',
            style: GoogleFonts.inter(
                color: DayMetaPalette.ink,
                fontSize: 9.5,
                fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _trainingRow(int count, int minutes, String? metric) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: DayMetaPalette.sageSoft,
            shape: BoxShape.circle,
            border: Border.all(
                color: DayMetaPalette.sage.withOpacity(.3)),
          ),
          child: const Icon(Icons.fitness_center_rounded,
              size: 19, color: DayMetaPalette.sage),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ТРЕНИРОВКИ · ФАКТ',
                  style: GoogleFonts.inter(
                      color: DayMetaPalette.muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2)),
              const SizedBox(height: 3),
              Text(
                '$count ${_plural(count, 'тренировка', 'тренировки', 'тренировок')}'
                    '${minutes > 0 ? ' · $minutes мин' : ''}',
                style: GoogleFonts.manrope(
                  color: DayMetaPalette.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.3,
                ),
              ),
            ],
          ),
        ),
        if (metric != null)
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: DayMetaPalette.lime,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              metric,
              style: GoogleFonts.manrope(
                color: DayMetaPalette.forest,
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                letterSpacing: -.2,
              ),
            ),
          ),
      ],
    );
  }

  Widget _footerChip(String label, Color color) {
    return Container(
      padding:
      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(.28)),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: .7,
        ),
      ),
    );
  }

  String _plural(int n, String one, String few, String many) {
    final h = n % 100;
    final t = n % 10;
    if (h >= 11 && h <= 14) return many;
    if (t == 1) return one;
    if (t >= 2 && t <= 4) return few;
    return many;
  }
}

class _TearLine extends StatelessWidget {
  const _TearLine();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('✂',
            style: TextStyle(
                fontSize: 11, color: DayMetaPalette.muted)),
        const SizedBox(width: 6),
        Expanded(
          child: SizedBox(
            height: 1,
            child: CustomPaint(painter: _TearPainter()),
          ),
        ),
      ],
    );
  }
}

class _TearPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = DayMetaPalette.muted.withOpacity(.45)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + 5, 0), paint);
      x += 9;
    }
  }

  @override
  bool shouldRepaint(_TearPainter old) => false;
}
// Шит аналитики: скор недели, XP, энерго-карта, корреляции.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../fitness/providers/fitness_provider.dart';
import '../../../fitness/providers/pedometer_provider.dart';
import '../../../nutrition/providers/nutrition_provider.dart';
import '../../models/day_feed_models.dart';
import '../../providers/day_feed_provider.dart';
import '../../services/day_analytics.dart';
import 'segment_sheet.dart' show segmentTypeColor;

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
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

const _weekLabels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
const _ratingEmoji = ['😞', '🙁', '😐', '🙂', '😄'];

Future<void> showDayAnalyticsSheet(
    BuildContext context, DayFeedProvider feed) async {
  HapticFeedback.selectionClick();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AnalyticsSheet(feed: feed),
  );
}

class _AnalyticsSheet extends StatefulWidget {
  final DayFeedProvider feed;
  const _AnalyticsSheet({required this.feed});
  @override
  State<_AnalyticsSheet> createState() => _AnalyticsSheetState();
}

class _AnalyticsSheetState extends State<_AnalyticsSheet> {
  late final Future<AnalyticsData> _future;

  @override
  void initState() {
    super.initState();
    NutritionProvider? nutrition;
    FitnessProvider? fitness;
    PedometerProvider? pedometer;
    try {
      nutrition = context.read<NutritionProvider>();
    } catch (_) {}
    try {
      fitness = context.read<FitnessProvider>();
    } catch (_) {}
    try {
      pedometer = context.read<PedometerProvider>();
    } catch (_) {}
    final monday = widget.feed.selectedDate
        .subtract(Duration(days: widget.feed.selectedDate.weekday - 1));
    _future = DayAnalytics.load(
      weekStart: monday,
      nutrition: nutrition,
      fitness: fitness,
      pedometer: pedometer,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.88,
      decoration: const BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: const EdgeInsets.fromLTRB(19, 11, 19, 12),
      child: SafeArea(
        top: false,
        child: Column(children: [
          Container(
              width: 38, height: 4,
              decoration: BoxDecoration(
                  color: _Zal.line, borderRadius: BorderRadius.circular(5))),
          const SizedBox(height: 14),
          Row(children: [
            Text('Аналитика недели',
                style: GoogleFonts.manrope(
                    color: _Zal.ink, fontSize: 20, fontWeight: FontWeight.w900)),
            const Spacer(),
            const Icon(Icons.insights_rounded, color: _Zal.blue, size: 20),
          ]),
          const SizedBox(height: 12),
          Expanded(
            child: FutureBuilder<AnalyticsData>(
              future: _future,
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(
                      child: CircularProgressIndicator(color: _Zal.sage));
                }
                final data = snap.data!;
                final week = data.week;
                return ListView(
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _scoreHeader(week),
                    const SizedBox(height: 16),
                    _weekBars(week),
                    const SizedBox(height: 16),
                    if (week.best != null) _bestDay(week.best!),
                    const SizedBox(height: 16),
                    _energyMap(data.energy),
                    const SizedBox(height: 16),
                    _correlations(week.correlations),
                    const SizedBox(height: 12),
                    Text(
                      'Скор дня = план (30) + шаги (20) + приёмы пищи (15) + калории (10) + сон (15) + подъём вовремя (10). Корреляции показываются только при достаточной выборке.',
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 9.5, height: 1.4),
                    ),
                  ],
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  Widget _scoreHeader(WeekReport week) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF17211A), Color(0xFF101613)]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.lime.withOpacity(0.2)),
      ),
      child: Row(children: [
        SizedBox(
          width: 76, height: 76,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: week.avgScore / 100,
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                backgroundColor: _Zal.line,
                valueColor: const AlwaysStoppedAnimation(_Zal.lime),
              ),
            ),
            Text('${week.avgScore}',
                style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w900)),
          ]),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('СРЕДНИЙ СКОР',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4)),
            const SizedBox(height: 4),
            Text('${week.activeDays} активных дней',
                style: GoogleFonts.inter(
                    color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: _Zal.yellow.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(9)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star_rounded, size: 13, color: _Zal.yellow),
                const SizedBox(width: 4),
                Text('${week.totalXp} XP за неделю',
                    style: GoogleFonts.inter(
                        color: _Zal.yellow,
                        fontSize: 11,
                        fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _weekBars(WeekReport week) {
    final maxScore = 100;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('СКОР ПО ДНЯМ',
            style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4)),
        const SizedBox(height: 14),
        SizedBox(
          height: 110,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (i) {
              final d = week.days[i];
              final h = 8 + 82 * (d.score / maxScore);
              final isBest = week.best?.dayKey == d.dayKey;
              final color = !d.isActive
                  ? _Zal.line
                  : (isBest ? _Zal.lime : _Zal.sage.withOpacity(0.6));
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(d.isActive ? '${d.score}' : '—',
                          style: GoogleFonts.manrope(
                              color: isBest ? _Zal.lime : _Zal.muted,
                              fontSize: 9,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Container(
                        height: h,
                        decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(5)),
                      ),
                      const SizedBox(height: 6),
                      Text(_weekLabels[i],
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 8,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ]),
    );
  }

  Widget _bestDay(DayScore best) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _Zal.lime.withOpacity(0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Zal.lime.withOpacity(0.25))),
      child: Row(children: [
        const Icon(Icons.emoji_events_rounded, color: _Zal.lime, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ЛУЧШИЙ ДЕНЬ',
                style: GoogleFonts.inter(
                    color: _Zal.lime,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3)),
            const SizedBox(height: 3),
            Text(
                '${best.date.day}.${best.date.month.toString().padLeft(2, '0')} · скор ${best.score} · ${best.steps} шагов',
                style: GoogleFonts.inter(
                    color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      ]),
    );
  }

  Widget _energyMap(List<EnergyEntry> energy) {
    final charges = energy.where((e) => e.avgRating > 0).toList();
    final drains = energy.where((e) => e.avgRating < 0).toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ЭНЕРГО-КАРТА · 28 ДНЕЙ',
            style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4)),
        const SizedBox(height: 4),
        Text('Что заряжает и что забирает по твоим оценкам',
            style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
        const SizedBox(height: 12),
        if (energy.isEmpty)
          Text('Оценивай отрезки дня (😞…😄) — здесь появится карта.',
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11))
        else ...[
          _energyCol('ЗАРЯЖАЕТ', charges, _Zal.sage),
          const SizedBox(height: 12),
          _energyCol('ЗАБИРАЕТ', drains, _Zal.rose),
        ],
      ]),
    );
  }

  Widget _energyCol(String title, List<EnergyEntry> list, Color color) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title,
          style: GoogleFonts.inter(
              color: color, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
      const SizedBox(height: 8),
      if (list.isEmpty)
        Text('пока нет данных',
            style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10))
      else
        Wrap(
          spacing: 7, runSpacing: 7,
          children: list.map((e) {
            final emoji = _ratingEmoji[(e.avgRating.round() + 2).clamp(0, 4)];
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withOpacity(0.25))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(e.type.emoji, style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 5),
                Text(e.type.displayName,
                    style: GoogleFonts.inter(
                        color: _Zal.ink, fontSize: 10.5, fontWeight: FontWeight.w700)),
                const SizedBox(width: 5),
                Text(emoji, style: const TextStyle(fontSize: 11)),
                const SizedBox(width: 4),
                Text('×${e.count}',
                    style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9)),
              ]),
            );
          }).toList(),
        ),
    ]);
  }

  Widget _correlations(List<Correlation> list) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ЗАКОНОМЕРНОСТИ',
            style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4)),
        const SizedBox(height: 10),
        if (list.isEmpty)
          Text('Мало данных для выводов. Веди ленту ещё несколько дней.',
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11))
        else
          ...list.map((c) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              Container(
                width: 30, height: 30,
                decoration: BoxDecoration(
                    color: (c.positive ? _Zal.sage : _Zal.peach).withOpacity(0.14),
                    borderRadius: BorderRadius.circular(9)),
                child: Icon(
                    c.positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                    size: 15,
                    color: c.positive ? _Zal.sage : _Zal.peach),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(c.title,
                      style: GoogleFonts.inter(
                          color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(c.detail,
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 10.5, height: 1.3)),
                  Text('выборка: ${c.sampleA} / ${c.sampleB} дней',
                      style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9)),
                ]),
              ),
            ]),
          )),
      ]),
    );
  }
}
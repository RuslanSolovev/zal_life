// features/fitness/database/ui/screens/program_summary_screen.dart
// ZAL LIFE — DAY FEED EDITORIAL REDESIGN
// Мигрировано на единый источник темы Zal (zal_theme.dart).

import 'dart:math';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../models/helpers.dart';
import '../../../providers/fitness_provider.dart';
import 'package:zal_life/theme/zal_theme.dart';

/// Стили — геттеры, чтобы цвета брались из фасада Zal на каждый build.
class _T {
  static TextStyle get title => GoogleFonts.manrope(
      fontSize: 28,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.1,
      color: Zal.ink);
  static TextStyle get section => GoogleFonts.manrope(
      fontSize: 18,
      fontWeight: FontWeight.w800,
      letterSpacing: -.5,
      color: Zal.ink);
  static TextStyle get headline => GoogleFonts.manrope(
      fontSize: 14, fontWeight: FontWeight.w800, color: Zal.ink);
  static TextStyle get body => GoogleFonts.inter(
      fontSize: 13, fontWeight: FontWeight.w500, color: Zal.muted);
  static TextStyle get caption => GoogleFonts.inter(
      fontSize: 11, fontWeight: FontWeight.w500, color: Zal.muted);
  static TextStyle get overline => GoogleFonts.inter(
      fontSize: 9,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.3,
      color: Zal.muted);
  static TextStyle get number => GoogleFonts.manrope(
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()],
      color: Zal.ink);
}

class ProgramSummaryScreen extends StatefulWidget {
  final ProgramSession session;
  final WorkoutProgram program;
  final bool isDark;

  const ProgramSummaryScreen({
    super.key,
    required this.session,
    required this.program,
    this.isDark = false,
  });

  @override
  State<ProgramSummaryScreen> createState() => _ProgramSummaryScreenState();
}

class _ProgramSummaryScreenState extends State<ProgramSummaryScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _heroController;

  @override
  void initState() {
    super.initState();
    _heroController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..forward();
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _heroController.dispose();
    super.dispose();
  }

  Map<String, double> get _totalByMetric {
    final values = widget.session.totalByMetricCompleted;
    if (values.isNotEmpty) return values;
    if (widget.session.totalVolumeCompleted > 0)
      return {'kg': widget.session.totalVolumeCompleted};
    return {};
  }

  ({String label, String value, Color color}) _dominantMetric() {
    final m = _totalByMetric;
    final km = m['km'] ?? 0,
        rounds = m['rounds'] ?? 0,
        kg = m['kg'] ?? 0,
        sec = m['sec'] ?? 0;
    if (km > 0)
      return (
      label: 'КМ',
      value: km.toStringAsFixed(km >= 10 ? 1 : 2),
      color: Zal.blue
      );
    if (rounds > 0)
      return (
      label: 'РАУНДЫ',
      value: rounds.toStringAsFixed(0),
      color: Zal.peach
      );
    if (kg > 0)
      return (
      label: 'КГ',
      value: kg >= 1000
          ? '${(kg / 1000).toStringAsFixed(1)}k'
          : kg.toStringAsFixed(0),
      color: Zal.sage
      );
    if (sec > 0)
      return sec >= 3600
          ? (
      label: 'ЧАСЫ',
      value: (sec / 3600).toStringAsFixed(1),
      color: Zal.peach
      )
          : (
      label: 'МИН',
      value: (sec / 60).toStringAsFixed(0),
      color: Zal.peach
      );
    return (label: '—', value: '0', color: Zal.muted);
  }

  ExerciseFormat _formatFor(Exercise ex) => ex.resolveFormat();

  String _fmtSec(int sec) {
    if (sec <= 0) return '0с';
    if (sec < 60) return '${sec}с';
    final m = sec ~/ 60, s = sec % 60;
    return s > 0 ? '${m}м ${s}с' : '${m}м';
  }

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final session = widget.session;
    final program = widget.program;
    final summary = session.summaryData;
    final completed = (summary['completedDays'] as num?)?.toInt() ??
        session.daySessions
            .where((d) => d.status == DaySessionStatus.completed)
            .length;
    final skipped = (summary['skippedDays'] as num?)?.toInt() ??
        session.daySessions
            .where((d) => d.status == DaySessionStatus.skipped)
            .length;
    final total = (summary['totalDays'] as num?)?.toInt() ?? program.days.length;
    final duration =
        (summary['durationDays'] as num?)?.toInt() ?? session.durationDays;

    return Scaffold(
      backgroundColor: Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildHero(program, session, duration),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 25, 20, 42),
            sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _buildMainStats(session, completed, total, duration),
                  const SizedBox(height: 27),
                  _buildCompletionChart(completed, skipped, total),
                  const SizedBox(height: 27),
                  _buildExerciseProgress(),
                  const SizedBox(height: 27),
                  _buildPerformanceHighlights(session),
                  const SizedBox(height: 27),
                  _buildDailyTimeline(session),
                  const SizedBox(height: 34),
                  _buildActionButtons(session),
                ])),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(
      WorkoutProgram program, ProgramSession session, int duration) {
    return SliverToBoxAdapter(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 34),
        decoration: BoxDecoration(
            color: Zal.forest,
            borderRadius:
            const BorderRadius.vertical(bottom: Radius.circular(34))),
        child: Stack(children: [
          Positioned(
              top: 55,
              right: -75,
              child: IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          Zal.lime.withOpacity(.14),
                          Colors.transparent
                        ])),
                  ))),
          SafeArea(
              bottom: false,
              child: Column(children: [
                Row(children: [
                  _roundButton(Icons.close_rounded, () => Navigator.pop(context)),
                  const Spacer(),
                  Text('ИТОГИ ПРОГРАММЫ',
                      style: _T.overline
                          .copyWith(color: Colors.white.withOpacity(.68))),
                  const Spacer(),
                  const SizedBox(width: 42),
                ]),
                const SizedBox(height: 28),
                AnimatedBuilder(
                  animation: _heroController,
                  builder: (_, child) => Transform.scale(
                      scale: .72 +
                          .28 *
                              Curves.easeOutBack
                                  .transform(_heroController.value),
                      child: child),
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                        color: Colors.white.withOpacity(.10),
                        shape: BoxShape.circle,
                        border:
                        Border.all(color: Zal.lime.withOpacity(.7), width: 1.5)),
                    child: const Center(
                        child: Text('🏆', style: TextStyle(fontSize: 48))),
                  ),
                ),
                const SizedBox(height: 23),
                Text('ЭТАП ЗАВЕРШЁН',
                    style: _T.overline.copyWith(color: Zal.lime, letterSpacing: 2)),
                const SizedBox(height: 10),
                Text(program.name,
                    textAlign: TextAlign.center,
                    style: _T.title.copyWith(
                        color: Colors.white, fontSize: 27, height: 1.12)),
                const SizedBox(height: 13),
                Text(
                    '${_formatDate(session.startDate)}  —  ${_formatDate(session.endDate ?? DateTime.now())}',
                    style: _T.caption
                        .copyWith(color: Colors.white.withOpacity(.68))),
                const SizedBox(height: 18),
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.10),
                      borderRadius: BorderRadius.circular(30),
                      border:
                      Border.all(color: Colors.white.withOpacity(.16))),
                  child: Text(
                      '${_getDifficultyLabel(session.difficulty)}  ·  $duration ДНЕЙ',
                      style: _T.overline.copyWith(color: Colors.white)),
                ),
              ])),
        ]),
      ),
    );
  }

  Widget _roundButton(IconData icon, VoidCallback onTap) => Material(
    color: Colors.white.withOpacity(.12),
    shape: const CircleBorder(),
    child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: Colors.white, size: 20))),
  );

  String _getDifficultyLabel(ProgramDifficulty d) {
    switch (d) {
      case ProgramDifficulty.flexible:
        return 'ГИБКИЙ';
      case ProgramDifficulty.standard:
        return 'СТАНДАРТ';
      case ProgramDifficulty.hardcore:
        return 'ХАРДКОР';
    }
  }

  Widget _sectionHeading(String eyebrow, String title, {String? trailing}) =>
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(eyebrow, style: _T.overline.copyWith(color: Zal.sage)),
              const SizedBox(height: 5),
              Text(title, style: _T.section),
            ])),
        if (trailing != null) Text(trailing, style: _T.caption),
      ]);

  Widget _buildMainStats(
      ProgramSession session, int completed, int total, int duration) {
    final dominant = _dominantMetric();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionHeading('РЕЗУЛЬТАТ', 'Главные цифры'),
      const SizedBox(height: 17),
      Container(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        decoration: BoxDecoration(
            color: Zal.paper,
            borderRadius: BorderRadius.circular(25),
            boxShadow: [
              BoxShadow(
                  color: Zal.ink.withOpacity(.035),
                  blurRadius: 22,
                  offset: const Offset(0, 8))
            ]),
        child: Column(children: [
          Row(children: [
            _mainStat('$duration', 'ДНЕЙ', Zal.blue,
                Icons.calendar_today_rounded),
            _verticalRule(),
            _mainStat('${session.totalWorkoutsCompleted}', 'ТРЕНИРОВОК',
                Zal.peach, Icons.fitness_center_rounded),
            _verticalRule(),
            _mainStat(dominant.value, dominant.label, dominant.color,
                _metricIcon(dominant.label)),
          ]),
          if (_totalByMetric.isNotEmpty) ...[
            const SizedBox(height: 20),
            Divider(height: 1, color: Zal.line),
            const SizedBox(height: 15),
            _buildAllMetricsRow(),
          ],
          const SizedBox(height: 20),
          if (total > 0) ...[
            Row(children: [
              Text('ПРОГРАММА', style: _T.overline),
              const Spacer(),
              Text('$completed / $total дней',
                  style: _T.number.copyWith(fontSize: 13, color: Zal.forest)),
              const SizedBox(width: 8),
              Text('${(completed / total * 100).toInt()}%',
                  style: _T.number.copyWith(fontSize: 13, color: Zal.sage)),
            ]),
            const SizedBox(height: 10),
            ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                    value: (completed / total).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: Zal.sageSoft,
                    valueColor: AlwaysStoppedAnimation(Zal.sage))),
          ] else
            Align(
                alignment: Alignment.centerLeft,
                child: Text('Нет данных о выполнении', style: _T.body)),
        ]),
      ),
    ]);
  }

  IconData _metricIcon(String label) {
    if (label == 'КМ') return Icons.route_rounded;
    if (label == 'РАУНДЫ') return Icons.sports_mma_rounded;
    if (label == 'КГ') return Icons.fitness_center_rounded;
    return Icons.timer_outlined;
  }

  Widget _mainStat(String value, String label, Color color, IconData icon) =>
      Expanded(
          child: Column(children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(height: 9),
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: _T.number.copyWith(fontSize: 25, letterSpacing: -1))),
            const SizedBox(height: 4),
            Text(label,
                textAlign: TextAlign.center,
                style: _T.overline.copyWith(fontSize: 8, letterSpacing: .8)),
          ]));

  Widget _verticalRule() => Container(width: 1, height: 56, color: Zal.line);

  Widget _buildAllMetricsRow() {
    final m = _totalByMetric;
    final chips = <Widget>[];
    void add(String value, String label, Color color) {
      chips.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
            color: Zal.canvas, borderRadius: BorderRadius.circular(12)),
        child: RichText(
            text: TextSpan(children: [
              TextSpan(
                  text: '$value ',
                  style: _T.number.copyWith(fontSize: 13, color: color)),
              TextSpan(text: label, style: _T.overline.copyWith(fontSize: 8)),
            ])),
      ));
    }

    if ((m['kg'] ?? 0) > 0) {
      final v = m['kg']!;
      add(v >= 1000
          ? '${(v / 1000).toStringAsFixed(1)}k'
          : v.toStringAsFixed(0), 'КГ', Zal.sage);
    }
    if ((m['km'] ?? 0) > 0)
      add(m['km']!.toStringAsFixed(m['km']! >= 10 ? 1 : 2), 'КМ', Zal.blue);
    if ((m['rounds'] ?? 0) > 0)
      add(m['rounds']!.toStringAsFixed(0), 'РАУНДЫ', Zal.peach);
    if ((m['sec'] ?? 0) > 0) {
      final s = m['sec']!;
      add(s >= 3600
          ? '${(s / 3600).toStringAsFixed(1)}ч'
          : '${(s / 60).toStringAsFixed(0)}м', 'ВРЕМЯ', Zal.peach);
    }
    if ((m['punches'] ?? 0) > 0)
      add(m['punches']!.toStringAsFixed(0), 'УДАРЫ', Zal.rose);
    if ((m['kcal'] ?? 0) > 0)
      add(m['kcal']!.toStringAsFixed(0), 'ККАЛ', Zal.peach);
    if ((m['reps'] ?? 0) > 0 && (m['kg'] ?? 0) == 0)
      add(m['reps']!.toStringAsFixed(0), 'ПОВТ.', Zal.yellow);
    return Wrap(spacing: 7, runSpacing: 7, children: chips);
  }

  Widget _buildCompletionChart(int completed, int skipped, int total) {
    final rest = max(0, total - completed - skipped);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionHeading('РИТМ', 'Как распределились дни'),
      const SizedBox(height: 17),
      Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
            color: Zal.paper, borderRadius: BorderRadius.circular(25)),
        child: Row(children: [
          SizedBox(
              width: 116,
              height: 116,
              child: CustomPaint(
                painter: _DonutChartPainter(segments: [
                  _ChartSegment(completed.toDouble(), Zal.sage),
                  _ChartSegment(skipped.toDouble(), Zal.rose),
                  _ChartSegment(rest.toDouble(), Zal.line),
                ]),
                child: Center(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$completed',
                              style:
                              _T.number.copyWith(fontSize: 31, letterSpacing: -1)),
                          Text('ВЫПОЛНЕНО',
                              style: _T.overline.copyWith(fontSize: 7)),
                        ])),
              )),
          const SizedBox(width: 22),
          Expanded(
              child: Column(children: [
                _legendRow(Zal.sage, 'Выполнено', completed, total),
                const SizedBox(height: 15),
                _legendRow(Zal.rose, 'Пропущено', skipped, total),
                const SizedBox(height: 15),
                _legendRow(Zal.muted, 'Остальные дни', rest, total),
              ])),
        ]),
      ),
    ]);
  }

  Widget _legendRow(Color color, String label, int value, int total) {
    final ratio = total > 0 ? (value / total).clamp(0.0, 1.0) : 0.0;
    return Column(children: [
      Row(children: [
        Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Expanded(
            child: Text(label,
                style: _T.body.copyWith(fontSize: 11, color: Zal.ink))),
        Text('$value', style: _T.number.copyWith(fontSize: 13)),
        const SizedBox(width: 5),
        Text('${(ratio * 100).toInt()}%',
            style: _T.caption.copyWith(fontSize: 9)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
              value: ratio,
              minHeight: 4,
              backgroundColor: color.withOpacity(.12),
              valueColor: AlwaysStoppedAnimation(color))),
    ]);
  }

  Widget _buildExerciseProgress() {
    final provider = context.read<FitnessProvider>();
    final raw =
        widget.session.summaryData['exerciseStats'] as Map<String, dynamic>? ??
            {};
    final items = <_ExerciseProgressItem>[];
    for (final entry in raw.entries) {
      final id = entry.key;
      final exercise = provider.exercises.firstWhere((e) => e.id == id,
          orElse: () => Exercise(id: id, name: 'Упражнение'));
      final records = provider.getExerciseProgress(id);
      if (records.isEmpty) continue;
      final format = _formatFor(exercise);
      final stat = _extractChangeFromRecords(format, records);
      if (stat == null) continue;
      items.add(_ExerciseProgressItem(
          exercise: exercise,
          format: format,
          stat: stat,
          workoutsCount: records.length));
    }
    if (items.isEmpty) return const SizedBox.shrink();
    items.sort((a, b) =>
        (b.stat.percentChange ?? 0).compareTo(a.stat.percentChange ?? 0));
    final top = items.take(5).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionHeading('АДАПТАЦИЯ', 'Прогресс в упражнениях',
          trailing: 'ТОП-${top.length}'),
      const SizedBox(height: 8),
      Text('Сравнение первого и последнего зафиксированного результата',
          style: _T.caption),
      const SizedBox(height: 15),
      ...top.asMap().entries
          .map((e) => _buildExerciseProgressCard(e.value, e.key + 1)),
    ]);
  }

  _ExerciseChange? _extractChangeFromRecords(
      ExerciseFormat format, List<ProgressRecord> records) {
    if (records.length < 2) return null;
    final first = records.first, last = records.last;
    switch (format) {
      case ExerciseFormat.setsReps:
        final a = first.bestWeight,
            b = last.bestWeight,
            delta = last.bestWeight - first.bestWeight;
        return _ExerciseChange(
            fromValue: '${a.toStringAsFixed(0)} × ${first.bestReps}',
            toValue: '${b.toStringAsFixed(0)} × ${last.bestReps}',
            deltaLabel: '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} кг',
            percentChange: a > 0 ? delta / a * 100 : null,
            isPositive: delta >= 0,
            unit: 'кг');
      case ExerciseFormat.continuous:
      case ExerciseFormat.intervals:
        final a = first.bestDistance ?? 0, b = last.bestDistance ?? 0;
        if (a == 0 && b == 0) return null;
        final delta = b - a;
        return _ExerciseChange(
            fromValue: a > 0 ? _fmtDistance(a) : '—',
            toValue: b > 0 ? _fmtDistance(b) : '—',
            deltaLabel:
            '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(2)} км',
            percentChange: a > 0 ? delta / a * 100 : null,
            isPositive: delta >= 0,
            unit: 'км');
      case ExerciseFormat.rounds:
        final a = (first.bestRounds ?? 0).toDouble(),
            b = (last.bestRounds ?? 0).toDouble(),
            delta = b - a;
        return _ExerciseChange(
            fromValue: a > 0 ? '${a.toInt()} р.' : '—',
            toValue: b > 0 ? '${b.toInt()} р.' : '—',
            deltaLabel: '${delta >= 0 ? '+' : ''}${delta.toInt()} р.',
            percentChange: a > 0 ? delta / a * 100 : null,
            isPositive: delta >= 0,
            unit: 'раунд');
      case ExerciseFormat.hold:
        final a = (first.bestHoldSeconds ?? 0).toDouble(),
            b = (last.bestHoldSeconds ?? 0).toDouble(),
            delta = b - a;
        return _ExerciseChange(
            fromValue: a > 0 ? _fmtSec(a.toInt()) : '—',
            toValue: b > 0 ? _fmtSec(b.toInt()) : '—',
            deltaLabel:
            '${delta >= 0 ? '+' : ''}${_fmtSec(delta.abs().toInt())}',
            percentChange: a > 0 ? delta / a * 100 : null,
            isPositive: delta >= 0,
            unit: 'сек');
      case ExerciseFormat.timedSets:
      case ExerciseFormat.freeform:
        final a = (first.bestDuration ?? 0).toDouble(),
            b = (last.bestDuration ?? 0).toDouble(),
            delta = b - a;
        return _ExerciseChange(
            fromValue: a > 0 ? _fmtSec(a.toInt()) : '—',
            toValue: b > 0 ? _fmtSec(b.toInt()) : '—',
            deltaLabel:
            '${delta >= 0 ? '+' : ''}${_fmtSec(delta.abs().toInt())}',
            percentChange: a > 0 ? delta / a * 100 : null,
            isPositive: delta >= 0,
            unit: 'сек');
    }
  }

  String _fmtDistance(double km) =>
      km >= 10 ? '${km.toStringAsFixed(1)} км' : '${km.toStringAsFixed(2)} км';

  Widget _buildExerciseProgressCard(_ExerciseProgressItem item, int rank) {
    final stat = item.stat;
    final positive = stat.isPositive;
    final accent = positive ? Zal.sage : Zal.rose;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 14),
      decoration: BoxDecoration(
          color: Zal.paper, borderRadius: BorderRadius.circular(21)),
      child: Column(children: [
        Row(children: [
          Text(rank.toString().padLeft(2, '0'),
              style: _T.number.copyWith(fontSize: 12, color: Zal.sage)),
          const SizedBox(width: 11),
          Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                  color: Zal.sageSoft, borderRadius: BorderRadius.circular(13)),
              alignment: Alignment.center,
              child: Text(item.exercise.exerciseType.emoji,
                  style: const TextStyle(fontSize: 19))),
          const SizedBox(width: 11),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _T.headline),
                    const SizedBox(height: 3),
                    Text('${item.format.shortName}  ·  ${item.workoutsCount} записей',
                        style: _T.caption),
                  ])),
          if (stat.percentChange != null)
            Text(
                '${stat.percentChange! >= 0 ? '+' : ''}${stat.percentChange!.toStringAsFixed(0)}%',
                style: _T.number.copyWith(fontSize: 15, color: accent)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _valueColumn('БЫЛО', stat.fromValue)),
          Container(width: 1, height: 34, color: Zal.line),
          Expanded(
              child:
              _valueColumn('СТАЛО', stat.toValue, valueColor: accent)),
          const SizedBox(width: 8),
          Icon(Icons.trending_up_rounded, size: 17, color: accent),
          Text(stat.deltaLabel,
              style: _T.number.copyWith(fontSize: 12, color: accent)),
        ]),
      ]),
    );
  }

  Widget _valueColumn(String label, String value, {Color? valueColor}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: _T.overline.copyWith(fontSize: 8)),
        const SizedBox(height: 3),
        Text(value,
            style: _T.number
                .copyWith(fontSize: 14, color: valueColor ?? Zal.ink)),
      ]);

  Widget _buildPerformanceHighlights(ProgramSession session) {
    final achievements = <_Achievement>[];
    final m = _totalByMetric;
    final kg = m['kg'] ?? 0,
        km = m['km'] ?? 0,
        rounds = m['rounds'] ?? 0,
        sec = m['sec'] ?? 0;
    if (session.longestStreak >= 3)
      achievements.add(_Achievement('🔥', 'Серия ${session.longestStreak} дней',
          'Максимальная серия без пропусков', Zal.peach));
    if (kg >= 10000)
      achievements.add(_Achievement('💪', '10 000+ КГ',
          'Общий тоннаж превысил 10 тонн', Zal.sage));
    if (kg >= 50000)
      achievements.add(_Achievement('🏋️', '50 000+ КГ',
          'Полсотни тонн за программу', Zal.blue));
    if (km >= 10)
      achievements.add(_Achievement(
          '🏃', '10+ КМ', 'Первые 10 километров пройдены', Zal.blue));
    if (km >= 50)
      achievements.add(
          _Achievement('🌍', '50+ КМ', 'Полсотни километров', Zal.sage));
    if (rounds >= 50)
      achievements.add(_Achievement('🥊', '50+ РАУНДОВ',
          'Пятьдесят раундов на ринге', Zal.yellow));
    if (rounds >= 100)
      achievements.add(_Achievement('🏆', '100+ РАУНДОВ',
          'Сотня раундов — серьёзный объём', Zal.peach));
    if (sec >= 1800)
      achievements.add(_Achievement('🧘', '30+ МИНУТ СТАТИКИ',
          'Полчаса в статических позах', Zal.sage));
    if (sec >= 3600)
      achievements.add(_Achievement('⏱️', '1+ ЧАС ВРЕМЕНИ',
          'Более часа под нагрузкой', Zal.blue));
    if (session.averageRpe >= 7)
      achievements.add(_Achievement('⚡', 'Интенсивная работа',
          'Средний RPE: ${session.averageRpe.toStringAsFixed(1)}', Zal.yellow));
    if (session.totalWorkoutsSkipped == 0 &&
        session.totalWorkoutsCompleted > 0)
      achievements.add(_Achievement('🎯', 'Без пропусков',
          'Ни одной пропущенной тренировки', Zal.sage));
    if (session.durationDays <= 30 && session.totalWorkoutsCompleted >= 15)
      achievements.add(_Achievement(
          '⚡',
          'Плотный график',
          '${session.totalWorkoutsCompleted} тренировок за ${session.durationDays} дней',
          Zal.peach));
    if (achievements.isEmpty)
      achievements.add(_Achievement('✨', 'Программа пройдена',
          'Вы успешно завершили программу', Zal.sage));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _sectionHeading('МАЛЕНЬКИЕ ПОБЕДЫ', 'Что удалось'),
      const SizedBox(height: 15),
      Container(
        padding: const EdgeInsets.fromLTRB(17, 7, 17, 5),
        decoration: BoxDecoration(
            color: Zal.paper, borderRadius: BorderRadius.circular(24)),
        child: Column(
            children: achievements.asMap().entries.map((entry) {
              final a = entry.value;
              return Column(children: [
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(children: [
                      Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                              color: a.color.withOpacity(.12),
                              shape: BoxShape.circle),
                          alignment: Alignment.center,
                          child: Text(a.emoji,
                              style: const TextStyle(fontSize: 21))),
                      const SizedBox(width: 13),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.title, style: _T.headline),
                                const SizedBox(height: 3),
                                Text(a.subtitle, style: _T.caption),
                              ])),
                      Icon(Icons.check_circle_rounded, color: a.color, size: 19),
                    ])),
                if (entry.key != achievements.length - 1)
                  Divider(height: 1, indent: 55, color: Zal.line),
              ]);
            }).toList()),
      ),
    ]);
  }

  Widget _buildDailyTimeline(ProgramSession session) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionHeading('ПО ДНЯМ', 'Календарь программы',
            trailing: '${session.daySessions.length} ДНЕЙ'),
        const SizedBox(height: 15),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
              color: Zal.paper, borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 13, runSpacing: 8, children: [
              _calendarLegend(Zal.sage, 'Выполнено'),
              _calendarLegend(Zal.rose, 'Пропущено'),
              _calendarLegend(Zal.peach, 'Текущий'),
              _calendarLegend(Zal.line, 'Без отметки'),
            ]),
            const SizedBox(height: 17),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  crossAxisSpacing: 7,
                  mainAxisSpacing: 7,
                  childAspectRatio: 1),
              itemCount: session.daySessions.length,
              itemBuilder: (context, index) {
                final day = session.daySessions[index];
                late Color color;
                late String mark;
                switch (day.status) {
                  case DaySessionStatus.completed:
                    color = Zal.sage;
                    mark = '✓';
                    break;
                  case DaySessionStatus.skipped:
                    color = Zal.rose;
                    mark = '×';
                    break;
                  case DaySessionStatus.current:
                    color = Zal.peach;
                    mark = '•';
                    break;
                  default:
                    color = Zal.line;
                    mark = '';
                }
                final active = day.status != DaySessionStatus.pending;
                return Container(
                  decoration: BoxDecoration(
                      color: active ? color.withOpacity(.13) : Zal.canvas,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                          color: active ? color.withOpacity(.42) : Zal.line)),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(mark,
                            style: TextStyle(
                                fontSize: 14,
                                height: 1,
                                fontWeight: FontWeight.w900,
                                color: active ? color : Zal.muted)),
                        const SizedBox(height: 3),
                        Text('${index + 1}',
                            style: _T.number.copyWith(fontSize: 10)),
                      ]),
                );
              },
            ),
          ]),
        ),
      ]);

  Widget _calendarLegend(Color color, String label) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(label, style: _T.caption.copyWith(fontSize: 9)),
      ]);

  Widget _buildActionButtons(ProgramSession session) => Column(children: [
    SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton.icon(
          onPressed: () => _shareResult(session),
          icon: const Icon(Icons.ios_share_rounded, size: 18),
          label: Text('ПОДЕЛИТЬСЯ РЕЗУЛЬТАТОМ',
              style: _T.headline
                  .copyWith(color: Colors.white, fontSize: 12, letterSpacing: .5)),
          style: ElevatedButton.styleFrom(
              backgroundColor: Zal.forest,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18))),
        )),
    const SizedBox(height: 11),
    SizedBox(
        width: double.infinity,
        height: 54,
        child: OutlinedButton.icon(
          onPressed: () {
            HapticFeedback.mediumImpact();
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          icon: const Icon(Icons.add_rounded, size: 19),
          label: Text('НОВАЯ ПРОГРАММА',
              style: _T.headline.copyWith(fontSize: 12, letterSpacing: .5)),
          style: OutlinedButton.styleFrom(
              foregroundColor: Zal.ink,
              side: BorderSide(color: Zal.line, width: 1.2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18))),
        )),
    const SizedBox(height: 17),
    TextButton.icon(
      onPressed: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).popUntil((route) => route.isFirst);
      },
      icon: const Icon(Icons.home_outlined, size: 17),
      label: Text('НА ГЛАВНУЮ',
          style: _T.overline.copyWith(letterSpacing: 1.1)),
      style: TextButton.styleFrom(foregroundColor: Zal.muted),
    ),
  ]);

  void _shareResult(ProgramSession session) {
    final program = widget.program;
    final m = _totalByMetric;
    final kg = m['kg'] ?? 0,
        km = m['km'] ?? 0,
        rounds = m['rounds'] ?? 0,
        sec = m['sec'] ?? 0;
    final metricLines = <String>[];
    if (kg > 0) metricLines.add('🏋️ Тоннаж: ${(kg / 1000).toStringAsFixed(1)}k кг');
    if (km > 0) metricLines.add('📏 Дистанция: ${km.toStringAsFixed(1)} км');
    if (rounds > 0) metricLines.add('🥊 Раундов: ${rounds.toStringAsFixed(0)}');
    if (sec > 0) {
      final hh = (sec / 3600).floor();
      final mm = ((sec % 3600) / 60).round();
      metricLines.add('⏱️ Время: ${hh > 0 ? '${hh}ч ' : ''}${mm}м');
    }
    final text = [
      '🏆 Я завершил программу "${program.name}"!',
      '',
      '📅 Длительность: ${session.durationDays} дней',
      '🏋️ Тренировок: ${session.totalWorkoutsCompleted}',
      ...metricLines,
      '🔥 Макс. серия: ${session.longestStreak} дней',
      '📊 Средний RPE: ${session.averageRpe.toStringAsFixed(1)}',
      '',
      '💪 Присоединяйся к тренировкам!',
    ].join('\n');
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(Icons.check_circle_rounded, color: Zal.forest, size: 20),
        const SizedBox(width: 10),
        Expanded(
            child: Text('Результат скопирован!',
                style: GoogleFonts.inter(
                    color: Zal.forest, fontWeight: FontWeight.w600))),
      ]),
      backgroundColor: Zal.sage,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      duration: const Duration(seconds: 2),
    ));
    HapticFeedback.mediumImpact();
  }

  String _formatDate(DateTime date) {
    const months = [
      'янв',
      'фев',
      'мар',
      'апр',
      'май',
      'июн',
      'июл',
      'авг',
      'сен',
      'окт',
      'ноя',
      'дек'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _getWorkoutsWord(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'тренировка';
    if ([2, 3, 4].contains(count % 10) && ![12, 13, 14].contains(count % 100))
      return 'тренировки';
    return 'тренировок';
  }
}

class _ExerciseProgressItem {
  final Exercise exercise;
  final ExerciseFormat format;
  final _ExerciseChange stat;
  final int workoutsCount;
  _ExerciseProgressItem(
      {required this.exercise,
        required this.format,
        required this.stat,
        required this.workoutsCount});
}

class _ExerciseChange {
  final String fromValue, toValue, deltaLabel;
  final double? percentChange;
  final bool isPositive;
  final String unit;
  _ExerciseChange(
      {required this.fromValue,
        required this.toValue,
        required this.deltaLabel,
        required this.percentChange,
        required this.isPositive,
        required this.unit});
}

class _ChartSegment {
  final double value;
  final Color color;
  _ChartSegment(this.value, this.color);
}

class _DonutChartPainter extends CustomPainter {
  final List<_ChartSegment> segments;
  _DonutChartPainter({required this.segments});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2;
    final stroke = radius * .19;
    final total = segments.fold<double>(0, (sum, s) => sum + max(0, s.value));
    if (total <= 0) {
      final p = Paint()
        ..color = Zal.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke;
      canvas.drawCircle(center, radius - stroke / 2, p);
      return;
    }
    var start = -pi / 2;
    for (final segment in segments) {
      if (segment.value <= 0) continue;
      final sweep = segment.value / total * 2 * pi;
      final p = Paint()
        ..color = segment.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius - stroke / 2),
          start,
          sweep,
          false,
          p);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) => true;
}

class _Achievement {
  final String emoji, title, subtitle;
  final Color color;
  _Achievement(this.emoji, this.title, this.subtitle, this.color);
}
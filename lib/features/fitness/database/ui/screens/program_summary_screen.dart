// features/fitness/database/ui/screens/program_summary_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки, editorial-заголовки.
// ═══════════════════════════════════════════════════════════════════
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

// ═══════════════════════════════════════════════════════════════════
//  DESIGN SYSTEM — эталон HomeScreen / FitnessDashboard
// ═══════════════════════════════════════════════════════════════════
class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const line = Color(0xFF27312B);
  static const forest = Color(0xFF17211A);
  static const forest2 = Color(0xFF202B22);
  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);
  static const rose = Color(0xFFFF8F9B);
  static const roseSoft = Color(0xFF24191D);
  static const sage = Color(0xFF8CD9B4);
  static const sageSoft = Color(0xFF17231D);
  static const peach = Color(0xFFFFB17A);
  static const peachSoft = Color(0xFF251D17);
  static const blue = Color(0xFF8EB8FF);
  static const yellow = Color(0xFFF0D477);
  static const dark = Color(0xFF202923);
}

class _T {
  static TextStyle title1 = GoogleFonts.manrope(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      color: _Zal.ink);
  static TextStyle title2 = GoogleFonts.manrope(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
      color: _Zal.ink);
  static TextStyle headline = GoogleFonts.manrope(
      fontSize: 16, fontWeight: FontWeight.w800, color: _Zal.ink);
  static TextStyle body = GoogleFonts.inter(
      fontSize: 14, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle caption = GoogleFonts.inter(
      fontSize: 12, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle overline = GoogleFonts.inter(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.4,
      color: _Zal.muted);
  static TextStyle number = GoogleFonts.manrope(
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()]);
}

// ═══════════════════════════════════════════════════════════════════
//  SCREEN
// ═══════════════════════════════════════════════════════════════════
class ProgramSummaryScreen extends StatefulWidget {
  final ProgramSession session;
  final WorkoutProgram program;
  final bool isDark;

  const ProgramSummaryScreen({
    super.key,
    required this.session,
    required this.program,
    this.isDark = true,
  });

  @override
  State<ProgramSummaryScreen> createState() => _ProgramSummaryScreenState();
}

class _ProgramSummaryScreenState extends State<ProgramSummaryScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _heroController;

  @override
  void initState() {
    super.initState();
    _heroController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _heroController.dispose();
    super.dispose();
  }

  // ══════════════════════════════════════════════════════════
  // HELPERS
  // ══════════════════════════════════════════════════════════

  Map<String, double> get _totalByMetric {
    final fromSession = widget.session.totalByMetricCompleted;
    if (fromSession.isNotEmpty) return fromSession;
    if (widget.session.totalVolumeCompleted > 0) {
      return {'kg': widget.session.totalVolumeCompleted};
    }
    return {};
  }

  ({String label, String value, Color color}) _dominantMetric() {
    final m = _totalByMetric;
    final km = m['km'] ?? 0;
    final rounds = m['rounds'] ?? 0;
    final kg = m['kg'] ?? 0;
    final sec = m['sec'] ?? 0;

    if (km > 0) {
      return (
      label: 'КМ',
      value: km.toStringAsFixed(km >= 10 ? 1 : 2),
      color: _Zal.blue,
      );
    }
    if (rounds > 0) {
      return (
      label: 'РАУНД',
      value: rounds.toStringAsFixed(0),
      color: _Zal.peach,
      );
    }
    if (kg > 0) {
      return (
      label: 'КГ',
      value: kg >= 1000
          ? '${(kg / 1000).toStringAsFixed(1)}k'
          : kg.toStringAsFixed(0),
      color: _Zal.limeDark,
      );
    }
    if (sec > 0) {
      if (sec >= 3600) {
        return (
        label: 'ЧАС',
        value: (sec / 3600).toStringAsFixed(1),
        color: _Zal.sage,
        );
      }
      return (
      label: 'МИН',
      value: (sec / 60).toStringAsFixed(0),
      color: _Zal.sage,
      );
    }
    return (label: '—', value: '0', color: _Zal.muted);
  }

  ExerciseFormat _formatFor(Exercise ex) => ex.resolveFormat();

  String _fmtSec(int sec) {
    if (sec <= 0) return '0с';
    if (sec < 60) return '${sec}с';
    final m = sec ~/ 60;
    final s = sec % 60;
    return s > 0 ? '${m}м ${s}с' : '${m}м';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final session = widget.session;
    final program = widget.program;
    final summary = session.summaryData;

    final completedDays = (summary['completedDays'] as num?)?.toInt() ??
        session.daySessions
            .where((d) => d.status == DaySessionStatus.completed)
            .length;
    final skippedDays = (summary['skippedDays'] as num?)?.toInt() ??
        session.daySessions
            .where((d) => d.status == DaySessionStatus.skipped)
            .length;
    final totalDays =
        (summary['totalDays'] as num?)?.toInt() ?? program.days.length;
    final durationDays =
        (summary['durationDays'] as num?)?.toInt() ?? session.durationDays;

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildHero(isDark, program, session, durationDays),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildMainStats(
                    isDark, session, completedDays, totalDays, durationDays),
                const SizedBox(height: 16),
                _buildCompletionChart(
                    isDark, completedDays, skippedDays, totalDays),
                const SizedBox(height: 16),
                _buildExerciseProgress(isDark),
                const SizedBox(height: 16),
                _buildPerformanceHighlights(isDark, session),
                const SizedBox(height: 16),
                _buildDailyTimeline(isDark, session, program),
                const SizedBox(height: 32),
                _buildActionButtons(isDark, session),
                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // HERO
  // =====================================================================

  Widget _buildHero(
      bool isDark,
      WorkoutProgram program,
      ProgramSession session,
      int durationDays,
      ) {
    return SliverToBoxAdapter(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_Zal.forest, _Zal.canvas, _Zal.dark],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -100,
              right: -100,
              child: IgnorePointer(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      _Zal.limeDark.withOpacity(0.15),
                      Colors.transparent
                    ]),
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -50,
              left: -50,
              child: IgnorePointer(
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      _Zal.yellow.withOpacity(0.08),
                      Colors.transparent
                    ]),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: _Zal.paper,
                              shape: BoxShape.circle,
                              border: Border.all(color: _Zal.line),
                            ),
                            child: const Icon(Icons.close_rounded,
                                color: _Zal.ink, size: 20),
                          ),
                        ),
                        const Spacer(),
                        Text('ИТОГИ',
                            style: _T.overline.copyWith(color: _Zal.limeDark)),
                        const Spacer(),
                        const SizedBox(width: 40),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  AnimatedBuilder(
                    animation: _heroController,
                    builder: (ctx, child) {
                      final scale = Curves.elasticOut.transform(
                        _heroController.value.clamp(0.0, 1.0),
                      );
                      return Transform.scale(
                        scale: 0.5 + scale * 0.5,
                        child: child,
                      );
                    },
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _Zal.paper,
                        border: Border.all(
                            color: _Zal.limeDark.withOpacity(0.4), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: _Zal.limeDark.withOpacity(0.2),
                            blurRadius: 40,
                            spreadRadius: -10,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text('🏆', style: TextStyle(fontSize: 56)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('ПРОГРАММА ЗАВЕРШЕНА',
                      style: _T.overline.copyWith(color: _Zal.limeDark)),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      program.name,
                      textAlign: TextAlign.center,
                      style: _T.title1.copyWith(fontSize: 28, color: _Zal.ink),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_formatDate(session.startDate)} — ${_formatDate(session.endDate ?? DateTime.now())}',
                    style: _T.caption.copyWith(color: _Zal.muted),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _Zal.limeDark.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                      border:
                      Border.all(color: _Zal.limeDark.withOpacity(0.3)),
                    ),
                    child: Text(
                      _getDifficultyLabel(session.difficulty).toUpperCase(),
                      style: _T.overline.copyWith(color: _Zal.limeDark, fontSize: 9),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getDifficultyLabel(ProgramDifficulty d) {
    switch (d) {
      case ProgramDifficulty.flexible:
        return '🟢 Гибкий';
      case ProgramDifficulty.standard:
        return '🟡 Стандарт';
      case ProgramDifficulty.hardcore:
        return '🔴 Хардкор';
    }
  }

  // =====================================================================
  // MAIN STATS
  // =====================================================================

  Widget _buildMainStats(
      bool isDark,
      ProgramSession session,
      int completed,
      int total,
      int duration,
      ) {
    final dominant = _dominantMetric();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBadge(Icons.emoji_events_rounded, _Zal.yellow),
              const SizedBox(width: 12),
              Text('ОСНОВНЫЕ ПОКАЗАТЕЛИ', style: _T.overline),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _buildMainStat('📅', '$duration', 'ДНЕЙ', _Zal.blue),
              _mainDivider(),
              _buildMainStat(
                  '🏋️', '${session.totalWorkoutsCompleted}', 'ТРЕН.', _Zal.peach),
              _mainDivider(),
              _buildMainStat(
                dominant.label == 'КМ'
                    ? '📏'
                    : dominant.label == 'РАУНД'
                    ? '🥊'
                    : dominant.label == 'КГ'
                    ? '⚡'
                    : '⏱️',
                dominant.value,
                dominant.label,
                dominant.color,
              ),
            ],
          ),
          if (_totalByMetric.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(height: 1, color: _Zal.line),
            const SizedBox(height: 20),
            _buildAllMetricsRow(isDark),
          ],
          const SizedBox(height: 24),
          if (total > 0)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _Zal.forest2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _Zal.line),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.flag_rounded,
                          size: 16, color: _Zal.limeDark),
                      const SizedBox(width: 8),
                      Text('ВЫПОЛНЕНО $completed ИЗ $total',
                          style: _T.overline.copyWith(
                              color: _Zal.muted, fontSize: 9)),
                      const Spacer(),
                      Text('${((completed / total) * 100).toInt()}%',
                          style: _T.number.copyWith(
                              fontSize: 18, color: _Zal.limeDark)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: total > 0
                          ? (completed / total).clamp(0.0, 1.0)
                          : 0.0,
                      backgroundColor: _Zal.line,
                      valueColor: const AlwaysStoppedAnimation(_Zal.limeDark),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _Zal.forest2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _Zal.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline_rounded,
                      color: _Zal.muted, size: 18),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Нет данных о выполнении',
                      style: _T.body.copyWith(color: _Zal.muted),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _iconBadge(IconData icon, Color color) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  Widget _buildAllMetricsRow(bool isDark) {
    final m = _totalByMetric;
    final chips = <Widget>[];

    void addChip(String emoji, String value, String label, Color color) {
      chips.add(Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 6),
            Text(value,
                style: _T.number.copyWith(fontSize: 14, color: color)),
            const SizedBox(width: 4),
            Text(label,
                style: _T.overline.copyWith(fontSize: 8, color: _Zal.muted)),
          ],
        ),
      ));
    }

    if ((m['kg'] ?? 0) > 0) {
      final kg = m['kg']!;
      addChip(
        '🏋️',
        kg >= 1000
            ? '${(kg / 1000).toStringAsFixed(1)}k'
            : kg.toStringAsFixed(0),
        'КГ',
        _Zal.limeDark,
      );
    }
    if ((m['km'] ?? 0) > 0) {
      final km = m['km']!;
      addChip('📏', km.toStringAsFixed(km >= 10 ? 1 : 2), 'КМ', _Zal.blue);
    }
    if ((m['rounds'] ?? 0) > 0) {
      addChip('🥊', m['rounds']!.toStringAsFixed(0), 'РАУНД', _Zal.peach);
    }
    if ((m['sec'] ?? 0) > 0) {
      final sec = m['sec']!;
      final label = sec >= 3600
          ? '${(sec / 3600).toStringAsFixed(1)}ч'
          : '${(sec / 60).toStringAsFixed(0)}м';
      addChip('⏱️', label, 'ВРЕМЯ', _Zal.sage);
    }
    if ((m['punches'] ?? 0) > 0) {
      addChip('👊', m['punches']!.toStringAsFixed(0), 'УДАР', _Zal.rose);
    }
    if ((m['kcal'] ?? 0) > 0) {
      addChip('🔥', m['kcal']!.toStringAsFixed(0), 'ККАЛ', _Zal.peach);
    }
    if ((m['reps'] ?? 0) > 0 && (m['kg'] ?? 0) == 0) {
      addChip('🔢', m['reps']!.toStringAsFixed(0), 'ПОВТ', _Zal.yellow);
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.start,
      children: chips,
    );
  }

  Widget _mainDivider() {
    return Container(
      width: 1,
      height: 40,
      color: _Zal.line,
    );
  }

  Widget _buildMainStat(
      String emoji,
      String value,
      String label,
      Color color,
      ) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withOpacity(0.25)),
            ),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: _T.number.copyWith(
              fontSize: 22,
              color: _Zal.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: _T.overline.copyWith(
              fontSize: 9,
              color: _Zal.muted,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // COMPLETION CHART
  // =====================================================================

  Widget _buildCompletionChart(
      bool isDark,
      int completed,
      int skipped,
      int total,
      ) {
    final rest = total - completed - skipped;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBadge(Icons.pie_chart_rounded, _Zal.blue),
              const SizedBox(width: 12),
              Text('РАСПРЕДЕЛЕНИЕ ДНЕЙ', style: _T.overline),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CustomPaint(
                  painter: _DonutChartPainter(
                    segments: [
                      _ChartSegment(completed.toDouble(), _Zal.limeDark),
                      _ChartSegment(skipped.toDouble(), _Zal.rose),
                      _ChartSegment(
                        rest.toDouble().clamp(0, double.infinity),
                        _Zal.line,
                      ),
                    ],
                    isDark: isDark,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$completed',
                            style: _T.number.copyWith(
                                fontSize: 32, color: _Zal.ink)),
                        Text('ДНЕЙ',
                            style: _T.overline.copyWith(
                                fontSize: 8, color: _Zal.muted)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLegendRow(
                        _Zal.limeDark, 'Выполнено', '$completed', total),
                    const SizedBox(height: 12),
                    _buildLegendRow(_Zal.rose, 'Пропущено', '$skipped', total),
                    const SizedBox(height: 12),
                    _buildLegendRow(_Zal.muted, 'Отдых', '$rest', total),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendRow(
      Color color,
      String label,
      String value,
      int total,
      ) {
    final intVal = int.tryParse(value) ?? 0;
    final percent = total > 0 ? (intVal / total * 100).toInt() : 0;
    final progressValue = total > 0 ? (intVal / total).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: _T.caption.copyWith(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              value,
              style: _T.number.copyWith(
                fontSize: 14,
                color: _Zal.ink,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '($percent%)',
              style: _T.caption.copyWith(fontSize: 10, color: _Zal.muted),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: progressValue,
            backgroundColor: color.withOpacity(0.15),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 4,
          ),
        ),
      ],
    );
  }

  // =====================================================================
  // EXERCISE PROGRESS
  // =====================================================================

  Widget _buildExerciseProgress(bool isDark) {
    final provider = context.read<FitnessProvider>();
    final summary = widget.session.summaryData;
    final exerciseStats =
        (summary['exerciseStats'] as Map<String, dynamic>?) ?? {};

    final items = <_ExerciseProgressItem>[];

    for (final entry in exerciseStats.entries) {
      final exerciseId = entry.key;
      final exercise = provider.exercises.firstWhere(
            (e) => e.id == exerciseId,
        orElse: () => Exercise(id: exerciseId, name: 'Упражнение'),
      );
      final records = provider.getExerciseProgress(exerciseId);
      if (records.isEmpty) continue;

      final format = _formatFor(exercise);
      final stat = _extractChangeFromRecords(format, records);
      if (stat == null) continue;

      items.add(_ExerciseProgressItem(
        exercise: exercise,
        format: format,
        stat: stat,
        workoutsCount: records.length,
      ));
    }

    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    items.sort((a, b) {
      final pA = a.stat.percentChange ?? 0;
      final pB = b.stat.percentChange ?? 0;
      return pB.compareTo(pA);
    });

    final top = items.take(5).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBadge(Icons.trending_up_rounded, _Zal.limeDark),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ПРОГРЕСС ПО УПРАЖНЕНИЯМ', style: _T.overline),
                    const SizedBox(height: 2),
                    Text(
                      'Топ-${top.length} по росту',
                      style: _T.caption.copyWith(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...top.map((item) => _buildExerciseProgressCard(isDark, item)),
        ],
      ),
    );
  }

  _ExerciseChange? _extractChangeFromRecords(
      ExerciseFormat format,
      List<ProgressRecord> records,
      ) {
    if (records.length < 2) return null;

    final first = records.first;
    final last = records.last;

    switch (format) {
      case ExerciseFormat.setsReps:
        final firstW = first.bestWeight;
        final lastW = last.bestWeight;
        final firstReps = first.bestReps;
        final lastReps = last.bestReps;
        final delta = lastW - firstW;
        final pct = firstW > 0 ? (delta / firstW * 100) : null;
        return _ExerciseChange(
          fromValue: '${firstW.toStringAsFixed(0)} × $firstReps',
          toValue: '${lastW.toStringAsFixed(0)} × $lastReps',
          deltaLabel: '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} кг',
          percentChange: pct,
          isPositive: delta >= 0,
          unit: 'кг',
        );

      case ExerciseFormat.continuous:
      case ExerciseFormat.intervals:
        final firstD = first.bestDistance ?? 0;
        final lastD = last.bestDistance ?? 0;
        if (firstD == 0 && lastD == 0) return null;
        final delta = lastD - firstD;
        final pct = firstD > 0 ? (delta / firstD * 100) : null;
        return _ExerciseChange(
          fromValue: firstD > 0 ? _fmtDistance(firstD) : '—',
          toValue: lastD > 0 ? _fmtDistance(lastD) : '—',
          deltaLabel: '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(2)} км',
          percentChange: pct,
          isPositive: delta >= 0,
          unit: 'км',
        );

      case ExerciseFormat.rounds:
        final firstR = (first.bestRounds ?? 0).toDouble();
        final lastR = (last.bestRounds ?? 0).toDouble();
        final delta = lastR - firstR;
        final pct = firstR > 0 ? (delta / firstR * 100) : null;
        return _ExerciseChange(
          fromValue: firstR > 0 ? '${firstR.toInt()} р.' : '—',
          toValue: lastR > 0 ? '${lastR.toInt()} р.' : '—',
          deltaLabel: '${delta >= 0 ? '+' : ''}${delta.toInt()} р.',
          percentChange: pct,
          isPositive: delta >= 0,
          unit: 'раунд',
        );

      case ExerciseFormat.hold:
        final firstH = (first.bestHoldSeconds ?? 0).toDouble();
        final lastH = (last.bestHoldSeconds ?? 0).toDouble();
        final delta = lastH - firstH;
        final pct = firstH > 0 ? (delta / firstH * 100) : null;
        return _ExerciseChange(
          fromValue: firstH > 0 ? _fmtSec(firstH.toInt()) : '—',
          toValue: lastH > 0 ? _fmtSec(lastH.toInt()) : '—',
          deltaLabel: '${delta >= 0 ? '+' : ''}${_fmtSec(delta.abs().toInt())}',
          percentChange: pct,
          isPositive: delta >= 0,
          unit: 'сек',
        );

      case ExerciseFormat.timedSets:
      case ExerciseFormat.freeform:
        final firstD = (first.bestDuration ?? 0).toDouble();
        final lastD = (last.bestDuration ?? 0).toDouble();
        final delta = lastD - firstD;
        final pct = firstD > 0 ? (delta / firstD * 100) : null;
        return _ExerciseChange(
          fromValue: firstD > 0 ? _fmtSec(firstD.toInt()) : '—',
          toValue: lastD > 0 ? _fmtSec(lastD.toInt()) : '—',
          deltaLabel: '${delta >= 0 ? '+' : ''}${_fmtSec(delta.abs().toInt())}',
          percentChange: pct,
          isPositive: delta >= 0,
          unit: 'сек',
        );
    }
  }

  String _fmtDistance(double km) {
    if (km >= 10) return '${km.toStringAsFixed(1)} км';
    return '${km.toStringAsFixed(2)} км';
  }

  Widget _buildExerciseProgressCard(
      bool isDark, _ExerciseProgressItem item) {
    final stat = item.stat;
    final isPositive = stat.isPositive;
    final accent = _Zal.limeDark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Zal.forest2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withOpacity(0.25)),
                ),
                alignment: Alignment.center,
                child: Text(item.exercise.exerciseType.emoji,
                    style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.exercise.name,
                        style: _T.headline.copyWith(fontSize: 14),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Text('${item.format.shortName} · ${item.workoutsCount} трен.',
                        style: _T.caption.copyWith(fontSize: 10)),
                  ],
                ),
              ),
              if (stat.percentChange != null)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isPositive ? _Zal.limeDark : _Zal.rose)
                        .withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${stat.percentChange! >= 0 ? "+" : ""}${stat.percentChange!.toStringAsFixed(0)}%',
                    style: _T.number.copyWith(
                        fontSize: 12,
                        color: isPositive ? _Zal.limeDark : _Zal.rose),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _Zal.line),
            ),
            child: Row(
              children: [
                _buildChangeChip('БЫЛО', stat.fromValue, _Zal.muted),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded,
                    size: 14, color: _Zal.muted),
                const SizedBox(width: 8),
                _buildChangeChip(
                    'СТАЛО', stat.toValue, isPositive ? _Zal.limeDark : _Zal.rose),
                const Spacer(),
                Text(stat.deltaLabel,
                    style: _T.number.copyWith(
                        fontSize: 14,
                        color: isPositive ? _Zal.limeDark : _Zal.rose)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChangeChip(
      String label,
      String value,
      Color color,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(label,
                style: _T.overline.copyWith(
                    fontSize: 8, color: color, letterSpacing: 1.0)),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _T.number.copyWith(
                fontSize: 13,
                color: _Zal.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // PERFORMANCE HIGHLIGHTS
  // =====================================================================

  Widget _buildPerformanceHighlights(
      bool isDark,
      ProgramSession session,
      ) {
    final achievements = <_Achievement>[];
    final m = _totalByMetric;

    final kg = m['kg'] ?? 0;
    final km = m['km'] ?? 0;
    final rounds = m['rounds'] ?? 0;
    final sec = m['sec'] ?? 0;

    if (session.longestStreak >= 3) {
      achievements.add(_Achievement(
        emoji: '🔥',
        title: 'Серия ${session.longestStreak} дней',
        subtitle: 'Максимальная серия без пропусков',
        color: _Zal.peach,
      ));
    }
    if (kg >= 10000) {
      achievements.add(_Achievement(
        emoji: '💪',
        title: '10 000+ КГ',
        subtitle: 'Общий тоннаж превысил 10 тонн',
        color: _Zal.blue,
      ));
    }
    if (kg >= 50000) {
      achievements.add(_Achievement(
        emoji: '🏋️',
        title: '50 000+ КГ',
        subtitle: 'Полсотни тонн за программу',
        color: _Zal.rose,
      ));
    }
    if (km >= 10) {
      achievements.add(_Achievement(
        emoji: '🏃',
        title: '10+ КМ',
        subtitle: 'Первые 10 километров пройдены',
        color: _Zal.blue,
      ));
    }
    if (km >= 50) {
      achievements.add(_Achievement(
        emoji: '🌍',
        title: '50+ КМ',
        subtitle: 'Полсотни километров',
        color: _Zal.limeDark,
      ));
    }
    if (rounds >= 50) {
      achievements.add(_Achievement(
        emoji: '🥊',
        title: '50+ РАУНДОВ',
        subtitle: 'Пятьдесят раундов на ринге',
        color: _Zal.yellow,
      ));
    }
    if (rounds >= 100) {
      achievements.add(_Achievement(
        emoji: '🏆',
        title: '100+ РАУНДОВ',
        subtitle: 'Сотня раундов — серьёзный объём',
        color: _Zal.rose,
      ));
    }
    if (sec >= 1800) {
      achievements.add(_Achievement(
        emoji: '🧘',
        title: '30+ МИНУТ СТАТИКИ',
        subtitle: 'Полчаса в статических позах',
        color: _Zal.limeDark,
      ));
    }
    if (sec >= 3600) {
      achievements.add(_Achievement(
        emoji: '⏱️',
        title: '1+ ЧАС ВРЕМЕНИ',
        subtitle: 'Более часа под нагрузкой',
        color: _Zal.blue,
      ));
    }
    if (session.averageRpe >= 7) {
      achievements.add(_Achievement(
        emoji: '⚡',
        title: 'Интенсивная работа',
        subtitle: 'Средний RPE: ${session.averageRpe.toStringAsFixed(1)}',
        color: _Zal.yellow,
      ));
    }
    if (session.totalWorkoutsSkipped == 0 &&
        session.totalWorkoutsCompleted > 0) {
      achievements.add(_Achievement(
        emoji: '🎯',
        title: 'Без пропусков',
        subtitle: 'Ни одной пропущенной тренировки',
        color: _Zal.limeDark,
      ));
    }
    if (session.durationDays <= 30 &&
        session.totalWorkoutsCompleted >= 15) {
      achievements.add(_Achievement(
        emoji: '⚡',
        title: 'Плотный график',
        subtitle:
        '${session.totalWorkoutsCompleted} тренировок за ${session.durationDays} дней',
        color: _Zal.limeDark,
      ));
    }

    if (achievements.isEmpty) {
      achievements.add(_Achievement(
        emoji: '✨',
        title: 'Программа пройдена',
        subtitle: 'Вы успешно завершили программу',
        color: _Zal.limeDark,
      ));
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBadge(Icons.stars_rounded, _Zal.yellow),
              const SizedBox(width: 12),
              Text('ДОСТИЖЕНИЯ', style: _T.overline),
            ],
          ),
          const SizedBox(height: 20),
          ...achievements.map((a) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: a.color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: a.color.withOpacity(0.25),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: a.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: a.color.withOpacity(0.3)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    a.emoji,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.title,
                        style: _T.headline.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        a.subtitle,
                        style: _T.caption.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.verified_rounded,
                  color: a.color,
                  size: 22,
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  // =====================================================================
  // DAILY TIMELINE
  // =====================================================================

  Widget _buildDailyTimeline(
      bool isDark,
      ProgramSession session,
      WorkoutProgram program,
      ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBadge(Icons.calendar_month_rounded, _Zal.blue),
              const SizedBox(width: 12),
              Text('КАЛЕНДАРЬ ПРОГРАММЫ', style: _T.overline),
            ],
          ),
          const SizedBox(height: 20),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 1,
            ),
            itemCount: session.daySessions.length,
            itemBuilder: (ctx, index) {
              final daySession = session.daySessions[index];
              Color accent;
              String emoji;

              switch (daySession.status) {
                case DaySessionStatus.completed:
                  accent = _Zal.limeDark;
                  emoji = '✓';
                  break;
                case DaySessionStatus.skipped:
                  accent = _Zal.rose;
                  emoji = '×';
                  break;
                case DaySessionStatus.current:
                  accent = _Zal.peach;
                  emoji = '🔥';
                  break;
                default:
                  accent = _Zal.muted;
                  emoji = '—';
              }

              return Container(
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: accent.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      emoji,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${index + 1}',
                      style: _T.number.copyWith(
                        fontSize: 10,
                        color: _Zal.ink,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // ACTIONS
  // =====================================================================

  Widget _buildActionButtons(bool isDark, ProgramSession session) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton.icon(
            onPressed: () => _shareResult(session),
            icon: const Icon(Icons.share_rounded, size: 18),
            label: Text('ПОДЕЛИТЬСЯ',
                style: _T.headline.copyWith(color: _Zal.forest, fontSize: 13)),
            style: ElevatedButton.styleFrom(
              backgroundColor: _Zal.lime,
              foregroundColor: _Zal.forest,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              elevation: 0,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: OutlinedButton.icon(
            onPressed: () {
              HapticFeedback.mediumImpact();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text('НОВАЯ ПРОГРАММА',
                style: _T.headline.copyWith(color: _Zal.ink, fontSize: 13)),
            style: OutlinedButton.styleFrom(
              foregroundColor: _Zal.ink,
              side: const BorderSide(color: _Zal.line),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).popUntil((route) => route.isFirst);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.home_rounded,
                    size: 16, color: _Zal.muted),
                const SizedBox(width: 8),
                Text('НА ГЛАВНУЮ',
                    style: _T.overline.copyWith(color: _Zal.muted)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // =====================================================================
  // SHARE
  // =====================================================================

  void _shareResult(ProgramSession session) {
    final program = widget.program;
    final m = _totalByMetric;
    final kg = m['kg'] ?? 0;
    final km = m['km'] ?? 0;
    final rounds = m['rounds'] ?? 0;
    final sec = m['sec'] ?? 0;

    final metricLines = <String>[];
    if (kg > 0) {
      metricLines.add('🏋️ Тоннаж: ${(kg / 1000).toStringAsFixed(1)}k кг');
    }
    if (km > 0) {
      metricLines.add('📏 Дистанция: ${km.toStringAsFixed(1)} км');
    }
    if (rounds > 0) {
      metricLines.add('🥊 Раундов: ${rounds.toStringAsFixed(0)}');
    }
    if (sec > 0) {
      final hh = (sec / 3600).floor();
      final mm = ((sec % 3600) / 60).round();
      metricLines.add('⏱️ Время: ${hh > 0 ? "${hh}ч " : ""}${mm}м');
    }

    final text = '''
🏆 Я завершил программу "${program.name}"!

📅 Длительность: ${session.durationDays} дней
🏋️ Тренировок: ${session.totalWorkoutsCompleted}
${metricLines.join('\n')}
🔥 Макс. серия: ${session.longestStreak} дней
📊 Средний RPE: ${session.averageRpe.toStringAsFixed(1)}

💪 Присоединяйся к тренировкам!
''';

    Clipboard.setData(ClipboardData(text: text));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Результат скопирован!',
                style: GoogleFonts.inter(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: _Zal.limeDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    HapticFeedback.mediumImpact();
  }

  // =====================================================================
  // HELPERS
  // =====================================================================

  String _formatDate(DateTime date) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'май', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _getWorkoutsWord(int count) {
    if (count % 10 == 1 && count % 100 != 11) return 'тренировка';
    if ([2, 3, 4].contains(count % 10) &&
        ![12, 13, 14].contains(count % 100)) {
      return 'тренировки';
    }
    return 'тренировок';
  }
}

// ==================== HELPER CLASSES ====================

class _ExerciseProgressItem {
  final Exercise exercise;
  final ExerciseFormat format;
  final _ExerciseChange stat;
  final int workoutsCount;

  _ExerciseProgressItem({
    required this.exercise,
    required this.format,
    required this.stat,
    required this.workoutsCount,
  });
}

class _ExerciseChange {
  final String fromValue;
  final String toValue;
  final String deltaLabel;
  final double? percentChange;
  final bool isPositive;
  final String unit;

  _ExerciseChange({
    required this.fromValue,
    required this.toValue,
    required this.deltaLabel,
    required this.percentChange,
    required this.isPositive,
    required this.unit,
  });
}

// ==================== CUSTOM PAINTER ====================

class _DonutChartPainter extends CustomPainter {
  final List<_ChartSegment> segments;
  final bool isDark;

  _DonutChartPainter({
    required this.segments,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2;
    final strokeWidth = radius * 0.22;

    final total = segments.fold<double>(0, (sum, s) => sum + s.value);
    if (total == 0) return;

    double startAngle = -pi / 2;

    for (final segment in segments) {
      final sweepAngle = (segment.value / total) * 2 * pi;

      final paint = Paint()
        ..color = segment.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - strokeWidth / 2),
        startAngle,
        sweepAngle,
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(_DonutChartPainter oldDelegate) => true;
}

class _ChartSegment {
  final double value;
  final Color color;

  _ChartSegment(this.value, this.color);
}

class _Achievement {
  final String emoji;
  final String title;
  final String subtitle;
  final Color color;

  _Achievement({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
  });
}
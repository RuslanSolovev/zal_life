
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/helpers.dart';
import '../../../providers/fitness_provider.dart';
import 'exercise_detail_screen.dart';

// ================================================================
// ZAL PERFORMANCE — DESIGN SYSTEM
// ================================================================

class _P {
  static const bg = Color(0xFF090C0B);
  static const surface = Color(0xFF111713);
  static const surface2 = Color(0xFF171F19);
  static const surface3 = Color(0xFF202A22);

  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89958D);
  static const faint = Color(0xFF56635A);
  static const line = Color(0xFF27332A);

  static const lime = Color(0xFFD4FF83);
  static const lime2 = Color(0xFFB7EA68);
  static const green = Color(0xFF8CD9B4);
  static const blue = Color(0xFF8EB8FF);
  static const orange = Color(0xFFFFB17A);
  static const rose = Color(0xFFFF8F9B);
  static const yellow = Color(0xFFF0D477);
}

class _Scale {
  final double factor;

  _Scale(BuildContext context)
      : factor = (MediaQuery.sizeOf(context).width / 390)
      .clamp(0.85, 1.15);

  double call(double value) => value * factor;
}

class _Typography {
  static const features = [FontFeature.tabularFigures()];

  static TextStyle numbers(TextStyle style) =>
      style.copyWith(fontFeatures: features);
}

// ================================================================
// SCREEN
// ================================================================

class ProgressScreen extends StatefulWidget {
  final bool isDark;
  final bool isCompact;

  const ProgressScreen({
    super.key,
    this.isDark = true,
    this.isCompact = false,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  final TextEditingController _searchController =
  TextEditingController();

  String _query = '';
  String _volumeMetric = 'tonnage';

  final List<String> _tabNames = [
    'ОБЗОР',
    'УПРАЖНЕНИЯ',
    'ОБЪЁМ',
    'МЫШЦЫ',
  ];

  @override
  void initState() {
    super.initState();

    _tabs = TabController(length: 4, vsync: this);

    _searchController.addListener(() {
      if (!mounted) return;
      setState(() {
        _query = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ==============================================================
  // HELPERS
  // ==============================================================

  ExerciseFormat _format(Exercise exercise) =>
      exercise.resolveFormat();

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
          '${date.month.toString().padLeft(2, '0')}';

  String _compact(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return value.toStringAsFixed(0);
  }

  String _duration(double seconds) {
    if (seconds >= 3600) {
      return '${(seconds / 3600).toStringAsFixed(1)} ч';
    }
    if (seconds >= 60) {
      return '${(seconds / 60).toStringAsFixed(0)} мин';
    }
    return '${seconds.toStringAsFixed(0)} сек';
  }

  Color _exerciseColor(Exercise exercise) {
    if (exercise.muscleGroups.isNotEmpty) {
      return exercise.muscleGroups.first.color;
    }
    return _P.lime;
  }

  List<Exercise> _activeExercises(FitnessProvider provider) {
    final result = provider.exercises
        .where((exercise) =>
    provider.getExerciseProgress(exercise.id).isNotEmpty)
        .toList();

    result.sort((a, b) {
      return provider
          .getExerciseProgress(b.id)
          .length
          .compareTo(provider.getExerciseProgress(a.id).length);
    });

    return result;
  }

  double _maxWeight(FitnessProvider provider) {
    double result = 0;

    for (final exercise in provider.exercises) {
      if (_format(exercise) != ExerciseFormat.setsReps) continue;

      for (final record in provider.getExerciseProgress(exercise.id)) {
        if (record.estimated1RM > result) {
          result = record.estimated1RM;
        }
      }
    }

    return result;
  }

  Map<DateTime, double> _dailyVolume(FitnessProvider provider) {
    final map = <DateTime, double>{};

    for (final exercise in provider.exercises) {
      if (_format(exercise) != ExerciseFormat.setsReps) continue;

      for (final record in provider.getExerciseProgress(exercise.id)) {
        final key = DateTime(
          record.date.year,
          record.date.month,
          record.date.day,
        );

        map[key] = (map[key] ?? 0) + record.totalVolume;
      }
    }

    return map;
  }

  List<MapEntry<DateTime, double>> _sortedDailyVolume(
      FitnessProvider provider) {
    final entries = _dailyVolume(provider).entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return entries;
  }

  String _formatValue(double value, String unit) {
    switch (unit) {
      case 'кг':
        return '${value.toStringAsFixed(0)} кг';
      case 'км':
        return '${value.toStringAsFixed(2)} км';
      case 'сек':
        return _duration(value);
      case 'раунд':
        return '${value.toStringAsFixed(0)} р.';
      default:
        return value.toStringAsFixed(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final s = _Scale(context);

    return Scaffold(
      backgroundColor: _P.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(s),
            _buildNavigation(s),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                physics: const BouncingScrollPhysics(),
                children: [
                  _buildOverview(s, provider),
                  _buildExercises(s, provider),
                  _buildVolume(s, provider),
                  _buildMuscles(s, provider),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==============================================================
  // HEADER
  // ==============================================================

  Widget _buildHeader(_Scale s) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        s(20), s(12), s(20), s(12),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context);
            },
            child: Container(
              width: s(40),
              height: s(40),
              decoration: BoxDecoration(
                color: _P.surface,
                shape: BoxShape.circle,
                border: Border.all(color: _P.line),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: _P.ink,
                size: s(15),
              ),
            ),
          ),
          SizedBox(width: s(13)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: s(17),
                      height: 2,
                      color: _P.lime,
                    ),
                    SizedBox(width: s(7)),
                    Text(
                      'ZAL / PERFORMANCE',
                      style: GoogleFonts.inter(
                        color: _P.lime,
                        fontSize: s(9),
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.8,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: s(3)),
                Text(
                  'Твоя форма',
                  style: GoogleFonts.manrope(
                    color: _P.ink,
                    fontSize: s(23),
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _showSearch,
            child: Container(
              width: s(42),
              height: s(42),
              decoration: BoxDecoration(
                color: _P.surface,
                shape: BoxShape.circle,
                border: Border.all(color: _P.line),
              ),
              child: Icon(
                Icons.search_rounded,
                color: _P.ink,
                size: s(21),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showSearch() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _P.surface,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) {
        return _SearchSheet(
          onSelect: (exercise) {
            Navigator.pop(context);

            Navigator.push(
              this.context,
              MaterialPageRoute(
                builder: (_) => ExerciseDetailScreen(
                  exercise: exercise,
                  isDark: true,
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ==============================================================
  // NAVIGATION
  // ==============================================================

  Widget _buildNavigation(_Scale s) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        s(18), s(3), s(18), s(12),
      ),
      child: Container(
        height: s(43),
        padding: EdgeInsets.all(s(3)),
        decoration: BoxDecoration(
          color: _P.surface,
          borderRadius: BorderRadius.circular(s(13)),
          border: Border.all(color: _P.line),
        ),
        child: TabBar(
          controller: _tabs,
          isScrollable: false,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: _P.lime,
            borderRadius: BorderRadius.circular(s(10)),
          ),
          labelColor: _P.bg,
          unselectedLabelColor: _P.muted,
          labelStyle: GoogleFonts.inter(
            fontSize: s(9),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.3,
          ),
          unselectedLabelStyle: GoogleFonts.inter(
            fontSize: s(9),
            fontWeight: FontWeight.w800,
          ),
          tabs: _tabNames.map((name) => Tab(text: name)).toList(),
        ),
      ),
    );
  }

  // ==============================================================
  // SECTION LABEL
  // ==============================================================

  Widget _sectionTitle(
      String title,
      String subtitle, {
        Widget? trailing,
      }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.manrope(
                  color: _P.ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  color: _P.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _eyebrow(String text, {Color color = _P.lime}) {
    return Text(
      text,
      style: GoogleFonts.inter(
        color: color,
        fontSize: 9,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.6,
      ),
    );
  }

  // ==============================================================
  // OVERVIEW
  // ==============================================================

  Widget _buildOverview(_Scale s, FitnessProvider provider) {
    final exercises = _activeExercises(provider);
    final volume = provider.getTonnageByExercise();

    final totalVolume = volume.values.fold<double>(
      0,
          (sum, item) => sum + item.totalVolume,
    );

    final maxWeight = _maxWeight(provider);
    final days = _sortedDailyVolume(provider);
    final totalSessions = exercises.fold<int>(
      0,
          (sum, exercise) =>
      sum + provider.getExerciseProgress(exercise.id).length,
    );

    final records = <_RecordItem>[];

    for (final exercise in provider.exercises) {
      final progress = provider.getExerciseProgress(exercise.id);
      if (progress.isEmpty) continue;

      final format = _format(exercise);
      if (format != ExerciseFormat.setsReps) continue;

      final best = progress.reduce(
            (a, b) => a.estimated1RM > b.estimated1RM ? a : b,
      );

      records.add(_RecordItem(exercise, best));
    }

    records.sort((a, b) =>
        b.record.estimated1RM.compareTo(a.record.estimated1RM));

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        s(18), s(5), s(18), s(35),
      ),
      children: [
        _buildHero(
          s,
          totalVolume,
          totalSessions,
          exercises.length,
          maxWeight,
        ),

        SizedBox(height: s(25)),

        _sectionTitle(
          'Тренировочная динамика',
          'Суммарный силовой объём по дням',
        ),

        SizedBox(height: s(12)),

        _buildOverviewChart(s, days),

        SizedBox(height: s(25)),

        _sectionTitle(
          'Ключевые показатели',
          'Твоя тренировочная статистика',
        ),

        SizedBox(height: s(12)),

        _buildMetricGrid(
          s,
          [
            _MetricData(
              'УПРАЖНЕНИЯ',
              '${exercises.length}',
              'С историей',
              Icons.fitness_center_rounded,
              _P.lime,
            ),
            _MetricData(
              'ЗАПИСЕЙ',
              '$totalSessions',
              'По упражнениям',
              Icons.bolt_rounded,
              _P.blue,
            ),
            _MetricData(
              'ЛУЧШИЙ 1RM',
              maxWeight > 0
                  ? '${maxWeight.toStringAsFixed(0)} кг'
                  : '—',
              'Расчётный максимум',
              Icons.trending_up_rounded,
              _P.green,
            ),
            _MetricData(
              'ТОННАЖ',
              _compact(totalVolume),
              'Силовые упражнения',
              Icons.bar_chart_rounded,
              _P.orange,
            ),
          ],
        ),

        SizedBox(height: s(27)),

        Row(
          children: [
            Expanded(
              child: _sectionTitle(
                'Личные результаты',
                'Лучшие показатели 1RM',
              ),
            ),
            if (records.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _tabs.animateTo(1);
                },
                child: Row(
                  children: [
                    Text(
                      'ВСЕ',
                      style: GoogleFonts.inter(
                        color: _P.lime,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: _P.lime,
                      size: 13,
                    ),
                  ],
                ),
              ),
          ],
        ),

        SizedBox(height: s(12)),

        if (records.isEmpty)
          _emptyInline(
            s,
            'Пока нет силовых рекордов',
            'Добавь результаты тренировок, чтобы увидеть свои достижения.',
          )
        else
          ...records.take(4).map(
                (item) => _buildRecordRow(s, item),
          ),

        SizedBox(height: s(24)),

        _buildInsightFooter(s, exercises.length, totalSessions),
      ],
    );
  }

  Widget _buildHero(
      _Scale s,
      double totalVolume,
      int sessions,
      int exerciseCount,
      double maxWeight,
      ) {
    return Container(
      padding: EdgeInsets.all(s(20)),
      decoration: BoxDecoration(
        color: _P.surface2,
        borderRadius: BorderRadius.circular(s(25)),
        border: Border.all(color: _P.line),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -s(38),
            top: -s(40),
            child: Container(
              width: s(175),
              height: s(175),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _P.lime.withOpacity(0.14),
                    _P.lime.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _eyebrow('TOTAL PERFORMANCE'),
                  const Spacer(),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: s(9),
                      vertical: s(5),
                    ),
                    decoration: BoxDecoration(
                      color: _P.lime.withOpacity(0.09),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                            color: _P.lime,
                            shape: BoxShape.circle,
                          ),
                        ),
                        SizedBox(width: s(5)),
                        Text(
                          'ALL TIME',
                          style: GoogleFonts.inter(
                            color: _P.lime,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: s(23)),

              Text(
                'Суммарный объём',
                style: GoogleFonts.inter(
                  color: _P.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),

              SizedBox(height: s(4)),

              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _compact(totalVolume),
                        style: _Typography.numbers(
                          GoogleFonts.manrope(
                            color: _P.lime,
                            fontSize: s(52),
                            fontWeight: FontWeight.w900,
                            height: 0.98,
                            letterSpacing: -2.8,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      left: s(7),
                      bottom: s(6),
                    ),
                    child: Text(
                      'КГ',
                      style: GoogleFonts.inter(
                        color: _P.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: s(22)),

              Container(height: 1, color: _P.line),

              SizedBox(height: s(15)),

              Row(
                children: [
                  Expanded(
                    child: _heroMini(
                      s,
                      '$sessions',
                      'ЗАПИСЕЙ',
                    ),
                  ),
                  Container(
                    width: 1,
                    height: s(34),
                    color: _P.line,
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: s(16)),
                      child: _heroMini(
                        s,
                        '$exerciseCount',
                        'УПРАЖНЕНИЙ',
                      ),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: s(34),
                    color: _P.line,
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: s(16)),
                      child: _heroMini(
                        s,
                        maxWeight > 0
                            ? '${maxWeight.toStringAsFixed(0)}'
                            : '—',
                        '1RM / КГ',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMini(_Scale s, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: _Typography.numbers(
            GoogleFonts.manrope(
              color: _P.ink,
              fontSize: s(19),
              fontWeight: FontWeight.w900,
              letterSpacing: -0.7,
            ),
          ),
        ),
        SizedBox(height: s(3)),
        Text(
          label,
          maxLines: 1,
          style: GoogleFonts.inter(
            color: _P.muted,
            fontSize: s(8),
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          ),
        ),
      ],
    );
  }

  // ==============================================================
  // OVERVIEW CHART
  // ==============================================================

  Widget _buildOverviewChart(
      _Scale s,
      List<MapEntry<DateTime, double>> days,
      ) {
    if (days.length < 2) {
      return _emptyInline(
        s,
        'Недостаточно данных',
        'Для построения графика нужны минимум две записи.',
      );
    }

    final maxValue = days
        .map((e) => e.value)
        .fold<double>(0, math.max);

    final spots = <FlSpot>[];

    for (int i = 0; i < days.length; i++) {
      spots.add(FlSpot(i.toDouble(), days[i].value));
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        s(15), s(16), s(15), s(13),
      ),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(20)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _eyebrow('STRENGTH VOLUME'),
                  SizedBox(height: s(5)),
                  Text(
                    '${_compact(days.fold<double>(0, (a, b) => a + b.value))} кг',
                    style: GoogleFonts.manrope(
                      color: _P.ink,
                      fontSize: s(23),
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Icon(
                Icons.show_chart_rounded,
                color: _P.lime,
                size: s(23),
              ),
            ],
          ),

          SizedBox(height: s(20)),

          SizedBox(
            height: s(145),
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxValue <= 0 ? 1 : maxValue * 1.2,
                minX: 0,
                maxX: (days.length - 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval:
                  maxValue > 0 ? maxValue / 3 : 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: _P.line,
                    strokeWidth: 0.6,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: s(35),
                      getTitlesWidget: (value, meta) {
                        return Text(
                          _compact(value),
                          style: GoogleFonts.inter(
                            color: _P.faint,
                            fontSize: s(8),
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: s(25),
                      interval: math.max(
                        1,
                        (days.length / 4).ceil(),
                      ).toDouble(),
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= days.length) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: EdgeInsets.only(top: s(8)),
                          child: Text(
                            _date(days[index].key),
                            style: GoogleFonts.inter(
                              color: _P.muted,
                              fontSize: s(8),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.25,
                    barWidth: 2.8,
                    color: _P.lime,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: spots.length < 12,
                      getDotPainter: (_, __, ___, ____) =>
                          FlDotCirclePainter(
                            radius: 3,
                            color: _P.lime,
                            strokeWidth: 2,
                            strokeColor: _P.surface,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _P.lime.withOpacity(0.22),
                          _P.lime.withOpacity(0.00),
                        ],
                      ),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => _P.surface3,
                    tooltipRoundedRadius: 9,
                    getTooltipItems: (touched) {
                      return touched.map((spot) {
                        final index = spot.x.toInt();
                        return LineTooltipItem(
                          '${_compact(spot.y)} кг\n'
                              '${index >= 0 && index < days.length ? _date(days[index].key) : ''}',
                          GoogleFonts.inter(
                            color: _P.lime,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // METRIC GRID
  // ==============================================================

  Widget _buildMetricGrid(
      _Scale s,
      List<_MetricData> metrics,
      ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: s(9),
        mainAxisSpacing: s(9),
        mainAxisExtent: s(119),
      ),
      itemBuilder: (context, index) {
        final item = metrics[index];

        return Container(
          padding: EdgeInsets.all(s(14)),
          decoration: BoxDecoration(
            color: _P.surface,
            borderRadius: BorderRadius.circular(s(17)),
            border: Border.all(color: _P.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    item.icon,
                    color: item.color,
                    size: s(17),
                  ),
                  const Spacer(),
                  Container(
                    width: s(5),
                    height: s(5),
                    decoration: BoxDecoration(
                      color: item.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                item.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _Typography.numbers(
                  GoogleFonts.manrope(
                    color: _P.ink,
                    fontSize: s(23),
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                  ),
                ),
              ),
              Text(
                item.label,
                style: GoogleFonts.inter(
                  color: item.color,
                  fontSize: s(8),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: s(3)),
              Text(
                item.description,
                style: GoogleFonts.inter(
                  color: _P.muted,
                  fontSize: s(9),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRecordRow(_Scale s, _RecordItem item) {
    final exercise = item.exercise;
    final record = item.record;

    return GestureDetector(
      onTap: () => _openExercise(exercise),
      child: Container(
        margin: EdgeInsets.only(bottom: s(8)),
        padding: EdgeInsets.all(s(12)),
        decoration: BoxDecoration(
          color: _P.surface,
          borderRadius: BorderRadius.circular(s(15)),
          border: Border.all(color: _P.line),
        ),
        child: Row(
          children: [
            _ExerciseImage(
              exercise: exercise,
              size: s(47),
            ),
            SizedBox(width: s(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    exercise.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      color: _P.ink,
                      fontSize: s(13),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: s(4)),
                  Text(
                    'Личный результат • ${_date(record.date)}',
                    style: GoogleFonts.inter(
                      color: _P.muted,
                      fontSize: s(9),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: s(8)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${record.estimated1RM.toStringAsFixed(0)} кг',
                  style: GoogleFonts.manrope(
                    color: _P.lime,
                    fontSize: s(17),
                    fontWeight: FontWeight.w900,
                  ),
                ),
                _eyebrow('1RM'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightFooter(
      _Scale s,
      int exercises,
      int sessions,
      ) {
    return Container(
      padding: EdgeInsets.all(s(16)),
      decoration: BoxDecoration(
        color: _P.surface2,
        borderRadius: BorderRadius.circular(s(17)),
        border: Border.all(color: _P.line),
      ),
      child: Row(
        children: [
          Container(
            width: s(36),
            height: s(36),
            decoration: BoxDecoration(
              color: _P.lime.withOpacity(0.10),
              borderRadius: BorderRadius.circular(s(11)),
            ),
            child: const Icon(
              Icons.insights_rounded,
              color: _P.lime,
              size: 19,
            ),
          ),
          SizedBox(width: s(12)),
          Expanded(
            child: Text(
              exercises == 0
                  ? 'Начни тренировочную историю — здесь появится аналитика твоей формы.'
                  : 'В истории $exercises упражнений и $sessions записей. Продолжай фиксировать результаты.',
              style: GoogleFonts.inter(
                color: _P.muted,
                fontSize: s(10),
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // EXERCISES
  // ==============================================================

  Widget _buildExercises(_Scale s, FitnessProvider provider) {
    final exercises = _activeExercises(provider);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        s(18), s(7), s(18), s(30),
      ),
      children: [
        _sectionTitle(
          'Твоя база',
          '${exercises.length} упражнений с историей',
          trailing: Icon(
            Icons.fitness_center_rounded,
            color: _P.lime,
            size: s(20),
          ),
        ),

        SizedBox(height: s(16)),

        _buildSearchField(s),

        SizedBox(height: s(13)),

        if (exercises.isEmpty)
          _emptyInline(
            s,
            'История пока пуста',
            'После первой тренировки здесь появятся упражнения и их прогресс.',
          )
        else
          ...exercises
              .where((e) =>
          _query.isEmpty ||
              e.name.toLowerCase().contains(_query) ||
              e.muscleGroups.any(
                    (m) => m.displayName.toLowerCase().contains(_query),
              ))
              .map((exercise) {
            final progress = provider.getExerciseProgress(exercise.id);
            final summary =
            provider.getExerciseDetailedSummary(exercise.id);
            final format = _format(exercise);
            final accent = _exerciseColor(exercise);

            return _buildExerciseRow(
              s,
              exercise,
              progress,
              summary,
              format,
              accent,
            );
          }),
      ],
    );
  }

  Widget _buildSearchField(_Scale s) {
    return Container(
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(13)),
        border: Border.all(color: _P.line),
      ),
      child: TextField(
        controller: _searchController,
        style: GoogleFonts.inter(
          color: _P.ink,
          fontSize: s(12),
          fontWeight: FontWeight.w600,
        ),
        cursorColor: _P.lime,
        decoration: InputDecoration(
          hintText: 'Найти упражнение...',
          hintStyle: GoogleFonts.inter(
            color: _P.muted,
            fontSize: s(12),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: _P.muted,
            size: s(19),
          ),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
            onPressed: () {
              _searchController.clear();
            },
            icon: const Icon(
              Icons.close_rounded,
              color: _P.muted,
              size: 17,
            ),
          )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(
            vertical: s(13),
          ),
        ),
      ),
    );
  }

  Widget _buildExerciseRow(
      _Scale s,
      Exercise exercise,
      List<ProgressRecord> progress,
      ExerciseDetailedSummary summary,
      ExerciseFormat format,
      Color accent,
      ) {
    final isStrength = format == ExerciseFormat.setsReps;

    double primaryValue = 0;
    String unit = '';

    switch (format) {
      case ExerciseFormat.setsReps:
        primaryValue = summary.maxWeight;
        unit = 'КГ';
        break;
      case ExerciseFormat.continuous:
      case ExerciseFormat.intervals:
        primaryValue = summary.bestDistance ?? 0;
        unit = 'КМ';
        break;
      case ExerciseFormat.rounds:
        primaryValue = (summary.bestRounds ?? 0).toDouble();
        unit = 'РАУНДОВ';
        break;
      case ExerciseFormat.hold:
        primaryValue = (summary.bestHoldSeconds ?? 0).toDouble();
        unit = 'СЕК';
        break;
      case ExerciseFormat.timedSets:
      case ExerciseFormat.freeform:
        primaryValue = (summary.bestDuration ?? 0).toDouble();
        unit = 'СЕК';
        break;
    }

    final values = progress
        .map((record) {
      switch (format) {
        case ExerciseFormat.setsReps:
          return record.estimated1RM;
        case ExerciseFormat.continuous:
        case ExerciseFormat.intervals:
          return record.bestDistance ?? 0;
        case ExerciseFormat.rounds:
          return (record.bestRounds ?? 0).toDouble();
        case ExerciseFormat.hold:
          return (record.bestHoldSeconds ?? 0).toDouble();
        case ExerciseFormat.timedSets:
        case ExerciseFormat.freeform:
          return (record.bestDuration ?? 0).toDouble();
      }
    })
        .toList();

    return GestureDetector(
      onTap: () => _openExercise(exercise),
      child: Container(
        margin: EdgeInsets.only(bottom: s(9)),
        padding: EdgeInsets.all(s(13)),
        decoration: BoxDecoration(
          color: _P.surface,
          borderRadius: BorderRadius.circular(s(17)),
          border: Border.all(color: _P.line),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _ExerciseImage(
                  exercise: exercise,
                  size: s(49),
                ),
                SizedBox(width: s(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          color: _P.ink,
                          fontSize: s(13),
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                      SizedBox(height: s(5)),
                      Row(
                        children: [
                          Text(
                            '${format.emoji} ${format.shortName}',
                            style: GoogleFonts.inter(
                              color: _P.blue,
                              fontSize: s(9),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(width: s(7)),
                          Container(
                            width: 3,
                            height: 3,
                            decoration: const BoxDecoration(
                              color: _P.faint,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: s(7)),
                          Text(
                            '${summary.totalWorkouts} тренировок',
                            style: GoogleFonts.inter(
                              color: _P.muted,
                              fontSize: s(9),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: s(8)),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      primaryValue > 0
                          ? (unit == 'СЕК'
                          ? _duration(primaryValue)
                          : primaryValue.toStringAsFixed(
                        unit == 'КМ' ? 2 : 0,
                      ))
                          : '—',
                      style: _Typography.numbers(
                        GoogleFonts.manrope(
                          color: accent,
                          fontSize: s(18),
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.7,
                        ),
                      ),
                    ),
                    Text(
                      unit,
                      style: GoogleFonts.inter(
                        color: _P.muted,
                        fontSize: s(8),
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            SizedBox(height: s(13)),

            Row(
              children: [
                Expanded(
                  child: _buildSparkline(
                    s,
                    values,
                    accent,
                  ),
                ),
                SizedBox(width: s(12)),
                Text(
                  '${progress.length} ЗАП.',
                  style: GoogleFonts.inter(
                    color: _P.muted,
                    fontSize: s(8),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                  ),
                ),
                SizedBox(width: s(5)),
                Icon(
                  Icons.arrow_forward_rounded,
                  color: _P.faint,
                  size: s(14),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSparkline(
      _Scale s,
      List<double> values,
      Color color,
      ) {
    if (values.length < 2) {
      return Row(
        children: [
          Container(
            width: s(5),
            height: s(5),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: s(6)),
          Text(
            'Недостаточно точек для графика',
            style: GoogleFonts.inter(
              color: _P.faint,
              fontSize: s(9),
            ),
          ),
        ],
      );
    }

    final maxValue = values.reduce(math.max);
    final minValue = values.reduce(math.min);
    final range = maxValue - minValue;

    return SizedBox(
      height: s(30),
      child: CustomPaint(
        painter: _SparklinePainter(
          values: values,
          color: color,
          background: _P.line,
          normalizedRange: range,
        ),
        size: Size.infinite,
      ),
    );
  }

  // ==============================================================
  // VOLUME
  // ==============================================================

  Widget _buildVolume(_Scale s, FitnessProvider provider) {
    final tonnage = provider.getTonnageByExercise();

    final entries = tonnage.entries.toList();

    double metricValue(ExerciseTonnageInfo info) {
      switch (_volumeMetric) {
        case 'km':
          return info.byMetric['km'] ?? 0;
        case 'rounds':
          return info.byMetric['rounds'] ?? 0;
        case 'sec':
          return info.byMetric['sec'] ?? 0;
        case 'reps':
          return info.byMetric['reps'] ?? 0;
        default:
          return info.totalVolume;
      }
    }

    entries.removeWhere((entry) => metricValue(entry.value) <= 0);
    entries.sort((a, b) =>
        metricValue(b.value).compareTo(metricValue(a.value)));

    final total = entries.fold<double>(
      0,
          (sum, entry) => sum + metricValue(entry.value),
    );

    final maxValue = entries.isEmpty
        ? 0.0
        : metricValue(entries.first.value);

    final metricLabel = switch (_volumeMetric) {
      'km' => 'КИЛОМЕТРЫ',
      'rounds' => 'РАУНДЫ',
      'sec' => 'ВРЕМЯ',
      'reps' => 'ПОВТОРЕНИЯ',
      _ => 'КИЛОГРАММЫ',
    };

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        s(18), s(7), s(18), s(30),
      ),
      children: [
        _sectionTitle(
          'Тренировочный объём',
          'Распределение выполненной работы',
        ),

        SizedBox(height: s(17)),

        _buildVolumeHero(s, total, entries.length, metricLabel),

        SizedBox(height: s(19)),

        _eyebrow('ВЫБЕРИ МЕТРИКУ'),

        SizedBox(height: s(9)),

        _buildMetricSelector(s),

        SizedBox(height: s(23)),

        Row(
          children: [
            Expanded(
              child: Text(
                'Рейтинг упражнений',
                style: GoogleFonts.manrope(
                  color: _P.ink,
                  fontSize: s(17),
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            Text(
              metricLabel,
              style: GoogleFonts.inter(
                color: _P.lime,
                fontSize: s(8),
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),

        SizedBox(height: s(12)),

        if (entries.isEmpty)
          _emptyInline(
            s,
            'Нет данных по этой метрике',
            'Выбери другую метрику или добавь результаты тренировок.',
          )
        else
          ...entries.asMap().entries.map((indexed) {
            final entry = indexed.value;
            final exercise = provider.exercises.firstWhere(
                  (e) => e.id == entry.key,
              orElse: () => Exercise(id: '', name: 'Удалено'),
            );

            final value = metricValue(entry.value);
            final ratio = maxValue > 0 ? value / maxValue : 0.0;

            return _buildVolumeRanking(
              s,
              indexed.key + 1,
              exercise,
              value,
              ratio,
              metricLabel,
            );
          }),
      ],
    );
  }

  Widget _buildVolumeHero(
      _Scale s,
      double total,
      int count,
      String label,
      ) {
    return Container(
      padding: EdgeInsets.all(s(19)),
      decoration: BoxDecoration(
        color: _P.surface2,
        borderRadius: BorderRadius.circular(s(22)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _eyebrow('TOTAL WORK'),
          SizedBox(height: s(12)),
          Text(
            _compact(total),
            style: GoogleFonts.manrope(
              color: _P.lime,
              fontSize: s(43),
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
              height: 1,
            ),
          ),
          SizedBox(height: s(4)),
          Text(
            label,
            style: GoogleFonts.inter(
              color: _P.muted,
              fontSize: s(9),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
          ),
          SizedBox(height: s(20)),
          Container(height: 1, color: _P.line),
          SizedBox(height: s(13)),
          Row(
            children: [
              const Icon(
                Icons.bar_chart_rounded,
                color: _P.lime,
                size: 17,
              ),
              SizedBox(width: s(7)),
              Text(
                '$count упражнений с данными',
                style: GoogleFonts.inter(
                  color: _P.muted,
                  fontSize: s(10),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricSelector(_Scale s) {
    final options = [
      ('tonnage', 'КГ'),
      ('km', 'КМ'),
      ('rounds', 'РАУНДЫ'),
      ('sec', 'ВРЕМЯ'),
      ('reps', 'ПОВТ.'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((option) {
          final selected = _volumeMetric == option.$1;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _volumeMetric = option.$1);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: EdgeInsets.only(right: s(7)),
              padding: EdgeInsets.symmetric(
                horizontal: s(13),
                vertical: s(9),
              ),
              decoration: BoxDecoration(
                color: selected ? _P.lime : _P.surface,
                borderRadius: BorderRadius.circular(s(10)),
                border: Border.all(
                  color: selected ? _P.lime : _P.line,
                ),
              ),
              child: Text(
                option.$2,
                style: GoogleFonts.inter(
                  color: selected ? _P.bg : _P.muted,
                  fontSize: s(9),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildVolumeRanking(
      _Scale s,
      int rank,
      Exercise exercise,
      double value,
      double ratio,
      String label,
      ) {
    final color = exercise.id.isEmpty
        ? _P.muted
        : _exerciseColor(exercise);

    return Container(
      margin: EdgeInsets.only(bottom: s(10)),
      padding: EdgeInsets.all(s(13)),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(16)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: s(25),
                child: Text(
                  rank.toString().padLeft(2, '0'),
                  style: GoogleFonts.manrope(
                    color: rank == 1 ? _P.lime : _P.faint,
                    fontSize: s(13),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (exercise.id.isNotEmpty)
                _ExerciseImage(
                  exercise: exercise,
                  size: s(41),
                )
              else
                Container(
                  width: s(41),
                  height: s(41),
                  decoration: BoxDecoration(
                    color: _P.surface3,
                    borderRadius: BorderRadius.circular(s(11)),
                  ),
                  child: const Icon(
                    Icons.fitness_center_rounded,
                    color: _P.muted,
                    size: 18,
                  ),
                ),
              SizedBox(width: s(11)),
              Expanded(
                child: Text(
                  exercise.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: _P.ink,
                    fontSize: s(12),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(width: s(8)),
              Text(
                _compact(value),
                style: GoogleFonts.manrope(
                  color: color,
                  fontSize: s(16),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          SizedBox(height: s(13)),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Stack(
              children: [
                Container(
                  height: s(5),
                  color: _P.line,
                ),
                FractionallySizedBox(
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: Container(
                    height: s(5),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // MUSCLES
  // ==============================================================

  Widget _buildMuscles(_Scale s, FitnessProvider provider) {
    final muscleMap = provider.getTonnageByMuscle();

    final muscles = MuscleGroup.values
        .where((m) => m != MuscleGroup.fullBody)
        .where((m) {
      final stats = muscleMap[m];
      if (stats == null) return false;

      return stats.totalVolume > 0 ||
          (stats.byMetric['km'] ?? 0) > 0 ||
          (stats.byMetric['sec'] ?? 0) > 0 ||
          (stats.byMetric['rounds'] ?? 0) > 0;
    })
        .toList();

    double score(MuscleGroup muscle) {
      final stats = muscleMap[muscle];
      if (stats == null) return 0;

      return stats.totalVolume +
          (stats.byMetric['km'] ?? 0) * 1000 +
          (stats.byMetric['rounds'] ?? 0) * 100 +
          (stats.byMetric['sec'] ?? 0);
    }

    muscles.sort((a, b) => score(b).compareTo(score(a)));

    final maxScore = muscles.isEmpty ? 0.0 : score(muscles.first);

    final totalWorkouts = muscles.fold<int>(
      0,
          (sum, muscle) => sum + (muscleMap[muscle]?.totalWorkouts ?? 0),
    );

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        s(18), s(7), s(18), s(30),
      ),
      children: [
        _sectionTitle(
          'Мышечный баланс',
          'Распределение тренировочной нагрузки',
        ),

        SizedBox(height: s(17)),

        _buildMuscleHero(
          s,
          muscles.length,
          totalWorkouts,
        ),

        SizedBox(height: s(23)),

        Row(
          children: [
            Expanded(
              child: Text(
                'Активные группы',
                style: GoogleFonts.manrope(
                  color: _P.ink,
                  fontSize: s(17),
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ),
            _eyebrow('ALL TIME'),
          ],
        ),

        SizedBox(height: s(12)),

        if (muscles.isEmpty)
          _emptyInline(
            s,
            'Пока нет распределения нагрузки',
            'Заверши тренировку, чтобы увидеть активность мышечных групп.',
          )
        else
          ...muscles.asMap().entries.map((entry) {
            final index = entry.key;
            final muscle = entry.value;
            final stats = muscleMap[muscle]!;
            final currentScore = score(muscle);
            final ratio =
            maxScore > 0 ? currentScore / maxScore : 0.0;

            return _buildMuscleRow(
              s,
              index + 1,
              muscle,
              stats,
              ratio,
            );
          }),
      ],
    );
  }

  Widget _buildMuscleHero(
      _Scale s,
      int muscleCount,
      int workouts,
      ) {
    return Container(
      padding: EdgeInsets.all(s(18)),
      decoration: BoxDecoration(
        color: _P.surface2,
        borderRadius: BorderRadius.circular(s(21)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _eyebrow('MUSCLE INTELLIGENCE'),
          SizedBox(height: s(16)),
          Row(
            children: [
              Expanded(
                child: _heroMini(
                  s,
                  '$muscleCount',
                  'АКТИВНЫХ ГРУПП',
                ),
              ),
              Container(
                height: s(35),
                width: 1,
                color: _P.line,
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: s(20)),
                  child: _heroMini(
                    s,
                    '$workouts',
                    'УЧТЁННЫХ ЗАПИСЕЙ',
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: s(16)),
          Container(height: 1, color: _P.line),
          SizedBox(height: s(12)),
          Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: _P.muted,
                size: 15,
              ),
              SizedBox(width: s(7)),
              Expanded(
                child: Text(
                  'Нагрузка учитывает доступные метрики упражнений. Разные единицы не являются прямым сравнением силы мышц.',
                  style: GoogleFonts.inter(
                    color: _P.muted,
                    fontSize: s(9),
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMuscleRow(
      _Scale s,
      int rank,
      MuscleGroup muscle,
      MuscleTonnageInfo stats,
      double ratio,
      ) {
    final color = muscle.color;

    return Container(
      margin: EdgeInsets.only(bottom: s(10)),
      padding: EdgeInsets.all(s(14)),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(17)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                rank.toString().padLeft(2, '0'),
                style: GoogleFonts.manrope(
                  color: rank == 1 ? _P.lime : _P.faint,
                  fontSize: s(11),
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(width: s(10)),
              Container(
                width: s(45),
                height: s(45),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(s(13)),
                  border: Border.all(
                    color: color.withOpacity(0.18),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  muscle.emoji,
                  style: TextStyle(fontSize: s(21)),
                ),
              ),
              SizedBox(width: s(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      muscle.displayName,
                      style: GoogleFonts.manrope(
                        color: _P.ink,
                        fontSize: s(14),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: s(4)),
                    Text(
                      '${stats.totalWorkouts} записей • ${stats.totalSets} подходов',
                      style: GoogleFonts.inter(
                        color: _P.muted,
                        fontSize: s(9),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: GoogleFonts.manrope(
                  color: color,
                  fontSize: s(17),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          SizedBox(height: s(13)),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Stack(
              children: [
                Container(
                  height: s(6),
                  color: _P.line,
                ),
                FractionallySizedBox(
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: Container(
                    height: s(6),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: s(12)),
          Wrap(
            spacing: s(7),
            runSpacing: s(7),
            children: [
              if (stats.totalVolume > 0)
                _muscleMetric(
                  s,
                  '${_compact(stats.totalVolume)} кг',
                  'ТОННАЖ',
                  _P.lime,
                ),
              if ((stats.byMetric['km'] ?? 0) > 0)
                _muscleMetric(
                  s,
                  '${stats.byMetric['km']!.toStringAsFixed(1)} км',
                  'ДИСТАНЦИЯ',
                  _P.blue,
                ),
              if ((stats.byMetric['rounds'] ?? 0) > 0)
                _muscleMetric(
                  s,
                  '${stats.byMetric['rounds']!.toStringAsFixed(0)}',
                  'РАУНДЫ',
                  _P.yellow,
                ),
              if ((stats.byMetric['sec'] ?? 0) > 0)
                _muscleMetric(
                  s,
                  _duration(stats.byMetric['sec']!),
                  'ВРЕМЯ',
                  _P.green,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _muscleMetric(
      _Scale s,
      String value,
      String label,
      Color color,
      ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: s(9),
        vertical: s(7),
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(s(9)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: GoogleFonts.inter(
              color: color,
              fontSize: s(10),
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(width: s(5)),
          Text(
            label,
            style: GoogleFonts.inter(
              color: color.withOpacity(0.7),
              fontSize: s(7),
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // EMPTY STATE
  // ==============================================================

  Widget _emptyInline(
      _Scale s,
      String title,
      String subtitle,
      ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: s(18),
        vertical: s(25),
      ),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(17)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        children: [
          Container(
            width: s(44),
            height: s(44),
            decoration: BoxDecoration(
              color: _P.lime.withOpacity(0.08),
              borderRadius: BorderRadius.circular(s(14)),
            ),
            child: const Icon(
              Icons.insights_rounded,
              color: _P.lime,
              size: 22,
            ),
          ),
          SizedBox(height: s(12)),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.manrope(
              color: _P.ink,
              fontSize: s(14),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: s(6)),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _P.muted,
              fontSize: s(10),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // NAVIGATION TO EXERCISE
  // ==============================================================

  void _openExercise(Exercise exercise) {
    HapticFeedback.selectionClick();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseDetailScreen(
          exercise: exercise,
          isDark: true,
        ),
      ),
    );
  }
}

// ================================================================
// SEARCH SHEET
// ================================================================

class _SearchSheet extends StatefulWidget {
  final ValueChanged<Exercise> onSelect;

  const _SearchSheet({
    required this.onSelect,
  });

  @override
  State<_SearchSheet> createState() => _SearchSheetState();
}

class _SearchSheetState extends State<_SearchSheet> {
  final TextEditingController _controller = TextEditingController();

  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<FitnessProvider>();

    final results = provider.exercises.where((exercise) {
      if (_query.isEmpty) return false;

      return exercise.name.toLowerCase().contains(_query) ||
          exercise.description.toLowerCase().contains(_query) ||
          exercise.muscleGroups.any(
                (muscle) =>
                muscle.displayName.toLowerCase().contains(_query),
          );
    }).toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        19,
        14,
        19,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.68,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 37,
                height: 4,
                decoration: BoxDecoration(
                  color: _P.line,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Найти упражнение',
              style: GoogleFonts.manrope(
                color: _P.ink,
                fontSize: 21,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.7,
              ),
            ),
            const SizedBox(height: 13),
            Container(
              decoration: BoxDecoration(
                color: _P.surface2,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _P.line),
              ),
              child: TextField(
                controller: _controller,
                autofocus: true,
                style: GoogleFonts.inter(
                  color: _P.ink,
                  fontSize: 13,
                ),
                cursorColor: _P.lime,
                onChanged: (value) {
                  setState(() {
                    _query = value.trim().toLowerCase();
                  });
                },
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _P.lime,
                  ),
                  hintText: 'Название или мышечная группа',
                  hintStyle: GoogleFonts.inter(
                    color: _P.muted,
                    fontSize: 11,
                  ),
                  border: InputBorder.none,
                ),
              ),
            ),
            const SizedBox(height: 15),
            Expanded(
              child: _query.isEmpty
                  ? Center(
                child: Text(
                  'Начни вводить название упражнения',
                  style: GoogleFonts.inter(
                    color: _P.muted,
                    fontSize: 11,
                  ),
                ),
              )
                  : results.isEmpty
                  ? Center(
                child: Text(
                  'Ничего не найдено',
                  style: GoogleFonts.inter(
                    color: _P.muted,
                    fontSize: 12,
                  ),
                ),
              )
                  : ListView.builder(
                physics: const BouncingScrollPhysics(),
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final exercise = results[index];

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 3,
                    ),
                    leading: _ExerciseImage(
                      exercise: exercise,
                      size: 42,
                    ),
                    title: Text(
                      exercise.name,
                      style: GoogleFonts.manrope(
                        color: _P.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      exercise.muscleGroups
                          .map((m) => m.displayName)
                          .join(', '),
                      style: GoogleFonts.inter(
                        color: _P.muted,
                        fontSize: 10,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      color: _P.muted,
                      size: 13,
                    ),
                    onTap: () => widget.onSelect(exercise),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// EXERCISE IMAGE
// ================================================================

class _ExerciseImage extends StatelessWidget {
  final Exercise exercise;
  final double size;

  const _ExerciseImage({
    required this.exercise,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final path = exercise.imageUrl;

    final color = exercise.muscleGroups.isNotEmpty
        ? exercise.muscleGroups.first.color
        : _P.lime;

    Widget fallback() {
      return Center(
        child: Text(
          exercise.exerciseType.emoji,
          style: TextStyle(
            fontSize: size * 0.43,
            height: 1,
          ),
        ),
      );
    }

    Widget image;

    if (path == null || path.isEmpty) {
      image = fallback();
    } else if (path.startsWith('assets/')) {
      image = Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      );
    } else if (path.startsWith('http://') ||
        path.startsWith('https://')) {
      image = CachedNetworkImage(
        imageUrl: path,
        fit: BoxFit.cover,
        placeholder: (_, __) => fallback(),
        errorWidget: (_, __, ___) => fallback(),
      );
    } else {
      image = Image.file(
        File(path),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback(),
      );
    }

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(
          color: color.withOpacity(0.22),
        ),
      ),
      child: image,
    );
  }
}

// ================================================================
// SPARKLINE PAINTER
// ================================================================

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;
  final Color background;
  final double normalizedRange;

  _SparklinePainter({
    required this.values,
    required this.color,
    required this.background,
    required this.normalizedRange,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final range = maxValue - minValue;

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);

      final normalized = range == 0
          ? 0.5
          : (values[i] - minValue) / range;

      final y = size.height -
          4 -
          normalized * (size.height - 8);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withOpacity(0.18),
            color.withOpacity(0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );

    final lastX = size.width;
    final lastNormalized = range == 0
        ? 0.5
        : (values.last - minValue) / range;

    final lastY = size.height -
        4 -
        lastNormalized * (size.height - 8);

    canvas.drawCircle(
      Offset(lastX, lastY),
      3,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.color != color ||
        oldDelegate.normalizedRange != normalizedRange;
  }
}

// ================================================================
// DATA MODELS — UI ONLY
// ================================================================

class _MetricData {
  final String label;
  final String value;
  final String description;
  final IconData icon;
  final Color color;

  const _MetricData(
      this.label,
      this.value,
      this.description,
      this.icon,
      this.color,
      );
}

class _RecordItem {
  final Exercise exercise;
  final ProgressRecord record;

  const _RecordItem(
      this.exercise,
      this.record,
      );
}

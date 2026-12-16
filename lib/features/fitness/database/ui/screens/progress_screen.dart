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
// ZAL PERFORMANCE — DESIGN SYSTEM v2
// ================================================================

class _P {
  static const bg = Color(0xFF070A08);
  static const surface = Color(0xFF10160F);
  static const surface2 = Color(0xFF161E17);
  static const surface3 = Color(0xFF1F2A20);

  static const ink = Color(0xFFF3F6F0);
  static const muted = Color(0xFF8B978D);
  static const faint = Color(0xFF56635A);
  static const line = Color(0xFF232F25);

  static const lime = Color(0xFFD4FF83);
  static const limeBright = Color(0xFFEFFF85);
  static const lime2 = Color(0xFFB7EA68);
  static const green = Color(0xFF8CD9B4);
  static const blue = Color(0xFF8EB8FF);
  static const orange = Color(0xFFFFB17A);
  static const rose = Color(0xFFFF8F9B);
  static const yellow = Color(0xFFF0D477);
  static const purple = Color(0xFFB79CFF);
  static const gold = Color(0xFFFFD561);
  static const silver = Color(0xFFC9D6DA);
  static const bronze = Color(0xFFE09F6B);
}

class _Scale {
  final double factor;

  _Scale(BuildContext context)
      : factor =
  (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.15);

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
  final TextEditingController _searchController = TextEditingController();

  String _query = '';
  String _volumeMetric = 'tonnage';

  final List<String> _tabNames = ['ОБЗОР', 'УПРАЖН.', 'ОБЪЁМ', 'МЫШЦЫ'];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);

    _searchController.addListener(() {
      if (!mounted) return;
      setState(() => _query = _searchController.text.trim().toLowerCase());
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

  ExerciseFormat _format(Exercise exercise) => exercise.resolveFormat();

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
        .where((e) => provider.getExerciseProgress(e.id).isNotEmpty)
        .toList();

    result.sort((a, b) => provider
        .getExerciseProgress(b.id)
        .length
        .compareTo(provider.getExerciseProgress(a.id).length));
    return result;
  }

  double _maxWeight(FitnessProvider provider) {
    double result = 0;
    for (final exercise in provider.exercises) {
      if (_format(exercise) != ExerciseFormat.setsReps) continue;
      for (final record in provider.getExerciseProgress(exercise.id)) {
        if (record.estimated1RM > result) result = record.estimated1RM;
      }
    }
    return result;
  }

  Map<DateTime, double> _dailyVolume(FitnessProvider provider) {
    final map = <DateTime, double>{};
    for (final exercise in provider.exercises) {
      if (_format(exercise) != ExerciseFormat.setsReps) continue;
      for (final record in provider.getExerciseProgress(exercise.id)) {
        final key =
        DateTime(record.date.year, record.date.month, record.date.day);
        map[key] = (map[key] ?? 0) + record.totalVolume;
      }
    }
    return map;
  }

  List<MapEntry<DateTime, double>> _sortedDailyVolume(FitnessProvider provider) {
    return _dailyVolume(provider).entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
  }

  int _computeStreak(FitnessProvider provider) {
    final days = _dailyVolume(provider).keys.toSet();
    if (days.isEmpty) return 0;

    final now = DateTime.now();
    DateTime cursor = DateTime(now.year, now.month, now.day);
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    int streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  // ==============================================================
  // BUILD
  // ==============================================================

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final s = _Scale(context);

    return Scaffold(
      backgroundColor: _P.bg,
      body: Stack(
        children: [
          // Ambient mesh background
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _MeshBackgroundPainter()),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _buildHeader(s, provider),
                _buildPillTabs(s),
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
        ],
      ),
    );
  }

  // ==============================================================
  // HEADER
  // ==============================================================

  Widget _buildHeader(_Scale s, FitnessProvider provider) {
    final streak = _computeStreak(provider);

    return Padding(
      padding: EdgeInsets.fromLTRB(s(18), s(12), s(18), s(10)),
      child: Row(
        children: [
          _glassCircle(
            s(40),
            onTap: () {
              HapticFeedback.selectionClick();
              Navigator.pop(context);
            },
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _P.ink,
              size: s(15),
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
                      width: s(15),
                      height: 2,
                      decoration: BoxDecoration(
                        color: _P.lime,
                        borderRadius: BorderRadius.circular(2),
                        boxShadow: [
                          BoxShadow(
                            color: _P.lime.withValues(alpha: 0.7),
                            blurRadius: 6,
                          ),
                        ],
                      ),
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
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [_P.ink, _P.lime2],
                  ).createShader(bounds),
                  child: Text(
                    'Твоя форма',
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontSize: s(23),
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (streak > 0) _streakBadge(s, streak),
          SizedBox(width: s(8)),
          _glassCircle(
            s(42),
            onTap: _showSearch,
            child: Icon(
              Icons.search_rounded,
              color: _P.ink,
              size: s(21),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassCircle(double size, {VoidCallback? onTap, Widget? child}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_P.surface2, _P.surface],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.06),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: _P.lime.withValues(alpha: 0.03),
              blurRadius: 20,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: child,
      ),
    );
  }

  Widget _streakBadge(_Scale s, int streak) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: s(10), vertical: s(7)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          colors: [
            _P.orange.withValues(alpha: 0.18),
            _P.rose.withValues(alpha: 0.12),
          ],
        ),
        border: Border.all(
          color: _P.orange.withValues(alpha: 0.35),
        ),
        boxShadow: [
          BoxShadow(
            color: _P.orange.withValues(alpha: 0.2),
            blurRadius: 14,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            color: _P.orange,
            size: s(14),
          ),
          SizedBox(width: s(4)),
          Text(
            '$streak',
            style: _Typography.numbers(
              GoogleFonts.manrope(
                color: _P.orange,
                fontSize: s(13),
                fontWeight: FontWeight.w900,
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
  // CUSTOM PILL TAB BAR
  // ==============================================================

  Widget _buildPillTabs(_Scale s) {
    return Padding(
      padding: EdgeInsets.fromLTRB(s(18), s(4), s(18), s(14)),
      child: AnimatedBuilder(
        animation: _tabs,
        builder: (context, _) {
          final idx = _tabs.index;
          return Container(
            padding: EdgeInsets.all(s(4)),
            decoration: BoxDecoration(
              color: _P.surface,
              borderRadius: BorderRadius.circular(s(15)),
              border: Border.all(color: _P.line),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: List.generate(_tabNames.length, (i) {
                final selected = i == idx;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _tabs.animateTo(i);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(vertical: s(10)),
                      decoration: BoxDecoration(
                        gradient: selected
                            ? const LinearGradient(
                          colors: [_P.lime, _P.lime2],
                        )
                            : null,
                        borderRadius: BorderRadius.circular(s(11)),
                        boxShadow: selected
                            ? [
                          BoxShadow(
                            color: _P.lime.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ]
                            : null,
                      ),
                      child: Text(
                        _tabNames[i],
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          color: selected ? _P.bg : _P.muted,
                          fontSize: s(9),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        },
      ),
    );
  }

  // ==============================================================
  // SHARED BUILDERS
  // ==============================================================

  Widget _sectionTitle(String title, String subtitle, {Widget? trailing}) {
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

  Widget _glassCard({
    required Widget child,
    EdgeInsetsGeometry? padding,
    double radius = 22,
    Gradient? gradient,
    Color? borderColor,
    bool glow = true,
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: gradient ??
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF171F19), Color(0xFF111713)],
            ),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
          if (glow)
            BoxShadow(
              color: _P.lime.withValues(alpha: 0.025),
              blurRadius: 26,
              spreadRadius: 1,
            ),
        ],
      ),
      child: child,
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
    final streak = _computeStreak(provider);

    final records = <_RecordItem>[];
    for (final exercise in provider.exercises) {
      final progress = provider.getExerciseProgress(exercise.id);
      if (progress.isEmpty) continue;
      if (_format(exercise) != ExerciseFormat.setsReps) continue;

      final best = progress
          .reduce((a, b) => a.estimated1RM > b.estimated1RM ? a : b);
      records.add(_RecordItem(exercise, best));
    }
    records.sort(
            (a, b) => b.record.estimated1RM.compareTo(a.record.estimated1RM));

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(18), s(5), s(18), s(35)),
      children: [
        _buildHero(s, totalVolume, totalSessions, exercises.length,
            maxWeight, days, streak),
        SizedBox(height: s(24)),
        _sectionTitle('Тренировочная динамика',
            'Суммарный силовой объём по дням'),
        SizedBox(height: s(12)),
        _buildOverviewChart(s, days),
        SizedBox(height: s(24)),
        _sectionTitle('Ключевые показатели', 'Твоя тренировочная статистика'),
        SizedBox(height: s(12)),
        _buildBentoMetrics(s, [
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
            maxWeight > 0 ? '${maxWeight.toStringAsFixed(0)} кг' : '—',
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
        ]),
        SizedBox(height: s(26)),
        Row(
          children: [
            Expanded(
              child: _sectionTitle(
                  'Личные результаты', 'Лучшие показатели 1RM'),
            ),
            if (records.isNotEmpty)
              GestureDetector(
                onTap: () => _tabs.animateTo(1),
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
          _buildRecordsShowcase(s, records),
        SizedBox(height: s(24)),
        _buildInsightFooter(s, exercises.length, totalSessions),
      ],
    );
  }

  // ==============================================================
  // HERO — cinematic top card
  // ==============================================================

  Widget _buildHero(
      _Scale s,
      double totalVolume,
      int sessions,
      int exerciseCount,
      double maxWeight,
      List<MapEntry<DateTime, double>> days,
      int streak,
      ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(s(28)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B2A1D), Color(0xFF0F1A13), Color(0xFF0B1512)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: _P.lime.withValues(alpha: 0.07),
            blurRadius: 40,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(s(28)),
        child: Stack(
          children: [
            // Background sparkline
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: s(140),
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HeroSparklinePainter(
                    values: days.map((e) => e.value).toList(),
                    color: _P.lime,
                  ),
                ),
              ),
            ),
            // Glow blob
            Positioned(
              right: -s(50),
              top: -s(60),
              child: Container(
                width: s(220),
                height: s(220),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _P.lime.withValues(alpha: 0.16),
                      _P.lime.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(s(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _eyebrow('TOTAL PERFORMANCE'),
                      const Spacer(),
                      if (streak > 0)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: s(9),
                            vertical: s(5),
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _P.lime.withValues(alpha: 0.18),
                                _P.lime.withValues(alpha: 0.06),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _P.lime.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.local_fire_department_rounded,
                                color: _P.lime,
                                size: s(12),
                              ),
                              SizedBox(width: s(4)),
                              Text(
                                '$streak D STREAK',
                                style: GoogleFonts.inter(
                                  color: _P.lime,
                                  fontSize: s(8),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: s(26)),
                  Text(
                    'Суммарный объём',
                    style: GoogleFonts.inter(
                      color: _P.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: s(5)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [_P.limeBright, _P.lime2],
                            ).createShader(bounds),
                            child: Text(
                              _compact(totalVolume),
                              style: _Typography.numbers(
                                GoogleFonts.manrope(
                                  color: Colors.white,
                                  fontSize: s(58),
                                  fontWeight: FontWeight.w900,
                                  height: 0.95,
                                  letterSpacing: -3,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(left: s(8), bottom: s(10)),
                        child: Text(
                          'КГ',
                          style: GoogleFonts.inter(
                            color: _P.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: s(22)),
                  _buildHeroChips(s, sessions, exerciseCount, maxWeight),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroChips(
      _Scale s, int sessions, int exerciseCount, double maxWeight) {
    return Row(
      children: [
        Expanded(
          child: _heroChip(
            s,
            '${sessions}',
            'ЗАПИСЕЙ',
            Icons.bolt_rounded,
            _P.blue,
          ),
        ),
        SizedBox(width: s(8)),
        Expanded(
          child: _heroChip(
            s,
            '$exerciseCount',
            'УПРАЖН.',
            Icons.fitness_center_rounded,
            _P.lime,
          ),
        ),
        SizedBox(width: s(8)),
        Expanded(
          child: _heroChip(
            s,
            maxWeight > 0 ? maxWeight.toStringAsFixed(0) : '—',
            '1RM КГ',
            Icons.trending_up_rounded,
            _P.green,
          ),
        ),
      ],
    );
  }

  Widget _heroChip(
      _Scale s, String value, String label, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: s(10), vertical: s(11)),
      decoration: BoxDecoration(
        color: _P.bg.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(s(14)),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: s(12)),
              SizedBox(width: s(5)),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: _P.muted,
                    fontSize: s(7.5),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: s(4)),
          Text(
            value,
            style: _Typography.numbers(
              GoogleFonts.manrope(
                color: _P.ink,
                fontSize: s(19),
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // CHART — glowing fl_chart
  // ==============================================================

  Widget _buildOverviewChart(
      _Scale s, List<MapEntry<DateTime, double>> days) {
    if (days.length < 2) {
      return _emptyInline(
        s,
        'Недостаточно данных',
        'Для построения графика нужны минимум две записи.',
      );
    }

    final maxValue = days.map((e) => e.value).fold<double>(0, math.max);
    final spots = <FlSpot>[];
    for (int i = 0; i < days.length; i++) {
      spots.add(FlSpot(i.toDouble(), days[i].value));
    }

    return _glassCard(
      padding: EdgeInsets.fromLTRB(s(15), s(16), s(15), s(13)),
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
                    style: _Typography.numbers(
                      GoogleFonts.manrope(
                        color: _P.ink,
                        fontSize: s(23),
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                width: s(38),
                height: s(38),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      _P.lime.withValues(alpha: 0.15),
                      _P.lime.withValues(alpha: 0.05),
                    ],
                  ),
                  border: Border.all(
                    color: _P.lime.withValues(alpha: 0.25),
                  ),
                ),
                child: Icon(
                  Icons.show_chart_rounded,
                  color: _P.lime,
                  size: s(18),
                ),
              ),
            ],
          ),
          SizedBox(height: s(20)),
          SizedBox(
            height: s(150),
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: maxValue <= 0 ? 1 : maxValue * 1.2,
                minX: 0,
                maxX: (days.length - 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxValue > 0 ? maxValue / 3 : 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: _P.line.withValues(alpha: 0.6),
                    strokeWidth: 0.6,
                    dashArray: [4, 4],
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
                      interval: math.max(1, (days.length / 4).ceil())
                          .toDouble(),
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
                    curveSmoothness: 0.35,
                    barWidth: 3.5,
                    isStrokeCapRound: true,
                    gradient: LinearGradient(
                      colors: [_P.lime2, _P.limeBright],
                    ),
                    shadow: Shadow(
                      color: _P.lime.withValues(alpha: 0.55),
                      blurRadius: 14,
                      offset: const Offset(0, 3),
                    ),
                    dotData: FlDotData(
                      show: spots.length < 12,
                      getDotPainter: (_, __, ___, ____) =>
                          FlDotCirclePainter(
                            radius: 4,
                            color: _P.limeBright,
                            strokeWidth: 2.5,
                            strokeColor: _P.surface,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _P.lime.withValues(alpha: 0.28),
                          _P.lime.withValues(alpha: 0.08),
                          _P.lime.withValues(alpha: 0.00),
                        ],
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => _P.surface3,
                    tooltipRoundedRadius: 12,
                    tooltipPadding: EdgeInsets.symmetric(
                      horizontal: s(10),
                      vertical: s(8),
                    ),
                    getTooltipItems: (touched) {
                      return touched.map((spot) {
                        final index = spot.x.toInt();
                        return LineTooltipItem(
                          '${_compact(spot.y)} кг\n',
                          GoogleFonts.manrope(
                            color: _P.lime,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                          children: [
                            TextSpan(
                              text: index >= 0 && index < days.length
                                  ? _date(days[index].key)
                                  : '',
                              style: GoogleFonts.inter(
                                color: _P.muted,
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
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
  // BENTO METRIC GRID — asymmetric
  // ==============================================================

  Widget _buildBentoMetrics(_Scale s, List<_MetricData> metrics) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(flex: 3, child: _featuredMetric(s, metrics[0])),
            SizedBox(width: s(9)),
            Expanded(flex: 2, child: _compactMetric(s, metrics[1])),
          ],
        ),
        SizedBox(height: s(9)),
        Row(
          children: [
            Expanded(flex: 2, child: _compactMetric(s, metrics[2])),
            SizedBox(width: s(9)),
            Expanded(flex: 3, child: _featuredMetric(s, metrics[3])),
          ],
        ),
      ],
    );
  }

  Widget _featuredMetric(_Scale s, _MetricData item) {
    return Container(
      height: s(140),
      padding: EdgeInsets.all(s(15)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(s(20)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            item.color.withValues(alpha: 0.14),
            item.color.withValues(alpha: 0.04),
            _P.surface,
          ],
          stops: const [0.0, 0.4, 1.0],
        ),
        border: Border.all(color: item.color.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: item.color.withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: s(30),
                height: s(30),
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(s(9)),
                ),
                child: Icon(item.icon, color: item.color, size: s(16)),
              ),
              const Spacer(),
              Container(
                width: s(6),
                height: s(6),
                decoration: BoxDecoration(
                  color: item.color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: item.color.withValues(alpha: 0.7),
                      blurRadius: 8,
                    ),
                  ],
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
                fontSize: s(25),
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
          ),
          SizedBox(height: s(3)),
          Text(
            item.label,
            style: GoogleFonts.inter(
              color: item.color,
              fontSize: s(8),
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _compactMetric(_Scale s, _MetricData item) {
    return Container(
      height: s(140),
      padding: EdgeInsets.all(s(14)),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(20)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(item.icon, color: item.color, size: s(17)),
          const Spacer(),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _Typography.numbers(
              GoogleFonts.manrope(
                color: _P.ink,
                fontSize: s(17),
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
              ),
            ),
          ),
          SizedBox(height: s(2)),
          Text(
            item.label,
            style: GoogleFonts.inter(
              color: item.color,
              fontSize: s(7.5),
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          SizedBox(height: s(3)),
          Text(
            item.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: _P.muted,
              fontSize: s(8.5),
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // RECORDS — featured #1 + compact list
  // ==============================================================

  Widget _buildRecordsShowcase(_Scale s, List<_RecordItem> records) {
    final featured = records.first;
    final rest = records.skip(1).take(3).toList();

    return Column(
      children: [
        _featuredRecord(s, featured),
        if (rest.isNotEmpty) SizedBox(height: s(9)),
        ...rest.map((r) => _compactRecord(s, r)),
      ],
    );
  }

  Widget _featuredRecord(_Scale s, _RecordItem item) {
    final exercise = item.exercise;
    final record = item.record;

    return GestureDetector(
      onTap: () => _openExercise(exercise),
      child: Container(
        padding: EdgeInsets.all(s(16)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(s(20)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _P.gold.withValues(alpha: 0.18),
              _P.gold.withValues(alpha: 0.05),
              _P.surface,
            ],
            stops: const [0.0, 0.45, 1.0],
          ),
          border: Border.all(
            color: _P.gold.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: _P.gold.withValues(alpha: 0.15),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Stack(
              children: [
                _ExerciseImage(exercise: exercise, size: s(60)),
                Positioned(
                  top: -s(8),
                  right: -s(8),
                  child: Container(
                    padding: EdgeInsets.all(s(5)),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [_P.gold, _P.orange],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _P.gold.withValues(alpha: 0.6),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.emoji_events_rounded,
                      color: _P.bg,
                      size: s(12),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(width: s(14)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ЛИЧНЫЙ РЕКОРД',
                    style: GoogleFonts.inter(
                      color: _P.gold,
                      fontSize: s(8),
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  SizedBox(height: s(4)),
                  Text(
                    exercise.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      color: _P.ink,
                      fontSize: s(15),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: s(4)),
                  Text(
                    'Установлен ${_date(record.date)}',
                    style: GoogleFonts.inter(
                      color: _P.muted,
                      fontSize: s(10),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: s(10)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [_P.gold, _P.orange],
                  ).createShader(bounds),
                  child: Text(
                    record.estimated1RM.toStringAsFixed(0),
                    style: _Typography.numbers(
                      GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: s(28),
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.2,
                      ),
                    ),
                  ),
                ),
                Text(
                  'КГ 1RM',
                  style: GoogleFonts.inter(
                    color: _P.gold,
                    fontSize: s(8),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _compactRecord(_Scale s, _RecordItem item) {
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
            _ExerciseImage(exercise: exercise, size: s(44)),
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
                  SizedBox(height: s(3)),
                  Text(
                    _date(record.date),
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
                  style: _Typography.numbers(
                    GoogleFonts.manrope(
                      color: _P.lime,
                      fontSize: s(16),
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                _eyebrow('1RM', color: _P.muted),
              ],
            ),
            SizedBox(width: s(6)),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: _P.faint,
              size: s(11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightFooter(_Scale s, int exercises, int sessions) {
    return _glassCard(
      padding: EdgeInsets.all(s(16)),
      child: Row(
        children: [
          Container(
            width: s(38),
            height: s(38),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _P.lime.withValues(alpha: 0.18),
                  _P.lime.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(s(12)),
              border: Border.all(
                color: _P.lime.withValues(alpha: 0.25),
              ),
            ),
            child: Icon(
              Icons.insights_rounded,
              color: _P.lime,
              size: s(18),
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
      padding: EdgeInsets.fromLTRB(s(18), s(7), s(18), s(30)),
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
                s, exercise, progress, summary, format, accent);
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
          hintStyle: GoogleFonts.inter(color: _P.muted, fontSize: s(12)),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: _P.muted,
            size: s(19),
          ),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
            onPressed: () => _searchController.clear(),
            icon: const Icon(
              Icons.close_rounded,
              color: _P.muted,
              size: 17,
            ),
          )
              : null,
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: s(13)),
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
                _ExerciseImage(exercise: exercise, size: s(49)),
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
                          : primaryValue
                          .toStringAsFixed(unit == 'КМ' ? 2 : 0))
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
                Expanded(child: _buildSparkline(s, values, accent)),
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

  Widget _buildSparkline(_Scale s, List<double> values, Color color) {
    if (values.length < 2) {
      return Row(
        children: [
          Container(
            width: s(5),
            height: s(5),
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: s(6)),
          Text(
            'Недостаточно точек для графика',
            style: GoogleFonts.inter(color: _P.faint, fontSize: s(9)),
          ),
        ],
      );
    }

    final maxValue = values.reduce(math.max);
    final minValue = values.reduce(math.min);

    return SizedBox(
      height: s(30),
      child: CustomPaint(
        painter: _SparklinePainter(
          values: values,
          color: color,
          background: _P.line,
          normalizedRange: maxValue - minValue,
        ),
        size: Size.infinite,
      ),
    );
  }

  // ==============================================================
  // VOLUME — podium + leaderboard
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
    entries
        .sort((a, b) => metricValue(b.value).compareTo(metricValue(a.value)));

    final total = entries.fold<double>(
      0,
          (sum, entry) => sum + metricValue(entry.value),
    );

    final metricLabel = switch (_volumeMetric) {
      'km' => 'КИЛОМЕТРЫ',
      'rounds' => 'РАУНДЫ',
      'sec' => 'ВРЕМЯ',
      'reps' => 'ПОВТОРЕНИЯ',
      _ => 'КИЛОГРАММЫ',
    };

    Exercise findExercise(String id) {
      return provider.exercises.firstWhere(
            (e) => e.id == id,
        orElse: () => Exercise(id: '', name: 'Удалено'),
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(s(18), s(7), s(18), s(30)),
      children: [
        _sectionTitle(
            'Тренировочный объём', 'Распределение выполненной работы'),
        SizedBox(height: s(17)),
        _buildVolumeHero(s, total, entries.length, metricLabel),
        SizedBox(height: s(19)),
        _eyebrow('ВЫБЕРИ МЕТРИКУ'),
        SizedBox(height: s(9)),
        _buildMetricSelector(s),
        SizedBox(height: s(23)),
        if (entries.isEmpty)
          _emptyInline(
            s,
            'Нет данных по этой метрике',
            'Выбери другую метрику или добавь результаты тренировок.',
          )
        else ...[
          if (entries.length >= 1)
            _buildPodium(s, entries.take(3).toList(), metricValue,
                findExercise, metricLabel),
          if (entries.length > 3) ...[
            SizedBox(height: s(20)),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Остальные',
                    style: GoogleFonts.manrope(
                      color: _P.ink,
                      fontSize: s(16),
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                _eyebrow(metricLabel, color: _P.lime),
              ],
            ),
            SizedBox(height: s(12)),
            ...entries.skip(3).toList().asMap().entries.map((indexed) {
              final entry = indexed.value;
              final exercise = findExercise(entry.key);
              final value = metricValue(entry.value);
              final maxValue = metricValue(entries.first.value);
              final ratio = maxValue > 0 ? value / maxValue : 0.0;
              return _buildVolumeRow(s, indexed.key + 4, exercise, value,
                  ratio, metricLabel);
            }),
          ],
        ],
      ],
    );
  }

  Widget _buildVolumeHero(_Scale s, double total, int count, String label) {
    return Container(
      padding: EdgeInsets.all(s(20)),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(s(24)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B2A1D), Color(0xFF0F1A13)],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: _P.lime.withValues(alpha: 0.05),
            blurRadius: 30,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _eyebrow('TOTAL WORK'),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: s(9),
                  vertical: s(5),
                ),
                decoration: BoxDecoration(
                  color: _P.lime.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _P.lime.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  '$count УПР.',
                  style: GoogleFonts.inter(
                    color: _P.lime,
                    fontSize: s(8),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: s(14)),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [_P.limeBright, _P.lime2],
            ).createShader(bounds),
            child: Text(
              _compact(total),
              style: _Typography.numbers(
                GoogleFonts.manrope(
                  color: Colors.white,
                  fontSize: s(46),
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2.2,
                  height: 1,
                ),
              ),
            ),
          ),
          SizedBox(height: s(5)),
          Text(
            label,
            style: GoogleFonts.inter(
              color: _P.muted,
              fontSize: s(9),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.3,
            ),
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
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(right: s(7)),
              padding: EdgeInsets.symmetric(
                horizontal: s(14),
                vertical: s(10),
              ),
              decoration: BoxDecoration(
                gradient: selected
                    ? const LinearGradient(colors: [_P.lime, _P.lime2])
                    : null,
                color: selected ? null : _P.surface,
                borderRadius: BorderRadius.circular(s(11)),
                border: Border.all(
                  color: selected ? _P.lime : _P.line,
                ),
                boxShadow: selected
                    ? [
                  BoxShadow(
                    color: _P.lime.withValues(alpha: 0.35),
                    blurRadius: 12,
                  ),
                ]
                    : null,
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

  // ==============================================================
  // PODIUM
  // ==============================================================

  Widget _buildPodium(
      _Scale s,
      List<MapEntry<String, ExerciseTonnageInfo>> top,
      double Function(ExerciseTonnageInfo) metricValue,
      Exercise Function(String) findExercise,
      String label,
      ) {
    // Order for visual: 2nd, 1st, 3rd
    final first = top.isNotEmpty ? top[0] : null;
    final second = top.length > 1 ? top[1] : null;
    final third = top.length > 2 ? top[2] : null;

    final maxValue = first != null ? metricValue(first.value) : 0.0;

    return SizedBox(
      height: s(255),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (second != null)
            Expanded(
              child: _podiumColumn(
                s,
                2,
                findExercise(second.key),
                metricValue(second.value),
                maxValue > 0 ? metricValue(second.value) / maxValue : 0,
                0.70,
                _P.silver,
                label,
              ),
            ),
          SizedBox(width: s(6)),
          if (first != null)
            Expanded(
              child: _podiumColumn(
                s,
                1,
                findExercise(first.key),
                metricValue(first.value),
                maxValue > 0 ? metricValue(first.value) / maxValue : 0,
                1.0,
                _P.gold,
                label,
              ),
            ),
          SizedBox(width: s(6)),
          if (third != null)
            Expanded(
              child: _podiumColumn(
                s,
                3,
                findExercise(third.key),
                metricValue(third.value),
                maxValue > 0 ? metricValue(third.value) / maxValue : 0,
                0.55,
                _P.bronze,
                label,
              ),
            ),
        ],
      ),
    );
  }

  Widget _podiumColumn(
      _Scale s,
      int rank,
      Exercise exercise,
      double value,
      double ratio,
      double heightFactor,
      Color medalColor,
      String label,
      ) {
    final barHeight = s(120) * heightFactor;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (rank == 1)
          Icon(
            Icons.emoji_events_rounded,
            color: medalColor,
            size: s(19),
          ),
        SizedBox(height: s(6)),
        _ExerciseImage(exercise: exercise, size: s(42)),
        SizedBox(height: s(8)),
        SizedBox(
          height: s(28),
          child: Text(
            exercise.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              color: _P.ink,
              fontSize: s(10),
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
        ),
        SizedBox(height: s(4)),
        Text(
          _compact(value),
          style: _Typography.numbers(
            GoogleFonts.manrope(
              color: medalColor,
              fontSize: s(16),
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
        ),
        SizedBox(height: s(8)),
        Container(
          width: double.infinity,
          height: barHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                medalColor.withValues(alpha: 0.35),
                medalColor.withValues(alpha: 0.08),
              ],
            ),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(s(10)),
            ),
            border: Border.all(
              color: medalColor.withValues(alpha: 0.45),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: medalColor.withValues(alpha: 0.3),
                blurRadius: 14,
              ),
            ],
          ),
          alignment: Alignment.topCenter,
          padding: EdgeInsets.only(top: s(8)),
          child: Container(
            width: s(22),
            height: s(22),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: medalColor,
              boxShadow: [
                BoxShadow(
                  color: medalColor.withValues(alpha: 0.7),
                  blurRadius: 10,
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text(
              '$rank',
              style: GoogleFonts.manrope(
                color: _P.bg,
                fontSize: s(11),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVolumeRow(
      _Scale s,
      int rank,
      Exercise exercise,
      double value,
      double ratio,
      String label,
      ) {
    final color = exercise.id.isEmpty ? _P.muted : _exerciseColor(exercise);

    return Container(
      margin: EdgeInsets.only(bottom: s(8)),
      padding: EdgeInsets.all(s(12)),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(15)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: s(22),
                child: Text(
                  rank.toString().padLeft(2, '0'),
                  style: GoogleFonts.manrope(
                    color: _P.faint,
                    fontSize: s(12),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (exercise.id.isNotEmpty)
                _ExerciseImage(exercise: exercise, size: s(38))
              else
                Container(
                  width: s(38),
                  height: s(38),
                  decoration: BoxDecoration(
                    color: _P.surface3,
                    borderRadius: BorderRadius.circular(s(10)),
                  ),
                  child: const Icon(
                    Icons.fitness_center_rounded,
                    color: _P.muted,
                    size: 16,
                  ),
                ),
              SizedBox(width: s(11)),
              Expanded(
                child: Text(
                  exercise.name,
                  maxLines: 1,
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
                style: _Typography.numbers(
                  GoogleFonts.manrope(
                    color: color,
                    fontSize: s(15),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: s(9)),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: s(4), color: _P.line),
                FractionallySizedBox(
                  widthFactor: ratio.clamp(0.0, 1.0),
                  child: Container(
                    height: s(4),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.6),
                          blurRadius: 6,
                        ),
                      ],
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
  // MUSCLES — radial rings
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
    }).toList();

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
      padding: EdgeInsets.fromLTRB(s(18), s(7), s(18), s(30)),
      children: [
        _sectionTitle(
            'Мышечный баланс', 'Распределение тренировочной нагрузки'),
        SizedBox(height: s(17)),
        _buildMuscleHero(s, muscles.length, totalWorkouts),
        SizedBox(height: s(22)),
        if (muscles.isNotEmpty) ...[
          _eyebrow('ТОП АКТИВНЫХ'),
          SizedBox(height: s(12)),
          _buildMuscleRingGrid(s, muscles, muscleMap, score, maxScore),
          SizedBox(height: s(22)),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Детально',
                  style: GoogleFonts.manrope(
                    color: _P.ink,
                    fontSize: s(16),
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
              _eyebrow('ALL TIME'),
            ],
          ),
          SizedBox(height: s(12)),
        ],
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
            final ratio = maxScore > 0 ? currentScore / maxScore : 0.0;
            return _buildMuscleRow(s, index + 1, muscle, stats, ratio);
          }),
      ],
    );
  }

  Widget _buildMuscleHero(_Scale s, int muscleCount, int workouts) {
    return _glassCard(
      padding: EdgeInsets.all(s(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _eyebrow('MUSCLE INTELLIGENCE'),
          SizedBox(height: s(16)),
          Row(
            children: [
              Expanded(
                child: _heroMetric(s, '$muscleCount', 'АКТИВНЫХ ГРУПП', _P.lime),
              ),
              Container(height: s(38), width: 1, color: _P.line),
              SizedBox(width: s(16)),
              Expanded(
                child: _heroMetric(s, '$workouts', 'ЗАПИСЕЙ', _P.blue),
              ),
            ],
          ),
          SizedBox(height: s(14)),
          Container(height: 1, color: _P.line),
          SizedBox(height: s(12)),
          Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: _P.muted, size: 15),
              SizedBox(width: s(7)),
              Expanded(
                child: Text(
                  'Нагрузка учитывает доступные метрики. Разные единицы не являются прямым сравнением силы мышц.',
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

  Widget _heroMetric(
      _Scale s, String value, String label, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: _Typography.numbers(
            GoogleFonts.manrope(
              color: color,
              fontSize: s(24),
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
        ),
        SizedBox(height: s(3)),
        Text(
          label,
          style: GoogleFonts.inter(
            color: _P.muted,
            fontSize: s(8),
            fontWeight: FontWeight.w900,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }

  Widget _buildMuscleRingGrid(
      _Scale s,
      List<MuscleGroup> muscles,
      Map<MuscleGroup, MuscleTonnageInfo> muscleMap,
      double Function(MuscleGroup) score,
      double maxScore,
      ) {
    final top = muscles.take(6).toList();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: top.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: s(10),
        mainAxisSpacing: s(10),
        mainAxisExtent: s(126),
      ),
      itemBuilder: (context, i) {
        final muscle = top[i];
        final stats = muscleMap[muscle]!;
        final ratio = maxScore > 0 ? score(muscle) / maxScore : 0.0;
        return _muscleRingCard(s, muscle, stats, ratio);
      },
    );
  }

  Widget _muscleRingCard(
      _Scale s, MuscleGroup muscle, MuscleTonnageInfo stats, double ratio) {
    final color = muscle.color;
    final size = s(64);

    return Container(
      padding: EdgeInsets.symmetric(vertical: s(11), horizontal: s(8)),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(16)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(size, size),
                  painter: _RadialRingPainter(
                    progress: ratio,
                    color: color,
                    trackColor: _P.line,
                    strokeWidth: s(6),
                  ),
                ),
                Text(
                  muscle.emoji,
                  style: TextStyle(fontSize: s(22), height: 1),
                ),
              ],
            ),
          ),
          SizedBox(height: s(8)),
          Text(
            muscle.displayName,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              color: _P.ink,
              fontSize: s(10),
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: s(2)),
          Text(
            '${(ratio * 100).round()}%',
            style: _Typography.numbers(
              GoogleFonts.inter(
                color: color,
                fontSize: s(9),
                fontWeight: FontWeight.w900,
              ),
            ),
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
        borderRadius: BorderRadius.circular(s(18)),
        border: Border.all(color: _P.line),
      ),
      child: Row(
        children: [
          SizedBox(
            width: s(42),
            height: s(42),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(s(42), s(42)),
                  painter: _RadialRingPainter(
                    progress: ratio,
                    color: color,
                    trackColor: _P.line,
                    strokeWidth: s(4),
                  ),
                ),
                Text(
                  muscle.emoji,
                  style: TextStyle(fontSize: s(16), height: 1),
                ),
              ],
            ),
          ),
          SizedBox(width: s(13)),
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
                Wrap(
                  spacing: s(6),
                  runSpacing: s(4),
                  children: [
                    if (stats.totalVolume > 0)
                      _muscleChip(
                          s, '${_compact(stats.totalVolume)} кг', _P.lime),
                    if ((stats.byMetric['km'] ?? 0) > 0)
                      _muscleChip(
                          s,
                          '${stats.byMetric['km']!.toStringAsFixed(1)} км',
                          _P.blue),
                    if ((stats.byMetric['rounds'] ?? 0) > 0)
                      _muscleChip(
                          s,
                          '${stats.byMetric['rounds']!.toStringAsFixed(0)} р.',
                          _P.yellow),
                    if ((stats.byMetric['sec'] ?? 0) > 0)
                      _muscleChip(
                          s, _duration(stats.byMetric['sec']!), _P.green),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: s(10)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${(ratio * 100).round()}%',
                style: _Typography.numbers(
                  GoogleFonts.manrope(
                    color: color,
                    fontSize: s(18),
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '${stats.totalWorkouts} ЗАП.',
                style: GoogleFonts.inter(
                  color: _P.muted,
                  fontSize: s(7.5),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _muscleChip(_Scale s, String text, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: s(7),
        vertical: s(4),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(s(6)),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          color: color,
          fontSize: s(9),
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  // ==============================================================
  // EMPTY STATE
  // ==============================================================

  Widget _emptyInline(_Scale s, String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: s(18),
        vertical: s(25),
      ),
      decoration: BoxDecoration(
        color: _P.surface,
        borderRadius: BorderRadius.circular(s(18)),
        border: Border.all(color: _P.line),
      ),
      child: Column(
        children: [
          Container(
            width: s(48),
            height: s(48),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  _P.lime.withValues(alpha: 0.14),
                  _P.lime.withValues(alpha: 0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(s(15)),
              border: Border.all(
                color: _P.lime.withValues(alpha: 0.2),
              ),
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
// MESH BACKGROUND PAINTER
// ================================================================

class _MeshBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Top-right lime glow
    _glow(
      canvas,
      Offset(size.width * 0.9, -size.height * 0.05),
      size.width * 0.65,
      _P.lime.withValues(alpha: 0.055),
    );
    // Left-mid blue glow
    _glow(
      canvas,
      Offset(-size.width * 0.1, size.height * 0.35),
      size.width * 0.7,
      _P.blue.withValues(alpha: 0.035),
    );
    // Bottom-right green glow
    _glow(
      canvas,
      Offset(size.width * 0.95, size.height * 0.9),
      size.width * 0.6,
      _P.green.withValues(alpha: 0.04),
    );
  }

  void _glow(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ================================================================
// HERO SPARKLINE PAINTER
// ================================================================

class _HeroSparklinePainter extends CustomPainter {
  final List<double> values;
  final Color color;

  _HeroSparklinePainter({required this.values, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final maxValue = values.reduce(math.max);
    if (maxValue <= 0) return;

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final normalized = values[i] / maxValue;
      final y = size.height - normalized * (size.height * 0.85);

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
            color.withValues(alpha: 0.16),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.22)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HeroSparklinePainter old) =>
      old.values != values || old.color != color;
}

// ================================================================
// RADIAL RING PAINTER
// ================================================================

class _RadialRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  _RadialRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;

    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    // Progress arc
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Glow
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 1.8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // Arc
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RadialRingPainter old) =>
      old.progress != progress ||
          old.color != color ||
          old.strokeWidth != strokeWidth;
}

// ================================================================
// SEARCH SHEET
// ================================================================

class _SearchSheet extends StatefulWidget {
  final ValueChanged<Exercise> onSelect;

  const _SearchSheet({required this.onSelect});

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
                  (m) => m.displayName.toLowerCase().contains(_query));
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
                style: GoogleFonts.inter(color: _P.ink, fontSize: 13),
                cursorColor: _P.lime,
                onChanged: (value) {
                  setState(() => _query = value.trim().toLowerCase());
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
                    contentPadding:
                    const EdgeInsets.symmetric(vertical: 3),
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

  const _ExerciseImage({required this.exercise, required this.size});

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
          style: TextStyle(fontSize: size * 0.43, height: 1),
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
    } else if (path.startsWith('http://') || path.startsWith('https://')) {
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
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.25),
        border: Border.all(color: color.withValues(alpha: 0.22)),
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
      final normalized =
      range == 0 ? 0.5 : (values[i] - minValue) / range;
      final y = size.height - 4 - normalized * (size.height - 8);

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
            color.withValues(alpha: 0.18),
            color.withValues(alpha: 0),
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
    final lastNormalized =
    range == 0 ? 0.5 : (values.last - minValue) / range;
    final lastY = size.height - 4 - lastNormalized * (size.height - 8);

    canvas.drawCircle(
      Offset(lastX, lastY),
      3.5,
      Paint()
        ..color = color.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(Offset(lastX, lastY), 3, Paint()..color = color);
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
      this.label, this.value, this.description, this.icon, this.color);
}

class _RecordItem {
  final Exercise exercise;
  final ProgressRecord record;

  const _RecordItem(this.exercise, this.record);
}
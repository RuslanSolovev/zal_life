// features/fitness/database/ui/screens/progress_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки, editorial-заголовки,
//   тёмные листы и диалоги.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/helpers.dart';
import '../../../providers/fitness_provider.dart';
import 'exercise_detail_screen.dart';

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

class _R {
  final double scale;
  _R(BuildContext context)
      : scale = (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2);
  double s(double v) => v * scale;
  double fs(double v) => v * scale;
}

class _Num {
  static const _feat = <FontFeature>[FontFeature.tabularFigures()];
  static TextStyle t(TextStyle base) => base.copyWith(fontFeatures: _feat);
}

// ═══════════════════════════════════════════════════════════════════
//  EXERCISE IMAGE HELPERS
// ═══════════════════════════════════════════════════════════════════
class _ExerciseThumb extends StatelessWidget {
  final Exercise exercise;
  final double size;
  final double radius;
  final Color? accentOverride;

  const _ExerciseThumb({
    required this.exercise,
    required this.size,
    this.radius = 14,
    this.accentOverride,
  });

  Color get _accent => accentOverride ??
      (exercise.muscleGroups.isNotEmpty
          ? exercise.muscleGroups.first.color
          : _Zal.limeDark);

  Widget _fallback() {
    return Center(
      child: Text(
        exercise.exerciseType.emoji,
        style: TextStyle(fontSize: size * 0.45, height: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage =
        exercise.imageUrl != null && exercise.imageUrl!.isNotEmpty;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: hasImage ? _Zal.forest2 : _accent.withOpacity(0.14),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
            color: hasImage ? _Zal.line : _accent.withOpacity(0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasImage
          ? _AppImage(
          path: exercise.imageUrl,
          fit: BoxFit.cover,
          fallback: _fallback())
          : _fallback(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  SCREEN
// ═══════════════════════════════════════════════════════════════════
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
  late TabController _tabController;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  List<Exercise> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final provider = context.read<FitnessProvider>();
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      _searchQuery = query;
      _isSearching = query.isNotEmpty;
      if (query.isEmpty) {
        _searchResults = [];
      } else {
        _searchResults = provider.exercises
            .where((e) =>
        e.name.toLowerCase().contains(query) ||
            e.description.toLowerCase().contains(query) ||
            e.muscleGroups
                .any((m) => m.displayName.toLowerCase().contains(query)))
            .toList();
      }
    });
  }

  ExerciseFormat _formatFor(Exercise ex) => ex.resolveFormat();

  String _formatChartValue(double v, String unit) {
    if (unit == 'сек') {
      if (v >= 60) return '${(v / 60).toStringAsFixed(1)} мин';
      return '${v.toStringAsFixed(0)} с';
    }
    if (unit == 'км') return '${v.toStringAsFixed(2)} км';
    if (unit == 'кг') return '${v.toStringAsFixed(0)} кг';
    if (unit == 'раунд') return '${v.toStringAsFixed(0)} р.';
    return '${v.toStringAsFixed(0)} $unit';
  }

  String _fmtBoxValue(double v, String unit) {
    if (unit == 'сек') {
      if (v >= 3600) return '${(v / 3600).toStringAsFixed(1)} ч';
      if (v >= 60) return '${(v / 60).toStringAsFixed(0)} мин';
      return '${v.toStringAsFixed(0)} с';
    }
    if (unit == 'км') return '${v.toStringAsFixed(2)} км';
    if (unit == 'кг') return '${v.toStringAsFixed(0)} кг';
    if (unit == 'раунд') return '${v.toStringAsFixed(0)}';
    return v.toStringAsFixed(0);
  }

  TrendLine _computeTrend(
      List<ProgressRecord> progress,
      double Function(ProgressRecord) extractor,
      ) {
    if (progress.length < 2) {
      return TrendLine(slope: 0, intercept: 0, confidence: 0);
    }
    final n = progress.length;
    final firstDate = progress.first.date;
    final xs = <double>[];
    final ys = <double>[];
    for (final r in progress) {
      xs.add(r.date.difference(firstDate).inDays.toDouble());
      ys.add(extractor(r));
    }
    double sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;
    for (int i = 0; i < n; i++) {
      sumX += xs[i];
      sumY += ys[i];
      sumXY += xs[i] * ys[i];
      sumX2 += xs[i] * xs[i];
    }
    final denom = n * sumX2 - sumX * sumX;
    if (denom == 0) {
      return TrendLine(slope: 0, intercept: sumY / n, confidence: 0);
    }
    final slope = (n * sumXY - sumX * sumY) / denom;
    final intercept = (sumY - slope * sumX) / n;
    final yMean = sumY / n;
    double ssRes = 0, ssTot = 0;
    for (int i = 0; i < n; i++) {
      final pred = slope * xs[i] + intercept;
      ssRes += (ys[i] - pred) * (ys[i] - pred);
      ssTot += (ys[i] - yMean) * (ys[i] - yMean);
    }
    final r2 = ssTot > 0 ? 1 - ssRes / ssTot : 0.0;
    return TrendLine(slope: slope, intercept: intercept, confidence: r2);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final r = _R(context);

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(r),
                _buildTabBar(r),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildExerciseProgress(r, provider),
                      _buildVolumeProgress(r, provider),
                      _buildMuscleProgress(r, provider),
                    ],
                  ),
                ),
              ],
            ),
            if (_isSearching)
              Positioned.fill(
                child: _buildSearchOverlay(r, provider),
              ),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // HEADER
  // =====================================================================
  Widget _buildHeader(_R r) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(18), r.s(12), r.s(18), r.s(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: r.s(36),
                  height: r.s(36),
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Zal.line),
                  ),
                  child: Icon(Icons.chevron_left_rounded,
                      color: _Zal.ink, size: r.s(22)),
                ),
              ),
              SizedBox(width: r.s(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                            width: 14,
                            height: 2,
                            color: _Zal.limeDark,
                            margin: const EdgeInsets.only(right: 6)),
                        Text('ПРОГРЕСС',
                            style: GoogleFonts.inter(
                                color: _Zal.limeDark,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('Аналитика',
                        style: GoogleFonts.manrope(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            color: _Zal.ink)),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: r.s(14)),
          Container(
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(r.s(14)),
              border: Border.all(color: _Zal.line),
            ),
            child: TextField(
              controller: _searchController,
              cursorColor: _Zal.limeDark,
              style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _Zal.ink),
              decoration: InputDecoration(
                hintText: 'Поиск упражнения…',
                hintStyle:
                GoogleFonts.inter(color: _Zal.muted, fontSize: 14),
                prefixIcon:
                Icon(Icons.search_rounded, color: _Zal.muted, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    _onSearchChanged();
                  },
                  child: Icon(Icons.close_rounded,
                      color: _Zal.muted, size: 18),
                )
                    : null,
                filled: false,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                    horizontal: r.s(14), vertical: r.s(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // TAB BAR
  // =====================================================================
  Widget _buildTabBar(_R r) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(18), r.s(8), r.s(18), r.s(12)),
      child: Container(
        padding: EdgeInsets.all(r.s(3)),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(14)),
          border: Border.all(color: _Zal.line),
        ),
        child: TabBar(
          controller: _tabController,
          labelColor: _Zal.forest,
          unselectedLabelColor: _Zal.muted,
          indicator: BoxDecoration(
            color: _Zal.lime,
            borderRadius: BorderRadius.circular(r.s(11)),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelStyle: GoogleFonts.inter(
              fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.4),
          unselectedLabelStyle: GoogleFonts.inter(
              fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.4),
          tabs: const [
            Tab(text: 'УПРАЖНЕНИЯ'),
            Tab(text: 'ОБЪЁМ'),
            Tab(text: 'МЫШЦЫ'),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // SEARCH OVERLAY
  // =====================================================================
  Widget _buildSearchOverlay(_R r, FitnessProvider provider) {
    return Container(
      color: _Zal.canvas,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding:
              EdgeInsets.fromLTRB(r.s(18), r.s(12), r.s(18), r.s(8)),
              child: Container(
                decoration: BoxDecoration(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(r.s(14)),
                  border:
                  Border.all(color: _Zal.limeDark.withOpacity(0.4)),
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: true,
                  cursorColor: _Zal.limeDark,
                  style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _Zal.ink),
                  decoration: InputDecoration(
                    hintText: 'Поиск…',
                    hintStyle:
                    GoogleFonts.inter(color: _Zal.muted, fontSize: 14),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: _Zal.limeDark, size: 20),
                    suffixIcon: GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        _onSearchChanged();
                      },
                      child: Icon(Icons.close_rounded,
                          color: _Zal.muted, size: 18),
                    ),
                    filled: false,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: r.s(14), vertical: r.s(12)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: _searchResults.isEmpty
                  ? _buildSearchEmpty(r)
                  : ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                    r.s(18), r.s(8), r.s(18), r.s(24)),
                itemCount: _searchResults.length,
                itemBuilder: (context, index) {
                  final ex = _searchResults[index];
                  final summary =
                  provider.getExerciseDetailedSummary(ex.id);
                  final format = _formatFor(ex);
                  final accent = ex.muscleGroups.isNotEmpty
                      ? ex.muscleGroups.first.color
                      : _Zal.limeDark;

                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _searchController.clear();
                      _onSearchChanged();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ExerciseDetailScreen(
                            exercise: ex,
                            isDark: true,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      margin: EdgeInsets.only(bottom: r.s(8)),
                      padding: EdgeInsets.all(r.s(14)),
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius:
                        BorderRadius.circular(r.s(14)),
                        border: Border.all(color: _Zal.line),
                      ),
                      child: Row(
                        children: [
                          _ExerciseThumb(
                            exercise: ex,
                            size: r.s(44),
                            radius: r.s(11),
                            accentOverride: accent,
                          ),
                          SizedBox(width: r.s(12)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(ex.name,
                                    style: GoogleFonts.manrope(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.2,
                                        color: _Zal.ink),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Container(
                                      padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 5,
                                          vertical: 1),
                                      decoration: BoxDecoration(
                                        color: _Zal.blue
                                            .withOpacity(0.14),
                                        borderRadius:
                                        BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                          '${format.emoji} ${format.shortName}',
                                          style: GoogleFonts.inter(
                                              fontSize: 8,
                                              fontWeight:
                                              FontWeight.w900,
                                              letterSpacing: 0.4,
                                              height: 1,
                                              color: _Zal.blue)),
                                    ),
                                    const SizedBox(width: 6),
                                    if (summary.totalWorkouts > 0)
                                      Text('${summary.totalWorkouts} трен.',
                                          style: _Num.t(GoogleFonts.inter(
                                              fontSize: 10,
                                              fontWeight:
                                              FontWeight.w600,
                                              color: _Zal.muted)))
                                    else
                                      Text('НЕТ ДАННЫХ',
                                          style: GoogleFonts.inter(
                                              fontSize: 9,
                                              fontWeight:
                                              FontWeight.w900,
                                              letterSpacing: 1.0,
                                              color: _Zal.muted)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (summary.totalWorkouts > 0)
                            _buildSearchPrimaryValue(
                                r, format, summary),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchPrimaryValue(
      _R r, ExerciseFormat format, ExerciseDetailedSummary summary) {
    String value = '—';
    String label = '';
    Color color = _Zal.limeDark;

    if (format == ExerciseFormat.setsReps && summary.maxWeight > 0) {
      value = '${summary.maxWeight.toStringAsFixed(0)} кг';
      label = 'МАКС';
      color = _Zal.limeDark;
    } else if ((format == ExerciseFormat.continuous ||
        format == ExerciseFormat.intervals) &&
        (summary.bestDistance ?? 0) > 0) {
      value = '${(summary.bestDistance ?? 0).toStringAsFixed(1)} км';
      label = 'ВСЕГО';
      color = _Zal.blue;
    } else if (format == ExerciseFormat.rounds &&
        (summary.bestRounds ?? 0) > 0) {
      value = '${(summary.bestRounds ?? 0)} р.';
      label = 'РАУНД';
      color = _Zal.yellow;
    } else if (format == ExerciseFormat.hold &&
        (summary.bestHoldSeconds ?? 0) > 0) {
      value =
          _fmtBoxValue((summary.bestHoldSeconds ?? 0).toDouble(), 'сек');
      label = 'ЛУЧШ';
      color = _Zal.sage;
    } else if ((summary.bestDuration ?? 0) > 0) {
      value =
          _fmtBoxValue((summary.bestDuration ?? 0).toDouble(), 'сек');
      label = 'ВСЕГО';
      color = _Zal.blue;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(value,
            style: _Num.t(GoogleFonts.manrope(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: color,
                height: 1))),
        const SizedBox(height: 3),
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: _Zal.muted)),
      ],
    );
  }

  Widget _buildSearchEmpty(_R r) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(r.s(40)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.s(96),
              height: r.s(96),
              decoration: const BoxDecoration(
                  color: _Zal.peachSoft, shape: BoxShape.circle),
              child: Icon(Icons.search_off_rounded,
                  size: r.s(42), color: _Zal.peach),
            ),
            SizedBox(height: r.s(20)),
            Text('ПОИСК',
                style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                    color: _Zal.peach)),
            const SizedBox(height: 6),
            Text('Ничего не найдено',
                style: GoogleFonts.manrope(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: _Zal.ink)),
            SizedBox(height: r.s(10)),
            Text('Попробуйте изменить запрос',
                style: GoogleFonts.inter(
                    fontSize: 13, color: _Zal.muted)),
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // TAB 1: EXERCISE PROGRESS
  // =====================================================================
  Widget _buildExerciseProgress(_R r, FitnessProvider provider) {
    final exercises = provider.exercises
        .where((e) => provider.getExerciseProgress(e.id).isNotEmpty)
        .toList();

    if (exercises.isEmpty) {
      return _buildEmptyState(r, 'НЕТ ДАННЫХ', 'Начните тренироваться',
          'Прогресс появится здесь');
    }

    exercises.sort((a, b) {
      final aProgress = provider.getExerciseProgress(a.id).length;
      final bProgress = provider.getExerciseProgress(b.id).length;
      return bProgress.compareTo(aProgress);
    });

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding:
      EdgeInsets.fromLTRB(r.s(18), r.s(4), r.s(18), r.s(24)),
      itemCount: exercises.length,
      itemBuilder: (context, index) {
        final exercise = exercises[index];
        final summary = provider.getExerciseDetailedSummary(exercise.id);
        final progress = provider.getExerciseProgress(exercise.id);
        final lastRecord = progress.last;
        final format = _formatFor(exercise);
        final accent = exercise.muscleGroups.isNotEmpty
            ? exercise.muscleGroups.first.color
            : _Zal.limeDark;

        return Container(
          margin: EdgeInsets.only(bottom: r.s(12)),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(r.s(18)),
            border: Border.all(color: _Zal.line),
          ),
          child: Theme(
            data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
              splashColor: Colors.transparent,
              highlightColor: Colors.transparent,
              colorScheme: ColorScheme.dark(
                primary: _Zal.limeDark,
                onSurface: _Zal.ink,
              ),
            ),
            child: ExpansionTile(
              tilePadding: EdgeInsets.symmetric(
                  horizontal: r.s(14), vertical: 6),
              childrenPadding: EdgeInsets.fromLTRB(
                  r.s(14), 0, r.s(14), r.s(14)),
              iconColor: _Zal.limeDark,
              collapsedIconColor: _Zal.muted,
              backgroundColor: _Zal.paper,
              collapsedBackgroundColor: _Zal.paper,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.s(18))),
              collapsedShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.s(18))),
              leading: _ExerciseThumb(
                exercise: exercise,
                size: r.s(48),
                radius: r.s(13),
                accentOverride: accent,
              ),
              title: Text(exercise.name,
                  style: GoogleFonts.manrope(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: _Zal.ink)),
              subtitle: Padding(
                padding: EdgeInsets.only(top: r.s(4)),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: _Zal.blue.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text('${format.emoji} ${format.shortName}',
                          style: GoogleFonts.inter(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                              height: 1,
                              color: _Zal.blue)),
                    ),
                    const SizedBox(width: 6),
                    Text(
                        '${summary.totalWorkouts} ТРЕН. • ${summary.totalSets} ПОДХ.',
                        style: _Num.t(GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: _Zal.muted))),
                  ],
                ),
              ),
              children: [
                _buildStatsGrid(
                    r, format, summary, lastRecord, progress),
                SizedBox(height: r.s(14)),
                ..._buildChartsForFormat(r, format, progress),
                SizedBox(height: r.s(14)),
                SizedBox(
                  width: double.infinity,
                  height: r.s(48),
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ExerciseDetailScreen(
                            exercise: exercise,
                            isDark: true,
                          ),
                        ),
                      );
                    },
                    icon: Icon(Icons.history_rounded,
                        size: r.s(18), color: _Zal.forest),
                    label: Text('ПОДРОБНАЯ ИСТОРИЯ',
                        style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                            color: _Zal.forest)),
                    style: FilledButton.styleFrom(
                      backgroundColor: _Zal.lime,
                      foregroundColor: _Zal.forest,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(r.s(12))),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =====================================================================
  // STATS GRID
  // =====================================================================
  Widget _buildStatsGrid(_R r, ExerciseFormat format,
      ExerciseDetailedSummary summary, ProgressRecord lastRecord,
      List<ProgressRecord> progress) {
    switch (format) {
      case ExerciseFormat.setsReps:
        return _buildStrengthStatsGrid(r, summary, lastRecord, progress);
      case ExerciseFormat.continuous:
      case ExerciseFormat.intervals:
        return _buildCardioStatsGrid(r, summary, lastRecord);
      case ExerciseFormat.rounds:
        return _buildRoundsStatsGrid(r, summary, lastRecord);
      case ExerciseFormat.hold:
        return _buildHoldStatsGrid(r, summary, lastRecord);
      case ExerciseFormat.timedSets:
      case ExerciseFormat.freeform:
        return _buildTimedStatsGrid(r, summary, lastRecord);
    }
  }

  Widget _buildStrengthStatsGrid(_R r, ExerciseDetailedSummary summary,
      ProgressRecord lastRecord, List<ProgressRecord> progress) {
    return Column(
      children: [
        Row(
          children: [
            _buildStatBox(r, 'МИН',
                '${summary.minWeight.toStringAsFixed(0)} кг',
                summary.minDate != null
                    ? '${summary.minDate!.day}.${summary.minDate!.month}'
                    : '',
                _Zal.blue),
            SizedBox(width: r.s(8)),
            _buildStatBox(r, 'МАКС',
                '${summary.maxWeight.toStringAsFixed(0)} кг',
                summary.maxDate != null
                    ? '${summary.maxDate!.day}.${summary.maxDate!.month}'
                    : '',
                _Zal.sage),
          ],
        ),
        SizedBox(height: r.s(8)),
        Row(
          children: [
            _buildStatBox(r, 'СРЕДНЕЕ',
                '${summary.avgWeight.toStringAsFixed(0)} кг', '',
                _Zal.yellow),
            SizedBox(width: r.s(8)),
            _buildStatBox(r, '1RM',
                '${lastRecord.estimated1RM.toStringAsFixed(0)} кг',
                '${lastRecord.date.day}.${lastRecord.date.month}',
                _Zal.limeDark),
          ],
        ),
        SizedBox(height: r.s(8)),
        Row(
          children: [
            _buildStatBox(r, 'ТРЕНИРОВОК', '${summary.totalWorkouts}',
                '', _Zal.rose),
            SizedBox(width: r.s(8)),
            _buildStatBox(
                r, 'ПОДХОДОВ', '${summary.totalSets}', '', _Zal.peach),
          ],
        ),
      ],
    );
  }

  Widget _buildCardioStatsGrid(_R r, ExerciseDetailedSummary summary,
      ProgressRecord lastRecord) {
    final totalKm = summary.bestDistance ?? 0;
    final totalSec = (summary.bestDuration ?? 0).toDouble();
    final bestPace = summary.bestPace;

    return Column(
      children: [
        Row(
          children: [
            _buildStatBox(
                r,
                'ВСЕГО КМ',
                totalKm > 0
                    ? '${totalKm.toStringAsFixed(2)} км'
                    : '—',
                '',
                _Zal.blue),
            SizedBox(width: r.s(8)),
            _buildStatBox(
                r,
                'ВСЕГО ВРЕМЯ',
                totalSec > 0 ? _fmtBoxValue(totalSec, 'сек') : '—',
                '',
                _Zal.sage),
          ],
        ),
        SizedBox(height: r.s(8)),
        Row(
          children: [
            _buildStatBox(
                r,
                'ЛУЧШИЙ ТЕМП',
                bestPace != null && bestPace > 0
                    ? '${FitnessHelpers.formatPace(bestPace)}/км'
                    : '—',
                '',
                _Zal.yellow),
            SizedBox(width: r.s(8)),
            _buildStatBox(
                r,
                'ПОСЛЕДНЯЯ',
                lastRecord.date != null
                    ? '${lastRecord.date.day}.${lastRecord.date.month}'
                    : '',
                lastRecord.bestDistance != null
                    ? '${lastRecord.bestDistance!.toStringAsFixed(2)} км'
                    : '',
                _Zal.limeDark),
          ],
        ),
        SizedBox(height: r.s(8)),
        Row(
          children: [
            _buildStatBox(r, 'ТРЕНИРОВОК', '${summary.totalWorkouts}',
                '', _Zal.rose),
            SizedBox(width: r.s(8)),
            _buildStatBox(
                r, 'ПОДХОДОВ', '${summary.totalSets}', '', _Zal.peach),
          ],
        ),
      ],
    );
  }

  Widget _buildRoundsStatsGrid(_R r, ExerciseDetailedSummary summary,
      ProgressRecord lastRecord) {
    final totalRounds = (summary.bestRounds ?? 0).toDouble();
    final totalSec = (summary.bestDuration ?? 0).toDouble();

    return Column(
      children: [
        Row(
          children: [
            _buildStatBox(
                r,
                'ВСЕГО',
                totalRounds > 0 ? '${totalRounds.toInt()}' : '—',
                'раундов',
                _Zal.yellow),
            SizedBox(width: r.s(8)),
            _buildStatBox(
                r,
                'ВРЕМЯ',
                totalSec > 0 ? _fmtBoxValue(totalSec, 'сек') : '—',
                '',
                _Zal.sage),
          ],
        ),
        SizedBox(height: r.s(8)),
        Row(
          children: [
            _buildStatBox(
                r,
                'ПОСЛЕДНЯЯ',
                lastRecord.date != null
                    ? '${lastRecord.date.day}.${lastRecord.date.month}'
                    : '',
                lastRecord.bestRounds != null
                    ? '${lastRecord.bestRounds} р.'
                    : '',
                _Zal.limeDark),
            SizedBox(width: r.s(8)),
            _buildStatBox(r, 'ТРЕНИРОВОК', '${summary.totalWorkouts}',
                '', _Zal.rose),
          ],
        ),
      ],
    );
  }

  Widget _buildHoldStatsGrid(_R r, ExerciseDetailedSummary summary,
      ProgressRecord lastRecord) {
    final bestHold = (summary.bestHoldSeconds ?? 0).toDouble();
    final totalSec = (summary.bestDuration ?? 0).toDouble();

    return Column(
      children: [
        Row(
          children: [
            _buildStatBox(
                r,
                'ЛУЧШЕЕ',
                bestHold > 0 ? _fmtBoxValue(bestHold, 'сек') : '—',
                '',
                _Zal.sage),
            SizedBox(width: r.s(8)),
            _buildStatBox(
                r,
                'ВСЕГО',
                totalSec > 0 ? _fmtBoxValue(totalSec, 'сек') : '—',
                '',
                _Zal.blue),
          ],
        ),
        SizedBox(height: r.s(8)),
        Row(
          children: [
            _buildStatBox(
                r,
                'ПОСЛЕДНЯЯ',
                lastRecord.date != null
                    ? '${lastRecord.date.day}.${lastRecord.date.month}'
                    : '',
                lastRecord.bestHoldSeconds != null
                    ? _fmtBoxValue(
                    lastRecord.bestHoldSeconds!.toDouble(), 'сек')
                    : '',
                _Zal.limeDark),
            SizedBox(width: r.s(8)),
            _buildStatBox(r, 'ТРЕНИРОВОК', '${summary.totalWorkouts}',
                '', _Zal.rose),
          ],
        ),
      ],
    );
  }

  Widget _buildTimedStatsGrid(_R r, ExerciseDetailedSummary summary,
      ProgressRecord lastRecord) {
    final totalSec = (summary.bestDuration ?? 0).toDouble();

    return Column(
      children: [
        Row(
          children: [
            _buildStatBox(
                r,
                'ВСЕГО',
                totalSec > 0 ? _fmtBoxValue(totalSec, 'сек') : '—',
                '',
                _Zal.blue),
            SizedBox(width: r.s(8)),
            _buildStatBox(
                r,
                'ПОСЛЕДНЯЯ',
                lastRecord.date != null
                    ? '${lastRecord.date.day}.${lastRecord.date.month}'
                    : '',
                lastRecord.bestDuration != null
                    ? _fmtBoxValue(
                    lastRecord.bestDuration!.toDouble(), 'сек')
                    : '',
                _Zal.limeDark),
          ],
        ),
        SizedBox(height: r.s(8)),
        Row(
          children: [
            _buildStatBox(r, 'ТРЕНИРОВОК', '${summary.totalWorkouts}',
                '', _Zal.rose),
            SizedBox(width: r.s(8)),
            _buildStatBox(
                r, 'ПОДХОДОВ', '${summary.totalSets}', '', _Zal.peach),
          ],
        ),
      ],
    );
  }

  Widget _buildStatBox(_R r, String label, String value, String date,
      Color accentColor) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(r.s(12)),
        decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(r.s(12)),
          border: Border.all(color: accentColor.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: _Zal.muted)),
            const SizedBox(height: 6),
            Text(value,
                style: _Num.t(GoogleFonts.manrope(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    height: 1,
                    color: accentColor))),
            if (date.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(date,
                  style: _Num.t(GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: _Zal.muted))),
            ],
          ],
        ),
      ),
    );
  }

  // =====================================================================
  // CHARTS
  // =====================================================================
  List<Widget> _buildChartsForFormat(
      _R r, ExerciseFormat format, List<ProgressRecord> progress) {
    switch (format) {
      case ExerciseFormat.setsReps:
        return [
          _buildModernChart(r,
              title: 'ДИНАМИКА 1RM',
              progress: progress,
              extractor: (r) => r.estimated1RM,
              unit: 'кг',
              color: _Zal.limeDark,
              showTrend: true),
          SizedBox(height: r.s(12)),
          _buildModernChart(r,
              title: 'ОБЪЁМ ТРЕНИРОВКИ',
              progress: progress,
              extractor: (r) => r.totalVolume,
              unit: 'кг',
              color: _Zal.blue,
              showTrend: false),
        ];
      case ExerciseFormat.continuous:
      case ExerciseFormat.intervals:
        return [
          _buildModernChart(r,
              title: 'ДИСТАНЦИЯ',
              progress: progress,
              extractor: (r) => r.bestDistance ?? 0,
              unit: 'км',
              color: _Zal.blue,
              showTrend: true),
          SizedBox(height: r.s(12)),
          _buildModernChart(r,
              title: 'ВРЕМЯ',
              progress: progress,
              extractor: (r) => (r.bestDuration ?? 0).toDouble(),
              unit: 'сек',
              color: _Zal.sage,
              showTrend: false),
        ];
      case ExerciseFormat.rounds:
        return [
          _buildModernChart(r,
              title: 'РАУНДЫ ЗА ТРЕНИРОВКУ',
              progress: progress,
              extractor: (r) => (r.bestRounds ?? 0).toDouble(),
              unit: 'раунд',
              color: _Zal.yellow,
              showTrend: true),
        ];
      case ExerciseFormat.hold:
        return [
          _buildModernChart(r,
              title: 'УДЕРЖАНИЕ',
              progress: progress,
              extractor: (r) => (r.bestHoldSeconds ?? 0).toDouble(),
              unit: 'сек',
              color: _Zal.sage,
              showTrend: true),
        ];
      case ExerciseFormat.timedSets:
      case ExerciseFormat.freeform:
        return [
          _buildModernChart(r,
              title: 'ВРЕМЯ',
              progress: progress,
              extractor: (r) => (r.bestDuration ?? 0).toDouble(),
              unit: 'сек',
              color: _Zal.blue,
              showTrend: false),
        ];
    }
  }

  Widget _buildModernChart(
      _R r, {
        required String title,
        required List<ProgressRecord> progress,
        required double Function(ProgressRecord) extractor,
        required String unit,
        required Color color,
        required bool showTrend,
      }) {
    if (progress.length < 2) {
      return Container(
        padding: EdgeInsets.all(r.s(20)),
        decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(r.s(14)),
          border: Border.all(color: _Zal.line),
        ),
        child: Column(
          children: [
            Text(title,
                style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                    color: _Zal.muted)),
            SizedBox(height: r.s(14)),
            Text('Недостаточно данных',
                style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _Zal.muted)),
          ],
        ),
      );
    }

    final spots = <FlSpot>[];
    final firstDate = progress.first.date;
    double maxY = 0;
    double minY = double.infinity;

    for (final record in progress) {
      final x = record.date.difference(firstDate).inDays.toDouble();
      final y = extractor(record);
      spots.add(FlSpot(x, y));
      if (y > maxY) maxY = y;
      if (y < minY) minY = y;
    }

    if (maxY == 0) {
      return Container(
        padding: EdgeInsets.all(r.s(20)),
        decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(r.s(14)),
          border: Border.all(color: _Zal.line),
        ),
        child: Column(
          children: [
            Text(title,
                style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.4,
                    color: _Zal.muted)),
            SizedBox(height: r.s(14)),
            Text('Нет данных по этой метрике',
                style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _Zal.muted)),
          ],
        ),
      );
    }

    TrendLine? trendLine;
    if (showTrend && spots.length >= 2) {
      trendLine = _computeTrend(progress, extractor);
    }

    final predictionSpots = <FlSpot>[];
    if (trendLine != null && trendLine.slope != 0) {
      final lastX = spots.last.x;
      for (int i = 1; i <= 14; i++) {
        final predictedY = trendLine.predict((lastX + i).toInt());
        predictionSpots.add(FlSpot(lastX + i, predictedY));
        if (predictedY > maxY) maxY = predictedY;
      }
    }

    final yRange = maxY - minY;
    final padding = yRange * 0.1;
    final adjustedMaxY = maxY + padding;
    final adjustedMinY = minY > padding ? minY - padding : 0.0;

    return Container(
      padding: EdgeInsets.all(r.s(14)),
      decoration: BoxDecoration(
        color: _Zal.forest2,
        borderRadius: BorderRadius.circular(r.s(14)),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(title,
                  style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                      color: _Zal.ink)),
              const Spacer(),
              if (trendLine != null && trendLine.slope != 0)
                Container(
                  padding: EdgeInsets.symmetric(
                      horizontal: r.s(8), vertical: r.s(4)),
                  decoration: BoxDecoration(
                    color: (trendLine.slope > 0 ? _Zal.sage : _Zal.rose)
                        .withOpacity(0.14),
                    borderRadius: BorderRadius.circular(r.s(8)),
                    border: Border.all(
                        color: (trendLine.slope > 0
                            ? _Zal.sage
                            : _Zal.rose)
                            .withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                          trendLine.slope > 0
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                          size: 12,
                          color: trendLine.slope > 0
                              ? _Zal.sage
                              : _Zal.rose),
                      SizedBox(width: r.s(4)),
                      Text(
                          '${trendLine.slope > 0 ? "+" : ""}${(trendLine.slope * 30).toStringAsFixed(1)}/мес',
                          style: _Num.t(GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                              height: 1,
                              color: trendLine.slope > 0
                                  ? _Zal.sage
                                  : _Zal.rose))),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: r.s(18)),
          SizedBox(
            height: r.s(190),
            child: LineChart(
              LineChartData(
                minY: adjustedMinY,
                maxY: adjustedMaxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: _Zal.line,
                    strokeWidth: 0.5,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 44,
                      getTitlesWidget: (value, meta) => Text(
                        _shortLabelFor(value, unit),
                        style: _Num.t(GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: _Zal.muted)),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval:
                      (spots.last.x / 5).clamp(1, 30).toDouble(),
                      getTitlesWidget: (value, meta) {
                        final date = firstDate
                            .add(Duration(days: value.toInt()));
                        return Padding(
                          padding: EdgeInsets.only(top: r.s(4)),
                          child: Text('${date.day}.${date.month}',
                              style: _Num.t(GoogleFonts.inter(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  color: _Zal.muted))),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.3,
                    color: color,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: spots.length < 15,
                      getDotPainter:
                          (spot, percent, barData, index) =>
                          FlDotCirclePainter(
                            radius: 4,
                            color: _Zal.forest2,
                            strokeWidth: 2,
                            strokeColor: color,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          color.withOpacity(0.25),
                          color.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                  if (predictionSpots.isNotEmpty)
                    LineChartBarData(
                      spots: predictionSpots,
                      isCurved: true,
                      curveSmoothness: 0.3,
                      color: color.withOpacity(0.4),
                      barWidth: 2,
                      dashArray: [5, 5],
                      dotData: const FlDotData(show: false),
                    ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    tooltipRoundedRadius: 10,
                    tooltipPadding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    getTooltipColor: (spot) => _Zal.paper,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        return LineTooltipItem(
                          _formatChartValue(spot.y, unit),
                          _Num.t(GoogleFonts.inter(
                              color: color,
                              fontWeight: FontWeight.w900,
                              fontSize: 12)),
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

  String _shortLabelFor(double value, String unit) {
    if (unit == 'сек') {
      if (value >= 3600) return '${(value / 3600).toStringAsFixed(1)}ч';
      if (value >= 60) return '${(value / 60).toStringAsFixed(0)}м';
      return '${value.toStringAsFixed(0)}';
    }
    if (unit == 'кг' && value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    if (unit == 'км') return value.toStringAsFixed(1);
    return value.toStringAsFixed(0);
  }

  // =====================================================================
  // TAB 2: VOLUME PROGRESS
  // =====================================================================
  Widget _buildVolumeProgress(_R r, FitnessProvider provider) {
    final tonnageMap = provider.getTonnageByExercise();

    if (tonnageMap.isEmpty) {
      return _buildEmptyState(
          r, 'ОБЪЁМ', 'Нет данных', 'Завершите первую тренировку');
    }

    final entries = tonnageMap.entries.toList()
      ..sort((a, b) {
        final exA = provider.exercises
            .firstWhere((e) => e.id == a.key,
            orElse: () => Exercise(id: '', name: ''));
        final exB = provider.exercises
            .firstWhere((e) => e.id == b.key,
            orElse: () => Exercise(id: '', name: ''));
        final pA = _groupPriority(exA);
        final pB = _groupPriority(exB);
        if (pA != pB) return pA.compareTo(pB);
        double vA, vB;
        switch (pA) {
          case 0:
            vA = a.value.totalVolume;
            vB = b.value.totalVolume;
            break;
          case 1:
            vA = a.value.byMetric['km'] ?? 0;
            vB = b.value.byMetric['km'] ?? 0;
            break;
          case 2:
            vA = a.value.byMetric['rounds'] ?? 0;
            vB = b.value.byMetric['rounds'] ?? 0;
            break;
          default:
            vA = a.value.byMetric['sec'] ?? 0;
            vB = b.value.byMetric['sec'] ?? 0;
            break;
        }
        return vB.compareTo(vA);
      });

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding:
      EdgeInsets.fromLTRB(r.s(18), r.s(4), r.s(18), r.s(24)),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final exData = provider.exercises.firstWhere(
                (e) => e.id == entry.key,
            orElse: () => Exercise(id: '', name: 'Удалено'));
        final info = entry.value;
        final format = exData.id.isEmpty
            ? ExerciseFormat.setsReps
            : _formatFor(exData);
        final accent = exData.muscleGroups.isNotEmpty
            ? exData.muscleGroups.first.color
            : _Zal.limeDark;

        return Container(
          margin: EdgeInsets.only(bottom: r.s(10)),
          padding: EdgeInsets.all(r.s(14)),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(r.s(16)),
            border: Border.all(color: _Zal.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _ExerciseThumb(
                    exercise: exData,
                    size: r.s(44),
                    radius: r.s(12),
                    accentOverride: accent,
                  ),
                  SizedBox(width: r.s(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(exData.name,
                            style: GoogleFonts.manrope(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                color: _Zal.ink),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: _Zal.blue.withOpacity(0.14),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                  '${format.emoji} ${format.shortName}',
                                  style: GoogleFonts.inter(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.4,
                                      height: 1,
                                      color: _Zal.blue)),
                            ),
                            const SizedBox(width: 6),
                            Text('${info.totalWorkouts} ТРЕНИРОВОК',
                                style: _Num.t(GoogleFonts.inter(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.0,
                                    color: _Zal.muted))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _buildVolumePrimaryBadge(r, info, format),
                ],
              ),
              SizedBox(height: r.s(12)),
              _buildVolumeMetricChips(r, info),
            ],
          ),
        );
      },
    );
  }

  int _groupPriority(Exercise ex) {
    switch (ex.exerciseType) {
      case ExerciseType.strength:
      case ExerciseType.bodyweight:
        return 0;
      case ExerciseType.cardio:
        return 1;
      case ExerciseType.boxing:
        return 2;
      case ExerciseType.yoga:
        return 3;
      case ExerciseType.other:
        return 4;
    }
  }

  Widget _buildVolumePrimaryBadge(
      _R r, ExerciseTonnageInfo info, ExerciseFormat format) {
    String value = '—';
    String label = '';
    Color color = _Zal.limeDark;

    if (format == ExerciseFormat.setsReps && info.totalVolume > 0) {
      value = info.totalVolume >= 1000
          ? '${(info.totalVolume / 1000).toStringAsFixed(1)}k'
          : info.totalVolume.toStringAsFixed(0);
      label = 'КГ';
      color = _Zal.limeDark;
    } else if ((format == ExerciseFormat.continuous ||
        format == ExerciseFormat.intervals) &&
        (info.byMetric['km'] ?? 0) > 0) {
      final km = info.byMetric['km']!;
      value = km.toStringAsFixed(km >= 10 ? 1 : 2);
      label = 'КМ';
      color = _Zal.blue;
    } else if (format == ExerciseFormat.rounds &&
        (info.byMetric['rounds'] ?? 0) > 0) {
      value = (info.byMetric['rounds']!).toStringAsFixed(0);
      label = 'РАУНД';
      color = _Zal.yellow;
    } else if ((info.byMetric['sec'] ?? 0) > 0) {
      final sec = info.byMetric['sec']!;
      if (sec >= 3600) {
        value = (sec / 3600).toStringAsFixed(1);
        label = 'ЧАС';
      } else if (sec >= 60) {
        value = (sec / 60).toStringAsFixed(0);
        label = 'МИН';
      } else {
        value = sec.toStringAsFixed(0);
        label = 'СЕК';
      }
      color = _Zal.sage;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(value,
            style: _Num.t(GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
                height: 1,
                color: color))),
        const SizedBox(height: 2),
        Text(label,
            style: GoogleFonts.inter(
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4,
                color: _Zal.muted)),
      ],
    );
  }

  Widget _buildVolumeMetricChips(_R r, ExerciseTonnageInfo info) {
    final chips = <Widget>[];

    if (info.totalVolume > 0) {
      chips.add(_buildVolumeChip(
          r,
          icon: '📊',
          value: info.totalVolume >= 1000
              ? '${(info.totalVolume / 1000).toStringAsFixed(1)}k'
              : info.totalVolume.toStringAsFixed(0),
          label: 'КГ',
          color: _Zal.limeDark));
    }
    if ((info.byMetric['km'] ?? 0) > 0) {
      final km = info.byMetric['km']!;
      chips.add(_buildVolumeChip(r,
          icon: '📏',
          value: km.toStringAsFixed(km >= 10 ? 1 : 2),
          label: 'КМ',
          color: _Zal.blue));
    }
    if ((info.byMetric['sec'] ?? 0) > 0) {
      final sec = info.byMetric['sec']!;
      chips.add(_buildVolumeChip(
          r,
          icon: '⏱️',
          value: sec >= 3600
              ? '${(sec / 3600).toStringAsFixed(1)}ч'
              : '${(sec / 60).toStringAsFixed(0)}м',
          label: 'ВРЕМЯ',
          color: _Zal.sage));
    }
    if ((info.byMetric['rounds'] ?? 0) > 0) {
      chips.add(_buildVolumeChip(r,
          icon: '🥊',
          value: info.byMetric['rounds']!.toStringAsFixed(0),
          label: 'РАУНД',
          color: _Zal.yellow));
    }
    if ((info.byMetric['punches'] ?? 0) > 0) {
      chips.add(_buildVolumeChip(r,
          icon: '👊',
          value: info.byMetric['punches']!.toStringAsFixed(0),
          label: 'УДАР',
          color: _Zal.rose));
    }
    if ((info.byMetric['kcal'] ?? 0) > 0) {
      chips.add(_buildVolumeChip(r,
          icon: '🔥',
          value: info.byMetric['kcal']!.toStringAsFixed(0),
          label: 'ККАЛ',
          color: _Zal.peach));
    }
    if ((info.byMetric['reps'] ?? 0) > 0 && info.totalVolume == 0) {
      chips.add(_buildVolumeChip(r,
          icon: '🔢',
          value: info.byMetric['reps']!.toStringAsFixed(0),
          label: 'ПОВТ',
          color: _Zal.limeDark));
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: r.s(6),
      runSpacing: r.s(6),
      children: chips,
    );
  }

  Widget _buildVolumeChip(_R r,
      {required String icon,
        required String value,
        required String label,
        required Color color}) {
    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: r.s(10), vertical: r.s(6)),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(r.s(9)),
        border: Border.all(color: color.withOpacity(0.25), width: 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(icon, style: const TextStyle(fontSize: 11)),
          const SizedBox(width: 5),
          Text(value,
              style: _Num.t(GoogleFonts.manrope(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  height: 1,
                  color: color))),
          const SizedBox(width: 3),
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  height: 1,
                  color: color.withOpacity(0.85))),
        ],
      ),
    );
  }

  // =====================================================================
  // TAB 3: MUSCLE PROGRESS
  // =====================================================================
  Widget _buildMuscleProgress(_R r, FitnessProvider provider) {
    final muscleMap = provider.getTonnageByMuscle();

    if (muscleMap.isEmpty) {
      return _buildEmptyState(
          r, 'МЫШЦЫ', 'Нет данных', 'Завершите первую тренировку');
    }

    double primaryOf(MuscleTonnageInfo? s) {
      if (s == null) return 0;
      if (s.totalVolume > 0) return s.totalVolume;
      if ((s.byMetric['km'] ?? 0) > 0) return s.byMetric['km']! * 1000;
      if ((s.byMetric['rounds'] ?? 0) > 0) {
        return s.byMetric['rounds']! * 100;
      }
      return s.byMetric['sec'] ?? 0;
    }

    final maxVolume = muscleMap.values
        .fold<double>(0, (max, s) => primaryOf(s) > max ? primaryOf(s) : max);

    final visibleMuscles = MuscleGroup.values
        .where((m) => m != MuscleGroup.fullBody)
        .where((m) {
      final s = muscleMap[m];
      if (s == null) return false;
      return s.totalVolume > 0 ||
          (s.byMetric['km'] ?? 0) > 0 ||
          (s.byMetric['sec'] ?? 0) > 0 ||
          (s.byMetric['rounds'] ?? 0) > 0;
    })
        .toList();

    if (visibleMuscles.isEmpty) {
      return _buildEmptyState(
          r, 'МЫШЦЫ', 'Нет данных', 'Завершите первую тренировку');
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding:
      EdgeInsets.fromLTRB(r.s(18), r.s(4), r.s(18), r.s(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(r.s(18)),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _Zal.limeDark.withOpacity(0.10),
                  _Zal.limeDark.withOpacity(0.02),
                ],
              ),
              borderRadius: BorderRadius.circular(r.s(18)),
              border: Border.all(color: _Zal.limeDark.withOpacity(0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: r.s(32),
                      height: r.s(32),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            _Zal.limeDark.withOpacity(0.22),
                            _Zal.limeDark.withOpacity(0.06),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.analytics_rounded,
                          color: _Zal.limeDark, size: 16),
                    ),
                    SizedBox(width: r.s(10)),
                    Text('ОБЪЁМ ПО ГРУППАМ',
                        style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.6,
                            color: _Zal.limeDark)),
                  ],
                ),
                SizedBox(height: r.s(8)),
                Text('За всё время тренировок',
                    style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _Zal.muted)),
              ],
            ),
          ),
          SizedBox(height: r.s(14)),
          ...visibleMuscles.map((muscle) {
            final stats = muscleMap[muscle];
            final primary = primaryOf(stats);
            final progress =
            maxVolume > 0 ? primary / maxVolume : 0.0;

            return Container(
              margin: EdgeInsets.only(bottom: r.s(10)),
              padding: EdgeInsets.all(r.s(14)),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(r.s(16)),
                border: Border.all(color: _Zal.line),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: r.s(40),
                        height: r.s(40),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              muscle.color.withOpacity(0.22),
                              muscle.color.withOpacity(0.06),
                            ],
                          ),
                          borderRadius:
                          BorderRadius.circular(r.s(11)),
                        ),
                        alignment: Alignment.center,
                        child: Text(muscle.emoji,
                            style:
                            const TextStyle(fontSize: 18)),
                      ),
                      SizedBox(width: r.s(12)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text(muscle.displayName,
                                style: GoogleFonts.manrope(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                    color: _Zal.ink)),
                            if (stats != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                  '${stats.totalWorkouts} ТРЕН. • ${stats.totalSets} ПОДХ.',
                                  style: _Num.t(GoogleFonts.inter(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                      color: _Zal.muted))),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.end,
                        children: [
                          if ((stats?.totalVolume ?? 0) > 0)
                            Text(
                                '${((stats?.totalVolume ?? 0) / 1000).toStringAsFixed(1)}k',
                                style: _Num.t(GoogleFonts.manrope(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.6,
                                    height: 1,
                                    color: muscle.color))),
                          if ((stats?.byMetric['km'] ?? 0) > 0)
                            Text(
                                '${(stats!.byMetric['km']!).toStringAsFixed(1)} км',
                                style: _Num.t(GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    height: 1,
                                    color: _Zal.blue))),
                          if ((stats?.byMetric['rounds'] ?? 0) >
                              0)
                            Text(
                                '${stats!.byMetric['rounds']!.toStringAsFixed(0)} р.',
                                style: _Num.t(GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    height: 1,
                                    color: _Zal.yellow))),
                          if ((stats?.byMetric['sec'] ?? 0) > 0 &&
                              (stats?.totalVolume ?? 0) == 0 &&
                              (stats?.byMetric['km'] ?? 0) ==
                                  0 &&
                              (stats?.byMetric['rounds'] ??
                                  0) ==
                                  0)
                            Text(
                                _fmtBoxValue(
                                    stats!.byMetric['sec']!,
                                    'сек'),
                                style: _Num.t(GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    height: 1,
                                    color: _Zal.sage))),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: r.s(12)),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.05, 1.0),
                      backgroundColor: _Zal.line,
                      valueColor:
                      AlwaysStoppedAnimation<Color>(muscle.color),
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // =====================================================================
  // EMPTY STATE
  // =====================================================================
  Widget _buildEmptyState(
      _R r, String caps, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(r.s(40)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.s(96),
              height: r.s(96),
              decoration: const BoxDecoration(
                  color: _Zal.peachSoft, shape: BoxShape.circle),
              child: Icon(Icons.show_chart_rounded,
                  size: r.s(42), color: _Zal.peach),
            ),
            SizedBox(height: r.s(20)),
            Text(caps,
                style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                    color: _Zal.peach)),
            const SizedBox(height: 6),
            Text(title,
                textAlign: TextAlign.center,
                style: GoogleFonts.manrope(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: _Zal.ink)),
            SizedBox(height: r.s(10)),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 13, height: 1.4, color: _Zal.muted)),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  SHARED WIDGETS — эталон
// ═══════════════════════════════════════════════════════════════════
class _AppImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? fallback;
  const _AppImage({this.path, this.fit = BoxFit.cover, this.fallback});

  @override
  Widget build(BuildContext context) {
    final source = path;
    final placeholder = fallback ?? const SizedBox.shrink();
    if (source == null || source.isEmpty) return placeholder;
    if (source.startsWith('assets/')) {
      return Image.asset(source,
          fit: fit, errorBuilder: (_, __, ___) => placeholder);
    }
    if (source.startsWith('http://') ||
        source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }
    return Image.file(File(source),
        fit: fit, errorBuilder: (_, __, ___) => placeholder);
  }
}
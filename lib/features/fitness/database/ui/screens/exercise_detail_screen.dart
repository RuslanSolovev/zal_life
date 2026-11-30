// features/fitness/database/ui/screens/exercise_detail_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, full-bleed hero, тёмные вкладки,
//   график и история в единой системе, тёмный лист редактирования.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../models/helpers.dart';
import '../../../providers/fitness_provider.dart';
import '../widgets/exercise_image_selector.dart';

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
      : scale =
  (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2);
  double s(double v) => v * scale;
  double fs(double v) => v * scale;
}

// ═══════════════════════════════════════════════════════════════════
//  EXERCISE DETAIL SCREEN
// ═══════════════════════════════════════════════════════════════════
class ExerciseDetailScreen extends StatefulWidget {
  final Exercise exercise;
  final bool isDark;

  const ExerciseDetailScreen({
    super.key,
    required this.exercise,
    this.isDark = false,
  });

  @override
  State<ExerciseDetailScreen> createState() =>
      _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late final AnimationController _entranceController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _entranceController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1250))
      ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  ExerciseFormat get _format => widget.exercise.resolveFormat();

  Duration _dur(int ms) =>
      _reduceMotion ? Duration.zero : Duration(milliseconds: ms);

  Widget _appear(double delay, Widget child) {
    if (_reduceMotion) return child;
    return AnimatedBuilder(
      animation: _entranceController,
      child: child,
      builder: (context, content) {
        final t = ((_entranceController.value - delay) / (1 - delay))
            .clamp(0.0, 1.0)
            .toDouble();
        final eased = Curves.easeOutCubic.transform(t);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
              offset: Offset(0, 25 * (1 - eased)), child: content),
        );
      },
    );
  }

  // ═════════════════════════════════════════════════════════
  //  BUILD
  // ═════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final r = _R(context);

    final accentColor = widget.exercise.muscleGroups.isNotEmpty
        ? widget.exercise.muscleGroups.first.color
        : _Zal.peach;

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          // ═══ 1. FULL-BLEED HERO ═══
          SliverToBoxAdapter(
            child: _buildFullBleedHeroSection(accentColor, r),
          ),

          // ═══ 2. APP BAR (прилипает при скролле) ═══
          SliverAppBar(
            pinned: true,
            backgroundColor: _Zal.canvas.withOpacity(0.95),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            leadingWidth: 60,
            leading: Padding(
              padding: EdgeInsets.only(
                  left: r.s(16), top: r.s(10), bottom: r.s(10)),
              child: GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.pop(context);
                },
                child: Container(
                  width: r.s(36),
                  height: r.s(36),
                  decoration: BoxDecoration(
                    color: _Zal.paper,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Zal.line, width: 1),
                  ),
                  child: Icon(Icons.chevron_left_rounded,
                      color: _Zal.ink, size: r.s(22)),
                ),
              ),
            ),
            title: Text(
              widget.exercise.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.manrope(
                fontSize: r.fs(16),
                fontWeight: FontWeight.w800,
                color: _Zal.ink,
                letterSpacing: -0.3,
              ),
            ),
            centerTitle: true,
            actions: [
              Padding(
                padding: EdgeInsets.only(right: r.s(16)),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _showEditDialog(context, provider, r);
                  },
                  child: Container(
                    width: r.s(36),
                    height: r.s(36),
                    decoration: BoxDecoration(
                      color: _Zal.lime.withOpacity(0.16),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _Zal.lime.withOpacity(0.30),
                          width: 0.7),
                    ),
                    child: Icon(Icons.edit_rounded,
                        color: _Zal.lime, size: r.s(17)),
                  ),
                ),
              ),
            ],
          ),

          if (widget.exercise.muscleGroups.isNotEmpty)
            SliverToBoxAdapter(
                child: _appear(0.10, _buildMuscleGroups(r))),

          SliverToBoxAdapter(child: SizedBox(height: r.s(14))),

          SliverToBoxAdapter(
            child: _appear(0.18, _buildStatsStrip(provider, accentColor, r)),
          ),

          SliverToBoxAdapter(child: SizedBox(height: r.s(18))),
          SliverToBoxAdapter(child: _appear(0.26, _buildTabs(r))),
          SliverToBoxAdapter(child: SizedBox(height: r.s(12))),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildInfoTab(r),
            _buildProgressTab(provider, accentColor, r),
            _buildHistoryTab(provider, r),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  FULL BLEED HERO SECTION
  // ═════════════════════════════════════════════════════════
  Widget _buildFullBleedHeroSection(Color accent, _R r) {
    final hasImage = widget.exercise.imageUrl != null &&
        widget.exercise.imageUrl!.isNotEmpty;

    return Container(
      height: r.s(380),
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius:
        BorderRadius.vertical(bottom: Radius.circular(r.s(32))),
        color: _Zal.forest,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasImage)
            _buildHeroImage(accent, r)
          else
            _buildHeroFallback(accent, r),

          // Градиент для читаемости текста
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.10),
                    Colors.black.withOpacity(0.05),
                    Colors.black.withOpacity(0.35),
                    Colors.black.withOpacity(0.72),
                    Colors.black.withOpacity(0.92),
                  ],
                  stops: const [0.0, 0.4, 0.6, 0.8, 1.0],
                ),
              ),
            ),
          ),

          // Плавный переход в цвет экрана
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 60,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _Zal.canvas.withOpacity(0.0),
                      _Zal.canvas,
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Контент внизу (chips и название)
          Positioned(
            bottom: r.s(24),
            left: r.s(20),
            right: r.s(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: r.s(6),
                  runSpacing: r.s(6),
                  children: [
                    _glassChip(
                        '${widget.exercise.exerciseType.emoji} ${widget.exercise.exerciseType.displayName}',
                        r),
                    _glassChip(
                        '${_format.emoji} ${_format.shortName}', r),
                    if (widget.exercise.isCustom)
                      _glassChip('✦ МОЁ', r, highlight: true),
                  ],
                ),
                SizedBox(height: r.s(12)),
                Text(
                  widget.exercise.name,
                  style: GoogleFonts.manrope(
                    fontSize: r.fs(32),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.9,
                    height: 1.05,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 12),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroImage(Color accent, _R r) {
    final url = widget.exercise.imageUrl!;
    return _AppImage(
      path: url,
      fit: BoxFit.cover,
      fallback: _buildHeroFallback(accent, r),
    );
  }

  Widget _buildHeroFallback(Color accent, _R r) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent,
            Color.lerp(accent, Colors.black, 0.4) ?? accent
          ],
        ),
      ),
      child: Center(
        child: Text(
          widget.exercise.exerciseType.emoji,
          style: TextStyle(
              fontSize: r.fs(100),
              color: Colors.white.withOpacity(0.2)),
        ),
      ),
    );
  }

  Widget _glassChip(String label, _R r, {bool highlight = false}) {
    return Container(
      padding:
      EdgeInsets.symmetric(horizontal: r.s(12), vertical: r.s(7)),
      decoration: BoxDecoration(
        color: highlight
            ? _Zal.lime
            : Colors.black.withOpacity(0.32),
        borderRadius: BorderRadius.circular(r.s(100)),
        border: Border.all(
            color: highlight
                ? _Zal.lime
                : Colors.white.withOpacity(0.16),
            width: 0.8),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: r.fs(11),
          fontWeight: FontWeight.w800,
          letterSpacing: -0.1,
          color: highlight ? _Zal.forest : Colors.white,
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  MUSCLE GROUPS
  // ═════════════════════════════════════════════════════════
  Widget _buildMuscleGroups(_R r) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(18), r.s(16), r.s(18), 0),
      child: Wrap(
        spacing: r.s(8),
        runSpacing: r.s(8),
        children: widget.exercise.muscleGroups.map((muscle) {
          return Container(
            padding: EdgeInsets.symmetric(
                horizontal: r.s(11), vertical: r.s(6)),
            decoration: BoxDecoration(
              color: muscle.color.withOpacity(0.14),
              borderRadius: BorderRadius.circular(r.s(10)),
              border: Border.all(
                  color: muscle.color.withOpacity(0.30), width: 0.7),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(muscle.emoji,
                    style: TextStyle(fontSize: r.fs(12))),
                SizedBox(width: r.s(5)),
                Text(
                  muscle.displayName,
                  style: GoogleFonts.inter(
                    fontSize: r.fs(11.5),
                    fontWeight: FontWeight.w800,
                    color: muscle.color,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  STATS STRIP — реальные данные из прогресса
  // ═════════════════════════════════════════════════════════
  Widget _buildStatsStrip(
      FitnessProvider provider, Color accent, _R r) {
    final records = provider.getExerciseProgress(widget.exercise.id);
    double best = 0;
    int sets = 0;
    double volume = 0;
    for (final rec in records) {
      final w = rec.bestWeight ?? 0;
      if (w > best) best = w;
      sets += rec.totalSets;
      volume += rec.totalVolume ?? 0;
    }
    final bestLabel = best > 0 ? '${best.toStringAsFixed(0)} кг' : '—';
    final setsLabel = sets > 0 ? '$sets' : '—';
    final volumeLabel = volume <= 0
        ? '—'
        : (volume >= 1000
        ? '${(volume / 1000).toStringAsFixed(1)}т'
        : '${volume.round()} кг');

    Widget metric(String value, String label, Color dot) {
      return Expanded(
        child: Padding(
          padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: r.fs(22),
                      height: 1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0)),
              const SizedBox(height: 7),
              Row(children: [
                Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                        color: dot, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8)),
                ),
              ]),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.s(18)),
      child: Row(children: [
        metric(bestLabel, 'ЛУЧШИЙ ВЕС', accent),
        Container(width: 1, height: 37, color: _Zal.line),
        metric(setsLabel, 'ПОДХОДОВ', _Zal.sage),
        Container(width: 1, height: 37, color: _Zal.line),
        metric(volumeLabel, 'ТОННАЖ', _Zal.peach),
      ]),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  TABS
  // ═════════════════════════════════════════════════════════
  Widget _buildTabs(_R r) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.s(18)),
      child: Container(
        padding: EdgeInsets.all(r.s(4)),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(14)),
          border: Border.all(color: _Zal.line),
        ),
        child: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF10160D),
          unselectedLabelColor: _Zal.muted,
          indicator: BoxDecoration(
            color: _Zal.lime,
            borderRadius: BorderRadius.circular(r.s(10)),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelStyle: GoogleFonts.inter(
              fontSize: r.fs(12), fontWeight: FontWeight.w900),
          unselectedLabelStyle: GoogleFonts.inter(
              fontSize: r.fs(12), fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'ИНФО'),
            Tab(text: 'ПРОГРЕСС'),
            Tab(text: 'ИСТОРИЯ'),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  EMPTY STATE
  // ═════════════════════════════════════════════════════════
  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required _R r,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(r.s(40)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.s(84),
              height: r.s(84),
              decoration: const BoxDecoration(
                  color: _Zal.peachSoft, shape: BoxShape.circle),
              child: Icon(icon, size: r.s(36), color: _Zal.peach),
            ),
            SizedBox(height: r.s(18)),
            Text(
              title,
              style: GoogleFonts.manrope(
                  fontSize: r.fs(17),
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: _Zal.ink),
            ),
            SizedBox(height: r.s(6)),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: r.fs(12),
                  height: 1.4,
                  color: _Zal.muted),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  INFO TAB
  // ═════════════════════════════════════════════════════════
  Widget _buildInfoTab(_R r) {
    final hasDescription = widget.exercise.description.isNotEmpty;
    final hasTips = widget.exercise.techniqueTips != null &&
        widget.exercise.techniqueTips!.isNotEmpty;
    final hasMistakes = widget.exercise.commonMistakes != null &&
        widget.exercise.commonMistakes!.isNotEmpty;

    if (!hasDescription && !hasTips && !hasMistakes) {
      return _emptyState(
        icon: Icons.info_outline_rounded,
        title: 'Нет описания',
        subtitle: 'Добавь описание через редактирование',
        r: r,
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding:
      EdgeInsets.fromLTRB(r.s(18), r.s(4), r.s(18), r.s(40)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasDescription)
            _infoSection(Icons.description_rounded, 'ОПИСАНИЕ',
                widget.exercise.description, _Zal.peach, r),
          if (hasTips) ...[
            SizedBox(height: r.s(12)),
            _infoSection(Icons.lightbulb_rounded, 'СОВЕТЫ ПО ТЕХНИКЕ',
                widget.exercise.techniqueTips!, _Zal.yellow, r),
          ],
          if (hasMistakes) ...[
            SizedBox(height: r.s(12)),
            _infoSection(Icons.warning_rounded, 'ЧАСТЫЕ ОШИБКИ',
                widget.exercise.commonMistakes!, _Zal.rose, r),
          ],
        ],
      ),
    );
  }

  Widget _infoSection(IconData icon, String title, String content,
      Color accent, _R r) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.s(14)),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(r.s(16)),
        border: Border.all(color: _Zal.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: r.s(30),
                height: r.s(30),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(r.s(9)),
                ),
                child: Icon(icon, color: accent, size: r.s(15)),
              ),
              SizedBox(width: r.s(9)),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: r.fs(10),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: r.s(10)),
          Text(
            content,
            style: GoogleFonts.inter(
              fontSize: r.fs(13.5),
              height: 1.55,
              fontWeight: FontWeight.w500,
              color: _Zal.ink,
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  PROGRESS TAB
  // ═════════════════════════════════════════════════════════
  Widget _buildProgressTab(
      FitnessProvider provider, Color accent, _R r) {
    final progressRecords =
    provider.getExerciseProgress(widget.exercise.id);

    if (progressRecords.isEmpty) {
      return _emptyState(
        icon: Icons.show_chart_rounded,
        title: 'Нет данных',
        subtitle: 'Прогресс появится после тренировок',
        r: r,
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding:
      EdgeInsets.fromLTRB(r.s(18), r.s(4), r.s(18), r.s(40)),
      child: Container(
        padding: EdgeInsets.all(r.s(16)),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(18)),
          border: Border.all(color: _Zal.line, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child:
                  const Text('📈', style: TextStyle(fontSize: 14)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ДИНАМИКА ВЕСА',
                          style: GoogleFonts.inter(
                              color: accent,
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.3)),
                      Text('${progressRecords.length} записей',
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: r.s(16)),
            SizedBox(
              height: r.s(220),
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 20,
                    getDrawingHorizontalLine: (value) => const FlLine(
                        color: _Zal.line, strokeWidth: 0.6),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 20,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) => Text(
                          value.toStringAsFixed(0),
                          style: GoogleFonts.inter(
                              fontSize: r.fs(10), color: _Zal.muted),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 2,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt()}',
                          style: GoogleFonts.inter(
                              fontSize: r.fs(9), color: _Zal.muted),
                        ),
                      ),
                    ),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => _Zal.forest2,
                      tooltipRoundedRadius: 8,
                      getTooltipItems: (touchedSpots) =>
                          touchedSpots.map((s) {
                            return LineTooltipItem(
                              '${s.y.toStringAsFixed(0)} кг',
                              GoogleFonts.inter(
                                  color: _Zal.ink,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700),
                            );
                          }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: progressRecords
                          .asMap()
                          .entries
                          .map((e) => FlSpot(
                          e.key.toDouble(),
                          (e.value.bestWeight ?? 0).toDouble()))
                          .toList(),
                      isCurved: true,
                      color: accent,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter:
                            (spot, percent, barData, index) =>
                            FlDotCirclePainter(
                              radius: 4,
                              color: accent,
                              strokeWidth: 2,
                              strokeColor: _Zal.paper,
                            ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            accent.withOpacity(0.22),
                            accent.withOpacity(0.0),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HISTORY TAB
  // ═════════════════════════════════════════════════════════
  Widget _buildHistoryTab(FitnessProvider provider, _R r) {
    final progressRecords =
    provider.getExerciseProgress(widget.exercise.id);

    if (progressRecords.isEmpty) {
      return _emptyState(
        icon: Icons.history_rounded,
        title: 'История пуста',
        subtitle: 'История появится после тренировок',
        r: r,
      );
    }

    final sortedRecords = List<ProgressRecord>.from(progressRecords)
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding:
      EdgeInsets.fromLTRB(r.s(18), r.s(4), r.s(18), r.s(40)),
      itemCount: sortedRecords.length,
      itemBuilder: (context, index) {
        final record = sortedRecords[index];
        return Container(
          margin: EdgeInsets.only(bottom: r.s(8)),
          padding: EdgeInsets.all(r.s(12)),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(r.s(14)),
            border: Border.all(color: _Zal.line, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: r.s(38),
                height: r.s(38),
                decoration: BoxDecoration(
                  color: _Zal.peachSoft,
                  borderRadius: BorderRadius.circular(r.s(11)),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.fitness_center_rounded,
                    color: _Zal.peach, size: r.s(17)),
              ),
              SizedBox(width: r.s(11)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${record.date.day.toString().padLeft(2, '0')}.${record.date.month.toString().padLeft(2, '0')}.${record.date.year}',
                      style: GoogleFonts.inter(
                          fontSize: r.fs(12),
                          fontWeight: FontWeight.w800,
                          color: _Zal.ink),
                    ),
                    SizedBox(height: r.s(2)),
                    Text(
                      '${record.totalSets} подх. · ${(record.totalVolume ?? 0).toStringAsFixed(0)} кг',
                      style: GoogleFonts.inter(
                          fontSize: r.fs(10.5),
                          fontWeight: FontWeight.w600,
                          color: _Zal.muted),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${record.bestWeight?.toStringAsFixed(0) ?? 0} × ${record.bestReps ?? 0}',
                    style: GoogleFonts.manrope(
                        fontSize: r.fs(13),
                        fontWeight: FontWeight.w800,
                        color: _Zal.ink),
                  ),
                  SizedBox(height: r.s(2)),
                  Text(
                    '1RM: ${(record.estimated1RM ?? 0).toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                        fontSize: r.fs(10),
                        fontWeight: FontWeight.w700,
                        color: _Zal.peach),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ═════════════════════════════════════════════════════════
  //  EDIT SHEET — editorial dark
  // ═════════════════════════════════════════════════════════
  Future<void> _showEditDialog(
      BuildContext context, FitnessProvider provider, _R r) async {
    final nameController =
    TextEditingController(text: widget.exercise.name);
    final descController =
    TextEditingController(text: widget.exercise.description);
    final tipsController =
    TextEditingController(text: widget.exercise.techniqueTips ?? '');
    final mistakesController = TextEditingController(
        text: widget.exercise.commonMistakes ?? '');

    String? editImageUrl = widget.exercise.imageUrl;
    String? defaultImg;

    if (!widget.exercise.isCustom) {
      final currentUrl = widget.exercise.imageUrl;
      if (currentUrl != null &&
          currentUrl.startsWith('assets/exercise_presets/')) {
        defaultImg = currentUrl;
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: EdgeInsets.only(
            left: r.s(20),
            right: r.s(20),
            top: r.s(12),
            bottom: MediaQuery.of(ctx).viewInsets.bottom + r.s(24),
          ),
          decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(r.s(30))),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SheetHandle(),
                SizedBox(height: r.s(18)),
                Row(
                  children: [
                    Container(
                      width: r.s(42),
                      height: r.s(42),
                      decoration: BoxDecoration(
                        color: _Zal.lime.withOpacity(0.16),
                        borderRadius:
                        BorderRadius.circular(r.s(12)),
                      ),
                      child: Icon(Icons.edit_rounded,
                          color: _Zal.lime, size: r.s(20)),
                    ),
                    SizedBox(width: r.s(11)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        children: [
                          Text(
                            'РЕДАКТИРОВАТЬ',
                            style: GoogleFonts.inter(
                                color: _Zal.lime,
                                fontSize: r.fs(9),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4),
                          ),
                          SizedBox(height: r.s(2)),
                          Text(
                            'Упражнение',
                            style: GoogleFonts.manrope(
                                color: _Zal.ink,
                                fontSize: r.fs(20),
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: r.s(18)),
                _buildField(nameController, 'НАЗВАНИЕ', r),
                SizedBox(height: r.s(14)),

                // Селектор изображений
                GestureDetector(
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    final newUrl = await showExerciseImageSelector(
                      context: context,
                      currentImageUrl: editImageUrl,
                      isCustom: widget.exercise.isCustom,
                      defaultImageUrl: defaultImg,
                    );
                    if (newUrl != null) {
                      setSheetState(() => editImageUrl =
                      newUrl.isEmpty ? null : newUrl);
                    }
                  },
                  child: Container(
                    padding: EdgeInsets.all(r.s(14)),
                    decoration: BoxDecoration(
                      color: _Zal.paper,
                      borderRadius:
                      BorderRadius.circular(r.s(13)),
                      border: Border.all(color: _Zal.line),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: r.s(40),
                          height: r.s(40),
                          decoration: BoxDecoration(
                            color: _Zal.peachSoft,
                            borderRadius:
                            BorderRadius.circular(r.s(10)),
                          ),
                          child: Icon(Icons.image_rounded,
                              color: _Zal.peach, size: r.s(20)),
                        ),
                        SizedBox(width: r.s(12)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ИЗОБРАЖЕНИЕ',
                                style: GoogleFonts.inter(
                                    color: _Zal.muted,
                                    fontSize: r.fs(9),
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2),
                              ),
                              SizedBox(height: r.s(2)),
                              Text(
                                editImageUrl != null &&
                                    editImageUrl!.isNotEmpty
                                    ? 'Изменено'
                                    : 'Нажмите, чтобы выбрать',
                                style: GoogleFonts.inter(
                                    fontSize: r.fs(13),
                                    color: editImageUrl != null &&
                                        editImageUrl!.isNotEmpty
                                        ? _Zal.ink
                                        : _Zal.muted),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: _Zal.muted, size: r.s(20)),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: r.s(12)),
                _buildField(descController, 'ОПИСАНИЕ', r,
                    maxLines: 4),
                SizedBox(height: r.s(12)),
                _buildField(tipsController, 'СОВЕТЫ', r,
                    maxLines: 3),
                SizedBox(height: r.s(12)),
                _buildField(mistakesController, 'ОШИБКИ', r,
                    maxLines: 3),
                SizedBox(height: r.s(18)),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: r.s(50),
                        child: OutlinedButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            Navigator.pop(ctx);
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _Zal.ink,
                            side: const BorderSide(
                                color: _Zal.line, width: 1),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    r.s(13))),
                          ),
                          child: Text('Отмена',
                              style: GoogleFonts.inter(
                                  fontSize: r.fs(14),
                                  fontWeight: FontWeight.w700,
                                  color: _Zal.ink)),
                        ),
                      ),
                    ),
                    SizedBox(width: r.s(10)),
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: r.s(50),
                        child: FilledButton(
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            final updated = Exercise(
                              id: widget.exercise.id,
                              name: nameController.text.trim(),
                              description:
                              descController.text.trim(),
                              muscleGroups:
                              widget.exercise.muscleGroups,
                              imageUrl: editImageUrl,
                              exerciseType:
                              widget.exercise.exerciseType,
                              isCustom: widget.exercise.isCustom,
                              videoUrl: widget.exercise.videoUrl,
                              techniqueTips: tipsController
                                  .text
                                  .trim()
                                  .isNotEmpty
                                  ? tipsController.text.trim()
                                  : null,
                              commonMistakes: mistakesController
                                  .text
                                  .trim()
                                  .isNotEmpty
                                  ? mistakesController.text.trim()
                                  : null,
                              createdAt: widget.exercise.createdAt,
                              updatedAt: DateTime.now(),
                              defaultFormat:
                              widget.exercise.defaultFormat,
                            );
                            await provider.updateExercise(updated);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context)
                                .showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: [
                                    const Icon(
                                        Icons
                                            .check_circle_rounded,
                                        color: _Zal.limeDark,
                                        size: 18),
                                    const SizedBox(width: 8),
                                    Text('Изменения сохранены',
                                        style: GoogleFonts.inter(
                                            color: _Zal.ink,
                                            fontSize: 13,
                                            fontWeight:
                                            FontWeight.w700)),
                                  ],
                                ),
                                backgroundColor: _Zal.forest2,
                                behavior:
                                SnackBarBehavior.floating,
                                margin:
                                const EdgeInsets.all(16),
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                    BorderRadius.circular(
                                        14)),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            foregroundColor: _Zal.forest,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    r.s(13))),
                          ),
                          child: Text('СОХРАНИТЬ',
                              style: GoogleFonts.inter(
                                  color: _Zal.forest,
                                  fontSize: r.fs(13),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8)),
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.exercise.isCustom) ...[
                  SizedBox(height: r.s(10)),
                  SizedBox(
                    width: double.infinity,
                    height: r.s(48),
                    child: TextButton(
                      onPressed: () async {
                        HapticFeedback.mediumImpact();
                        await provider
                            .deleteExercise(widget.exercise.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) Navigator.pop(context);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: _Zal.rose,
                        backgroundColor: _Zal.roseSoft,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                            BorderRadius.circular(r.s(13))),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: r.s(17)),
                          SizedBox(width: r.s(6)),
                          Text('УДАЛИТЬ УПРАЖНЕНИЕ',
                              style: GoogleFonts.inter(
                                  color: _Zal.rose,
                                  fontSize: r.fs(11),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    nameController.dispose();
    descController.dispose();
    tipsController.dispose();
    mistakesController.dispose();
  }

  Widget _buildField(
      TextEditingController controller, String label, _R r,
      {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding:
          EdgeInsets.only(left: r.s(2), bottom: r.s(5)),
          child: Text(
            label,
            style: GoogleFonts.inter(
                fontSize: r.fs(9),
                letterSpacing: 1.2,
                color: _Zal.muted,
                fontWeight: FontWeight.w800),
          ),
        ),
        TextField(
          controller: controller,
          maxLines: maxLines,
          cursorColor: _Zal.limeDark,
          style: GoogleFonts.inter(
              fontSize: r.fs(14),
              fontWeight: FontWeight.w600,
              color: _Zal.ink),
          decoration: InputDecoration(
            filled: true,
            fillColor: _Zal.paper,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.s(13)),
                borderSide: BorderSide.none),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.s(13)),
                borderSide:
                const BorderSide(color: _Zal.line, width: 1)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.s(13)),
                borderSide: const BorderSide(
                    color: _Zal.limeDark, width: 1.3)),
            contentPadding: EdgeInsets.symmetric(
                horizontal: r.s(13), vertical: r.s(13)),
          ),
        ),
      ],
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
  const _AppImage(
      {this.path, this.fit = BoxFit.cover, this.fallback});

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

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
            color: _Zal.line,
            borderRadius: BorderRadius.circular(5))),
  );
}
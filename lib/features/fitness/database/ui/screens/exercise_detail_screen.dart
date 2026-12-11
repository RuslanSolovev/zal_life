// features/fitness/database/ui/screens/exercise_detail_screen.dart
//
// ZAL LIFE — SIGNATURE DARK EDITION
// Full-screen photographic hero, graphite surfaces, forest / lime accents.
// FitnessProvider API, models, editing, image selector, progress and history preserved.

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
// DESIGN SYSTEM
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  static const canvas = Color(0xFF090D0B);
  static const surface = Color(0xFF121914);
  static const surfaceAlt = Color(0xFF19221B);
  static const surfaceRaised = Color(0xFF202B23);

  static const ink = Color(0xFFF2F5EF);
  static const inkSoft = Color(0xFFB5BFB5);
  static const muted = Color(0xFF77847A);

  static const line = Color(0xFF263229);
  static const lineStrong = Color(0xFF354438);

  static const forest = Color(0xFF20352A);
  static const forestDeep = Color(0xFF14251C);
  static const forestSoft = Color(0xFF1B2B20);

  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB5E65E);
  static const limeSoft = Color(0xFF27351C);

  static const peach = Color(0xFFE89B67);
  static const peachSoft = Color(0xFF302219);

  static const sage = Color(0xFF75C49A);
  static const sageSoft = Color(0xFF192D22);

  static const blue = Color(0xFF80A9E8);
  static const blueSoft = Color(0xFF1D293A);

  static const rose = Color(0xFFE5828D);
  static const roseSoft = Color(0xFF321F25);

  static const yellow = Color(0xFFE0BD69);
  static const yellowSoft = Color(0xFF302A1B);

  static const shadow = Color(0x55000000);
}

class _R {
  final double scale;

  _R(BuildContext context)
      : scale = (MediaQuery.sizeOf(context).width / 390)
      .clamp(0.85, 1.2);

  double s(double value) => value * scale;
  double fs(double value) => value * scale;
}

TextStyle _display({
  double size = 24,
  Color color = _Zal.ink,
  FontWeight weight = FontWeight.w800,
  double height = 1.05,
  double spacing = -0.8,
}) {
  return GoogleFonts.manrope(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );
}

TextStyle _body({
  double size = 13,
  Color color = _Zal.inkSoft,
  FontWeight weight = FontWeight.w500,
  double height = 1.45,
  double spacing = 0,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    color: color,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );
}

TextStyle _mono({
  double size = 11,
  Color color = _Zal.ink,
  FontWeight weight = FontWeight.w800,
}) {
  return GoogleFonts.jetBrainsMono(
    fontSize: size,
    color: color,
    fontWeight: weight,
    letterSpacing: -0.4,
  );
}

// ═══════════════════════════════════════════════════════════════════
// SCREEN
// ═══════════════════════════════════════════════════════════════════

class ExerciseDetailScreen extends StatefulWidget {
  final Exercise exercise;
  final bool isDark;

  const ExerciseDetailScreen({
    super.key,
    required this.exercise,
    this.isDark = true,
  });

  @override
  State<ExerciseDetailScreen> createState() =>
      _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _entranceController;

  bool _reduceMotion = false;

  ExerciseFormat get _format => widget.exercise.resolveFormat();

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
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

  Widget _appear(double delay, Widget child) {
    if (_reduceMotion) return child;

    return AnimatedBuilder(
      animation: _entranceController,
      child: child,
      builder: (context, content) {
        final t = ((_entranceController.value - delay) / (1 - delay))
            .clamp(0.0, 1.0)
            .toDouble();

        final value = Curves.easeOutCubic.transform(t);

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)),
            child: content,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final r = _R(context);

    final accent = widget.exercise.muscleGroups.isNotEmpty
        ? widget.exercise.muscleGroups.first.color
        : _Zal.lime;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: _Zal.canvas,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: _Zal.canvas,
        body: NestedScrollView(
          physics: const BouncingScrollPhysics(),
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverToBoxAdapter(
                child: _buildHero(r, accent),
              ),

              SliverAppBar(
                pinned: true,
                toolbarHeight: r.s(58),
                backgroundColor: _Zal.canvas,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                leadingWidth: r.s(64),
                leading: Padding(
                  padding: EdgeInsets.only(
                    left: r.s(17),
                    top: r.s(8),
                    bottom: r.s(8),
                  ),
                  child: _roundAction(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context);
                    },
                    r: r,
                  ),
                ),
                title: Text(
                  widget.exercise.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _display(
                    size: r.fs(15),
                    weight: FontWeight.w800,
                  ),
                ),
                centerTitle: true,
                actions: [
                  Padding(
                    padding: EdgeInsets.only(right: r.s(17)),
                    child: _roundAction(
                      icon: Icons.edit_outlined,
                      accent: true,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _showEditDialog(context, provider, r);
                      },
                      r: r,
                    ),
                  ),
                ],
              ),

              if (widget.exercise.muscleGroups.isNotEmpty)
                SliverToBoxAdapter(
                  child: _appear(0.08, _buildMuscleSection(r)),
                ),

              SliverToBoxAdapter(child: SizedBox(height: r.s(23))),

              SliverToBoxAdapter(
                child: _appear(
                  0.15,
                  _buildPerformanceDashboard(provider, accent, r),
                ),
              ),

              SliverToBoxAdapter(child: SizedBox(height: r.s(26))),

              SliverToBoxAdapter(
                child: _appear(0.22, _buildTabs(r)),
              ),

              SliverToBoxAdapter(child: SizedBox(height: r.s(16))),
            ];
          },
          body: TabBarView(
            controller: _tabController,
            physics: const BouncingScrollPhysics(),
            children: [
              _buildInfoTab(r),
              _buildProgressTab(provider, accent, r),
              _buildHistoryTab(provider, r),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // FULL-BLEED HERO — IMAGE STARTS AT THE TOP EDGE
  // ═════════════════════════════════════════════════════════════════

  Widget _buildHero(_R r, Color accent) {
    final hasImage = widget.exercise.imageUrl != null &&
        widget.exercise.imageUrl!.isNotEmpty;
    final topInset = MediaQuery.of(context).padding.top;
    final heroSize = r.s(244);

    return Container(
      height: r.s(470) + topInset,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF17251C),
            Color(0xFF101812),
            _Zal.canvas,
          ],
          stops: [0, .56, 1],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Large, quiet radial light behind the circular exercise image.
          Positioned(
            top: topInset + r.s(20),
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: r.s(310),
                height: r.s(310),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      accent.withOpacity(.22),
                      accent.withOpacity(.07),
                      Colors.transparent,
                    ],
                    stops: const [0, .58, 1],
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            top: topInset + r.s(15),
            left: r.s(21),
            child: Row(
              children: [
                Container(
                  width: r.s(7),
                  height: r.s(7),
                  decoration: const BoxDecoration(
                    color: _Zal.lime,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _Zal.lime,
                        blurRadius: 9,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: r.s(8)),
                Text(
                  'ZAL / MOVEMENT LIBRARY',
                  style: _body(
                    size: r.fs(9),
                    color: Colors.white.withOpacity(.78),
                    weight: FontWeight.w800,
                    spacing: 1.5,
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: topInset + r.s(10),
            right: r.s(19),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.s(10),
                vertical: r.s(7),
              ),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(.055),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: Colors.white.withOpacity(.13),
                ),
              ),
              child: Text(
                '01 / 01',
                style: _mono(size: r.fs(9), color: Colors.white),
              ),
            ),
          ),

          // Circular photo with two fine rings and a soft colored halo.
          Positioned(
            top: topInset + r.s(54),
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: heroSize + r.s(18),
                height: heroSize + r.s(18),
                padding: EdgeInsets.all(r.s(8)),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(.025),
                  border: Border.all(
                    color: Colors.white.withOpacity(.13),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(.13),
                      blurRadius: 35,
                      spreadRadius: 3,
                    ),
                    const BoxShadow(
                      color: Colors.black54,
                      blurRadius: 28,
                      offset: Offset(0, 15),
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withOpacity(.55),
                      width: 1.2,
                    ),
                  ),
                  child: ClipOval(
                    child: hasImage
                        ? _AppImage(
                      path: widget.exercise.imageUrl,
                      fit: BoxFit.cover,
                      fallback: _heroFallback(accent, r),
                    )
                        : _heroFallback(accent, r),
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            left: r.s(22),
            right: r.s(22),
            bottom: r.s(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: r.s(7),
                  runSpacing: r.s(7),
                  children: [
                    _heroTag(
                      '${widget.exercise.exerciseType.emoji} ${widget.exercise.exerciseType.displayName}',
                      r,
                    ),
                    _heroTag(
                      '${_format.emoji} ${_format.shortName}',
                      r,
                    ),
                    if (widget.exercise.isCustom)
                      _heroTag('✦ МОЁ УПРАЖНЕНИЕ', r, lime: true),
                  ],
                ),
                SizedBox(height: r.s(12)),
                Text(
                  widget.exercise.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: _display(
                    size: r.fs(31),
                    color: Colors.white,
                    weight: FontWeight.w900,
                    height: 1.02,
                    spacing: -1.25,
                  ),
                ),
                SizedBox(height: r.s(9)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: r.s(23),
                      height: 2,
                      decoration: BoxDecoration(
                        color: _Zal.lime,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    SizedBox(width: r.s(8)),
                    Text(
                      'TRAIN WITH INTENTION',
                      style: _body(
                        size: r.fs(8),
                        color: Colors.white.withOpacity(.62),
                        weight: FontWeight.w800,
                        spacing: 1.6,
                      ),
                    ),
                    SizedBox(width: r.s(8)),
                    Container(
                      width: r.s(23),
                      height: 2,
                      decoration: BoxDecoration(
                        color: _Zal.lime,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroFallback(Color accent, _R r) {
    return Container(
      color: _Zal.forestDeep,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  accent.withOpacity(.34),
                  _Zal.forest,
                  _Zal.forestDeep,
                ],
              ),
            ),
            child: const SizedBox.expand(),
          ),
          Text(
            widget.exercise.exerciseType.emoji,
            style: TextStyle(
              fontSize: r.fs(86),
              color: Colors.white.withOpacity(.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroTag(String text, _R r, {bool lime = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.s(11),
        vertical: r.s(7),
      ),
      decoration: BoxDecoration(
        color: lime ? _Zal.lime : Colors.black.withOpacity(.34),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: lime ? _Zal.lime : Colors.white.withOpacity(.25),
          width: .8,
        ),
      ),
      child: Text(
        text,
        style: _body(
          size: r.fs(10),
          color: lime ? _Zal.forestDeep : Colors.white,
          weight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _roundAction({
    required IconData icon,
    required VoidCallback onTap,
    required _R r,
    bool accent = false,
  }) {
    return Material(
      color: accent ? _Zal.lime : _Zal.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: r.s(39),
          height: r.s(39),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: accent ? _Zal.lime : _Zal.line,
            ),
          ),
          child: Icon(
            icon,
            size: r.s(17),
            color: accent ? _Zal.forestDeep : _Zal.ink,
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // MUSCLE IDENTITY
  // ═════════════════════════════════════════════════════════════════

  Widget _buildMuscleSection(_R r) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(21), r.s(20), r.s(21), 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'ЗАДЕЙСТВОВАННЫЕ МЫШЦЫ',
                style: _body(
                  size: r.fs(9),
                  color: _Zal.muted,
                  weight: FontWeight.w800,
                  spacing: 1.35,
                ),
              ),
              const Spacer(),
              Text(
                '${widget.exercise.muscleGroups.length} ГРУПП',
                style: _mono(size: r.fs(9), color: _Zal.muted),
              ),
            ],
          ),
          SizedBox(height: r.s(11)),
          Wrap(
            spacing: r.s(7),
            runSpacing: r.s(8),
            children: widget.exercise.muscleGroups.map((muscle) {
              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.s(12),
                  vertical: r.s(9),
                ),
                decoration: BoxDecoration(
                  color: _Zal.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: _Zal.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      muscle.emoji,
                      style: TextStyle(fontSize: r.fs(13)),
                    ),
                    SizedBox(width: r.s(6)),
                    Text(
                      muscle.displayName,
                      style: _body(
                        size: r.fs(11),
                        color: _Zal.ink,
                        weight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: r.s(7)),
                    Container(
                      width: r.s(5),
                      height: r.s(5),
                      decoration: BoxDecoration(
                        color: muscle.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // PERFORMANCE DASHBOARD
  // ═════════════════════════════════════════════════════════════════

  Widget _buildPerformanceDashboard(
      FitnessProvider provider,
      Color accent,
      _R r,
      ) {
    final records = provider.getExerciseProgress(widget.exercise.id);

    double best = 0;
    int sets = 0;
    double volume = 0;

    for (final record in records) {
      final weight = record.bestWeight ?? 0;
      if (weight > best) best = weight;
      sets += record.totalSets;
      volume += record.totalVolume ?? 0;
    }

    final bestLabel =
    best > 0 ? best.toStringAsFixed(1).replaceAll('.0', '') : '—';

    final volumeLabel = volume <= 0
        ? '—'
        : volume >= 1000
        ? '${(volume / 1000).toStringAsFixed(1)} т'
        : '${volume.round()} кг';

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.s(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'ТВОИ РЕЗУЛЬТАТЫ',
                style: _body(
                  size: r.fs(9),
                  color: _Zal.muted,
                  weight: FontWeight.w800,
                  spacing: 1.5,
                ),
              ),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.s(9),
                  vertical: r.s(5),
                ),
                decoration: BoxDecoration(
                  color: _Zal.limeSoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_graph_rounded,
                      size: 12,
                      color: _Zal.lime,
                    ),
                    SizedBox(width: r.s(5)),
                    Text(
                      '${records.length} ТРЕНИРОВОК',
                      style: _body(
                        size: r.fs(8),
                        color: _Zal.lime,
                        weight: FontWeight.w900,
                        spacing: .5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: r.s(12)),
          Container(
            padding: EdgeInsets.all(r.s(18)),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF20382A),
                  Color(0xFF14251B),
                  Color(0xFF101A14),
                ],
              ),
              borderRadius: BorderRadius.circular(r.s(23)),
              border: Border.all(
                color: _Zal.lime.withOpacity(.14),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(.25),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -r.s(16),
                  top: -r.s(22),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    size: r.s(112),
                    color: Colors.white.withOpacity(.035),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: r.s(32),
                          height: r.s(32),
                          decoration: BoxDecoration(
                            color: _Zal.lime.withOpacity(.13),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.emoji_events_rounded,
                            color: _Zal.lime,
                            size: 17,
                          ),
                        ),
                        SizedBox(width: r.s(9)),
                        Text(
                          'ЛУЧШИЙ РЕЗУЛЬТАТ',
                          style: _body(
                            size: r.fs(9),
                            color: Colors.white.withOpacity(.68),
                            weight: FontWeight.w800,
                            spacing: 1.2,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: r.s(7),
                          height: r.s(7),
                          decoration: const BoxDecoration(
                            color: _Zal.lime,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: _Zal.lime,
                                blurRadius: 8,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.s(12)),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          bestLabel,
                          style: _display(
                            size: r.fs(49),
                            color: Colors.white,
                            weight: FontWeight.w900,
                            spacing: -2.5,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.only(
                            left: r.s(7),
                            bottom: r.s(8),
                          ),
                          child: Text(
                            best > 0 ? 'КГ' : 'НЕТ ДАННЫХ',
                            style: _body(
                              size: r.fs(10),
                              color: _Zal.lime,
                              weight: FontWeight.w900,
                              spacing: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.s(16)),
                    Container(
                      height: 1,
                      color: Colors.white.withOpacity(.13),
                    ),
                    SizedBox(height: r.s(15)),
                    Row(
                      children: [
                        Expanded(
                          child: _darkMetric(
                            value: '$sets',
                            label: 'ВСЕГО ПОДХОДОВ',
                            icon: Icons.repeat_rounded,
                            r: r,
                          ),
                        ),
                        Container(
                          height: r.s(36),
                          width: 1,
                          color: Colors.white.withOpacity(.13),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: r.s(16)),
                            child: _darkMetric(
                              value: volumeLabel,
                              label: 'ОБЩИЙ ТОННАЖ',
                              icon: Icons.fitness_center_rounded,
                              r: r,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _darkMetric({
    required String value,
    required String label,
    required IconData icon,
    required _R r,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: r.s(12), color: _Zal.lime),
            SizedBox(width: r.s(5)),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _body(
                  size: r.fs(8),
                  color: Colors.white.withOpacity(.58),
                  weight: FontWeight.w800,
                  spacing: .4,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: r.s(6)),
        Text(
          value,
          style: _display(
            size: r.fs(20),
            color: Colors.white,
            weight: FontWeight.w800,
            spacing: -.8,
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // TAB NAVIGATION
  // ═════════════════════════════════════════════════════════════════

  Widget _buildTabs(_R r) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.s(18)),
      child: Container(
        padding: EdgeInsets.all(r.s(4)),
        decoration: BoxDecoration(
          color: _Zal.surface,
          borderRadius: BorderRadius.circular(r.s(16)),
          border: Border.all(color: _Zal.line),
        ),
        child: TabBar(
          controller: _tabController,
          labelColor: _Zal.forestDeep,
          unselectedLabelColor: _Zal.muted,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          indicator: BoxDecoration(
            color: _Zal.lime,
            borderRadius: BorderRadius.circular(r.s(12)),
          ),
          labelStyle: _body(
            size: r.fs(10),
            color: _Zal.forestDeep,
            weight: FontWeight.w900,
            spacing: .5,
          ),
          unselectedLabelStyle: _body(
            size: r.fs(10),
            color: _Zal.muted,
            weight: FontWeight.w800,
            spacing: .4,
          ),
          tabs: const [
            Tab(height: 40, text: 'ОБ УПРАЖНЕНИИ'),
            Tab(height: 40, text: 'ПРОГРЕСС'),
            Tab(height: 40, text: 'ИСТОРИЯ'),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EMPTY STATE
  // ═════════════════════════════════════════════════════════════════

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required _R r,
  }) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(r.s(35)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.s(76),
              height: r.s(76),
              decoration: BoxDecoration(
                color: _Zal.forestSoft,
                borderRadius: BorderRadius.circular(r.s(24)),
                border: Border.all(color: _Zal.line),
              ),
              child: Icon(
                icon,
                size: r.s(30),
                color: _Zal.lime,
              ),
            ),
            SizedBox(height: r.s(19)),
            Text(
              title,
              textAlign: TextAlign.center,
              style: _display(
                size: r.fs(20),
                weight: FontWeight.w800,
              ),
            ),
            SizedBox(height: r.s(7)),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: _body(
                size: r.fs(12),
                color: _Zal.muted,
                height: 1.55,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // INFO TAB
  // ═════════════════════════════════════════════════════════════════

  Widget _buildInfoTab(_R r) {
    final hasDescription = widget.exercise.description.isNotEmpty;
    final hasTips = widget.exercise.techniqueTips != null &&
        widget.exercise.techniqueTips!.isNotEmpty;
    final hasMistakes = widget.exercise.commonMistakes != null &&
        widget.exercise.commonMistakes!.isNotEmpty;

    if (!hasDescription && !hasTips && !hasMistakes) {
      return _emptyState(
        icon: Icons.menu_book_rounded,
        title: 'Пока нет описания',
        subtitle:
        'Добавь информацию об упражнении, чтобы она всегда была под рукой',
        r: r,
      );
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        r.s(19),
        r.s(3),
        r.s(19),
        r.s(45),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionEyebrow('EXERCISE GUIDE', 'ТЕХНИКА И ВЫПОЛНЕНИЕ', r),
          SizedBox(height: r.s(13)),
          if (hasDescription)
            _editorialInfoCard(
              number: '01',
              icon: Icons.subject_rounded,
              title: 'Описание',
              subtitle: 'ОСНОВНАЯ ИНФОРМАЦИЯ',
              content: widget.exercise.description,
              accent: _Zal.lime,
              r: r,
            ),
          if (hasTips) ...[
            SizedBox(height: r.s(11)),
            _editorialInfoCard(
              number: '02',
              icon: Icons.lightbulb_outline_rounded,
              title: 'Техника выполнения',
              subtitle: 'СОВЕТЫ И РЕКОМЕНДАЦИИ',
              content: widget.exercise.techniqueTips!,
              accent: _Zal.yellow,
              r: r,
            ),
          ],
          if (hasMistakes) ...[
            SizedBox(height: r.s(11)),
            _editorialInfoCard(
              number: '03',
              icon: Icons.shield_outlined,
              title: 'Частые ошибки',
              subtitle: 'НА ЧТО ОБРАТИТЬ ВНИМАНИЕ',
              content: widget.exercise.commonMistakes!,
              accent: _Zal.rose,
              r: r,
            ),
          ],
          SizedBox(height: r.s(19)),
          Container(
            padding: EdgeInsets.all(r.s(16)),
            decoration: BoxDecoration(
              color: _Zal.limeSoft,
              borderRadius: BorderRadius.circular(r.s(18)),
              border: Border.all(
                color: _Zal.lime.withOpacity(.10),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.tips_and_updates_outlined,
                  color: _Zal.lime,
                  size: 21,
                ),
                SizedBox(width: r.s(11)),
                Expanded(
                  child: Text(
                    'Качество каждого повторения важнее количества. Сохраняй контроль движения.',
                    style: _body(
                      size: r.fs(11),
                      color: _Zal.inkSoft,
                      weight: FontWeight.w600,
                      height: 1.45,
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

  Widget _sectionEyebrow(String english, String russian, _R r) {
    return Row(
      children: [
        Container(
          width: r.s(4),
          height: r.s(27),
          decoration: BoxDecoration(
            color: _Zal.lime,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        SizedBox(width: r.s(10)),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                english,
                style: _body(
                  size: r.fs(8),
                  color: _Zal.muted,
                  weight: FontWeight.w800,
                  spacing: 1.3,
                ),
              ),
              Text(
                russian,
                style: _display(
                  size: r.fs(14),
                  weight: FontWeight.w800,
                  spacing: -.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _editorialInfoCard({
    required String number,
    required IconData icon,
    required String title,
    required String subtitle,
    required String content,
    required Color accent,
    required _R r,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.s(17)),
      decoration: BoxDecoration(
        color: _Zal.surface,
        borderRadius: BorderRadius.circular(r.s(19)),
        border: Border.all(color: _Zal.line),
        boxShadow: const [
          BoxShadow(
            color: _Zal.shadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: r.s(36),
                height: r.s(36),
                decoration: BoxDecoration(
                  color: accent.withOpacity(.12),
                  borderRadius: BorderRadius.circular(r.s(11)),
                ),
                child: Icon(
                  icon,
                  size: r.s(18),
                  color: accent,
                ),
              ),
              SizedBox(width: r.s(10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle,
                      style: _body(
                        size: r.fs(8),
                        color: _Zal.muted,
                        weight: FontWeight.w800,
                        spacing: .9,
                      ),
                    ),
                    SizedBox(height: r.s(2)),
                    Text(
                      title,
                      style: _display(
                        size: r.fs(15),
                        weight: FontWeight.w800,
                        spacing: -.4,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                number,
                style: _mono(
                  size: r.fs(12),
                  color: _Zal.lineStrong,
                ),
              ),
            ],
          ),
          SizedBox(height: r.s(14)),
          Container(height: 1, color: _Zal.line),
          SizedBox(height: r.s(13)),
          Text(
            content,
            style: _body(
              size: r.fs(13),
              color: _Zal.inkSoft,
              weight: FontWeight.w500,
              height: 1.65,
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // PROGRESS TAB
  // ═════════════════════════════════════════════════════════════════

  Widget _buildProgressTab(
      FitnessProvider provider,
      Color accent,
      _R r,
      ) {
    final records = provider.getExerciseProgress(widget.exercise.id);

    if (records.isEmpty) {
      return _emptyState(
        icon: Icons.insights_rounded,
        title: 'Прогресс начнётся здесь',
        subtitle:
        'После первой тренировки здесь появится график изменения рабочего веса и история результатов.',
        r: r,
      );
    }

    final validRecords = records
        .where((record) => (record.bestWeight ?? 0) > 0)
        .toList();

    final weights = validRecords
        .map((record) => (record.bestWeight ?? 0).toDouble())
        .toList();

    final maxWeight =
    weights.isEmpty ? 0.0 : weights.reduce((a, b) => a > b ? a : b);
    final minWeight =
    weights.isEmpty ? 0.0 : weights.reduce((a, b) => a < b ? a : b);

    final firstWeight = weights.isEmpty ? 0.0 : weights.first;
    final lastWeight = weights.isEmpty ? 0.0 : weights.last;
    final difference = lastWeight - firstWeight;

    final range = (maxWeight - minWeight).abs();
    final interval = range <= 0
        ? (maxWeight <= 0 ? 10.0 : maxWeight / 4)
        : range / 3;

    final chartMin =
    (minWeight - interval).clamp(0.0, double.infinity).toDouble();
    final chartMax = maxWeight + interval;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        r.s(18),
        r.s(3),
        r.s(18),
        r.s(45),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionEyebrow('STRENGTH ANALYTICS', 'ДИНАМИКА СИЛЫ', r),
          SizedBox(height: r.s(14)),
          Container(
            padding: EdgeInsets.all(r.s(17)),
            decoration: BoxDecoration(
              color: _Zal.surface,
              borderRadius: BorderRadius.circular(r.s(22)),
              border: Border.all(color: _Zal.line),
              boxShadow: const [
                BoxShadow(
                  color: _Zal.shadow,
                  blurRadius: 16,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ЛУЧШИЙ РАБОЧИЙ ВЕС',
                            style: _body(
                              size: r.fs(8),
                              color: _Zal.muted,
                              weight: FontWeight.w800,
                              spacing: 1,
                            ),
                          ),
                          SizedBox(height: r.s(4)),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                maxWeight.toStringAsFixed(1).replaceAll('.0', ''),
                                style: _display(
                                  size: r.fs(36),
                                  weight: FontWeight.w900,
                                  spacing: -1.5,
                                ),
                              ),
                              Padding(
                                padding: EdgeInsets.only(
                                  left: r.s(5),
                                  bottom: r.s(6),
                                ),
                                child: Text(
                                  'КГ',
                                  style: _body(
                                    size: r.fs(10),
                                    color: _Zal.muted,
                                    weight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.s(10),
                        vertical: r.s(8),
                      ),
                      decoration: BoxDecoration(
                        color: difference >= 0
                            ? _Zal.sageSoft
                            : _Zal.roseSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Icon(
                            difference >= 0
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            color: difference >= 0
                                ? _Zal.sage
                                : _Zal.rose,
                            size: 17,
                          ),
                          Text(
                            '${difference >= 0 ? '+' : ''}${difference.toStringAsFixed(1)} кг',
                            style: _body(
                              size: r.fs(10),
                              color: difference >= 0
                                  ? _Zal.sage
                                  : _Zal.rose,
                              weight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: r.s(17)),
                Container(height: 1, color: _Zal.line),
                SizedBox(height: r.s(14)),
                Row(
                  children: [
                    _chartLegend(
                      color: accent,
                      label: 'РАБОЧИЙ ВЕС',
                      r: r,
                    ),
                    const Spacer(),
                    Text(
                      '${records.length} ЗАПИСЕЙ',
                      style: _mono(
                        size: r.fs(8),
                        color: _Zal.muted,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: r.s(18)),
                if (validRecords.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: r.s(35)),
                    child: Center(
                      child: Text(
                        'Нет записей с указанным весом',
                        style: _body(color: _Zal.muted),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: r.s(220),
                    child: LineChart(
                      LineChartData(
                        minY: chartMin,
                        maxY: chartMax <= chartMin
                            ? chartMin + 10
                            : chartMax,
                        minX: 0,
                        maxX: (validRecords.length - 1)
                            .clamp(1, double.infinity)
                            .toDouble(),
                        clipData: const FlClipData.all(),
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: interval > 0 ? interval : 10,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: _Zal.line,
                            strokeWidth: .8,
                            dashArray: [4, 5],
                          ),
                        ),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: r.s(37),
                              interval: interval > 0 ? interval : 10,
                              getTitlesWidget: (value, meta) {
                                return Padding(
                                  padding: EdgeInsets.only(right: r.s(5)),
                                  child: Text(
                                    value.toStringAsFixed(0),
                                    style: _mono(
                                      size: r.fs(8),
                                      color: _Zal.muted,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: validRecords.length > 5
                                  ? (validRecords.length / 4).ceilToDouble()
                                  : 1,
                              reservedSize: r.s(24),
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 ||
                                    index >= validRecords.length) {
                                  return const SizedBox.shrink();
                                }

                                final date = validRecords[index].date;

                                return Padding(
                                  padding: EdgeInsets.only(top: r.s(7)),
                                  child: Text(
                                    '${date.day}.${date.month}',
                                    style: _body(
                                      size: r.fs(8),
                                      color: _Zal.muted,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipColor: (_) => _Zal.surfaceRaised,
                            tooltipRoundedRadius: 10,
                            getTooltipItems: (spots) {
                              return spots.map((spot) {
                                return LineTooltipItem(
                                  '${spot.y.toStringAsFixed(1)} кг',
                                  _body(
                                    size: r.fs(11),
                                    color: _Zal.ink,
                                    weight: FontWeight.w800,
                                  ),
                                );
                              }).toList();
                            },
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: validRecords
                                .asMap()
                                .entries
                                .map(
                                  (entry) => FlSpot(
                                entry.key.toDouble(),
                                (entry.value.bestWeight ?? 0).toDouble(),
                              ),
                            )
                                .toList(),
                            isCurved: true,
                            curveSmoothness: .24,
                            color: accent,
                            barWidth: 3,
                            isStrokeCapRound: true,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (spot, percent, barData, index) {
                                return FlDotCirclePainter(
                                  radius: 3.5,
                                  color: accent,
                                  strokeWidth: 2,
                                  strokeColor: _Zal.surface,
                                );
                              },
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  accent.withOpacity(.22),
                                  accent.withOpacity(.01),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(height: r.s(17)),
          _buildProgressInsight(
            records.length,
            minWeight,
            maxWeight,
            difference,
            r,
          ),
        ],
      ),
    );
  }

  Widget _chartLegend({
    required Color color,
    required String label,
    required _R r,
  }) {
    return Row(
      children: [
        Container(
          width: r.s(7),
          height: r.s(7),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: r.s(6)),
        Text(
          label,
          style: _body(
            size: r.fs(8),
            color: _Zal.inkSoft,
            weight: FontWeight.w800,
            spacing: .5,
          ),
        ),
      ],
    );
  }

  Widget _buildProgressInsight(
      int count,
      double min,
      double max,
      double difference,
      _R r,
      ) {
    return Container(
      padding: EdgeInsets.all(r.s(16)),
      decoration: BoxDecoration(
        color: _Zal.limeSoft,
        borderRadius: BorderRadius.circular(r.s(18)),
        border: Border.all(
          color: _Zal.lime.withOpacity(.10),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: r.s(34),
            height: r.s(34),
            decoration: BoxDecoration(
              color: _Zal.surfaceRaised,
              borderRadius: BorderRadius.circular(r.s(11)),
            ),
            child: const Icon(
              Icons.insights_rounded,
              color: _Zal.lime,
              size: 18,
            ),
          ),
          SizedBox(width: r.s(11)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ТВОЯ ДИНАМИКА',
                  style: _body(
                    size: r.fs(9),
                    color: _Zal.lime,
                    weight: FontWeight.w900,
                    spacing: .8,
                  ),
                ),
                SizedBox(height: r.s(5)),
                Text(
                  'Зафиксировано $count записей. ${difference > 0 ? 'Рабочий вес вырос на ${difference.toStringAsFixed(1)} кг.' : difference < 0 ? 'Последний показатель ниже первого на ${difference.abs().toStringAsFixed(1)} кг.' : 'Сохраняй регулярность и продолжай отслеживать результаты.'}',
                  style: _body(
                    size: r.fs(11),
                    color: _Zal.inkSoft,
                    weight: FontWeight.w600,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // HISTORY TAB — TIMELINE
  // ═════════════════════════════════════════════════════════════════

  Widget _buildHistoryTab(FitnessProvider provider, _R r) {
    final records = provider.getExerciseProgress(widget.exercise.id);

    if (records.isEmpty) {
      return _emptyState(
        icon: Icons.history_rounded,
        title: 'История пока пуста',
        subtitle:
        'После тренировок здесь появятся все результаты упражнения.',
        r: r,
      );
    }

    final sortedRecords = List<ProgressRecord>.from(records)
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        r.s(19),
        r.s(3),
        r.s(19),
        r.s(45),
      ),
      itemCount: sortedRecords.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: EdgeInsets.only(bottom: r.s(16)),
            child: _sectionEyebrow(
              'TRAINING ARCHIVE',
              'ТРЕНИРОВОЧНЫЕ СЕССИИ',
              r,
            ),
          );
        }

        final record = sortedRecords[index - 1];
        final isLast = index == sortedRecords.length;

        final dateLabel =
            '${record.date.day.toString().padLeft(2, '0')}.${record.date.month.toString().padLeft(2, '0')}.${record.date.year}';

        final weight = record.bestWeight ?? 0;
        final reps = record.bestReps ?? 0;
        final volume = record.totalVolume ?? 0;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: r.s(29),
                child: Column(
                  children: [
                    Container(
                      width: r.s(13),
                      height: r.s(13),
                      decoration: BoxDecoration(
                        color: index == 1 ? _Zal.lime : _Zal.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: index == 1
                              ? _Zal.lime
                              : _Zal.lineStrong,
                          width: 2,
                        ),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 1.2,
                          color: _Zal.lineStrong,
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(bottom: r.s(11)),
                  padding: EdgeInsets.all(r.s(14)),
                  decoration: BoxDecoration(
                    color: _Zal.surface,
                    borderRadius: BorderRadius.circular(r.s(17)),
                    border: Border.all(color: _Zal.line),
                    boxShadow: const [
                      BoxShadow(
                        color: _Zal.shadow,
                        blurRadius: 11,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dateLabel,
                              style: _display(
                                size: r.fs(14),
                                weight: FontWeight.w800,
                                spacing: -.3,
                              ),
                            ),
                          ),
                          if (index == 1)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: r.s(8),
                                vertical: r.s(5),
                              ),
                              decoration: BoxDecoration(
                                color: _Zal.limeSoft,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'ПОСЛЕДНЯЯ',
                                style: _body(
                                  size: r.fs(8),
                                  color: _Zal.lime,
                                  weight: FontWeight.w900,
                                  spacing: .5,
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: r.s(12)),
                      Row(
                        children: [
                          Expanded(
                            child: _historyMetric(
                              '$weight × $reps',
                              'ЛУЧШИЙ ПОДХОД',
                              r,
                            ),
                          ),
                          Expanded(
                            child: _historyMetric(
                              '${record.totalSets}',
                              'ПОДХОДОВ',
                              r,
                            ),
                          ),
                          Expanded(
                            child: _historyMetric(
                              volume >= 1000
                                  ? '${(volume / 1000).toStringAsFixed(1)} т'
                                  : '${volume.round()} кг',
                              'ТОННАЖ',
                              r,
                            ),
                          ),
                        ],
                      ),
                      if ((record.estimated1RM ?? 0) > 0) ...[
                        SizedBox(height: r.s(12)),
                        Container(height: 1, color: _Zal.line),
                        SizedBox(height: r.s(10)),
                        Row(
                          children: [
                            const Icon(
                              Icons.bolt_rounded,
                              color: _Zal.peach,
                              size: 15,
                            ),
                            SizedBox(width: r.s(5)),
                            Text(
                              'Расчётный 1RM',
                              style: _body(
                                size: r.fs(10),
                                color: _Zal.muted,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              '${record.estimated1RM!.toStringAsFixed(1).replaceAll('.0', '')} кг',
                              style: _display(
                                size: r.fs(13),
                                color: _Zal.lime,
                                weight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _historyMetric(String value, String label, _R r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _display(
            size: r.fs(15),
            weight: FontWeight.w900,
            spacing: -.5,
          ),
        ),
        SizedBox(height: r.s(4)),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _body(
            size: r.fs(7),
            color: _Zal.muted,
            weight: FontWeight.w800,
            spacing: .4,
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // EDIT SHEET
  // ═════════════════════════════════════════════════════════════════

  Future<void> _showEditDialog(
      BuildContext context,
      FitnessProvider provider,
      _R r,
      ) async {
    final nameController =
    TextEditingController(text: widget.exercise.name);
    final descController =
    TextEditingController(text: widget.exercise.description);
    final tipsController =
    TextEditingController(text: widget.exercise.techniqueTips ?? '');
    final mistakesController = TextEditingController(
      text: widget.exercise.commonMistakes ?? '',
    );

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
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(.65),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * .92,
              ),
              padding: EdgeInsets.only(
                left: r.s(21),
                right: r.s(21),
                top: r.s(12),
                bottom: MediaQuery.of(ctx).viewInsets.bottom + r.s(22),
              ),
              decoration: BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(r.s(29)),
                ),
                border: Border.all(color: _Zal.line),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SheetHandle(),
                    SizedBox(height: r.s(22)),
                    Row(
                      children: [
                        Container(
                          width: r.s(47),
                          height: r.s(47),
                          decoration: BoxDecoration(
                            color: _Zal.lime,
                            borderRadius: BorderRadius.circular(r.s(15)),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            color: _Zal.forestDeep,
                            size: 22,
                          ),
                        ),
                        SizedBox(width: r.s(12)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ZAL / CUSTOMIZE',
                                style: _body(
                                  size: r.fs(9),
                                  color: _Zal.muted,
                                  weight: FontWeight.w800,
                                  spacing: 1.4,
                                ),
                              ),
                              SizedBox(height: r.s(3)),
                              Text(
                                'Редактировать',
                                style: _display(
                                  size: r.fs(22),
                                  weight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Material(
                          color: _Zal.surface,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.pop(ctx),
                            child: SizedBox(
                              width: r.s(37),
                              height: r.s(37),
                              child: const Icon(
                                Icons.close_rounded,
                                color: _Zal.inkSoft,
                                size: 19,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.s(23)),
                    _buildField(
                      nameController,
                      'НАЗВАНИЕ УПРАЖНЕНИЯ',
                      r,
                    ),
                    SizedBox(height: r.s(15)),
                    _buildImageSelector(
                      r: r,
                      imageUrl: editImageUrl,
                      onTap: () async {
                        HapticFeedback.selectionClick();
                        final newUrl = await showExerciseImageSelector(
                          context: context,
                          currentImageUrl: editImageUrl,
                          isCustom: widget.exercise.isCustom,
                          defaultImageUrl: defaultImg,
                        );
                        if (newUrl != null) {
                          setSheetState(() {
                            editImageUrl = newUrl.isEmpty ? null : newUrl;
                          });
                        }
                      },
                    ),
                    SizedBox(height: r.s(15)),
                    _buildField(
                      descController,
                      'ОПИСАНИЕ',
                      r,
                      maxLines: 4,
                    ),
                    SizedBox(height: r.s(13)),
                    _buildField(
                      tipsController,
                      'СОВЕТЫ ПО ТЕХНИКЕ',
                      r,
                      maxLines: 3,
                    ),
                    SizedBox(height: r.s(13)),
                    _buildField(
                      mistakesController,
                      'ЧАСТЫЕ ОШИБКИ',
                      r,
                      maxLines: 3,
                    ),
                    SizedBox(height: r.s(22)),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: r.s(52),
                            child: OutlinedButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                Navigator.pop(ctx);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: _Zal.ink,
                                side: const BorderSide(
                                  color: _Zal.lineStrong,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    r.s(15),
                                  ),
                                ),
                              ),
                              child: Text(
                                'Отмена',
                                style: _body(
                                  size: r.fs(13),
                                  color: _Zal.ink,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: r.s(10)),
                        Expanded(
                          flex: 2,
                          child: SizedBox(
                            height: r.s(52),
                            child: FilledButton(
                              onPressed: () async {
                                if (nameController.text.trim().isEmpty) {
                                  HapticFeedback.heavyImpact();
                                  return;
                                }

                                HapticFeedback.mediumImpact();

                                final updated = Exercise(
                                  id: widget.exercise.id,
                                  name: nameController.text.trim(),
                                  description: descController.text.trim(),
                                  muscleGroups: widget.exercise.muscleGroups,
                                  imageUrl: editImageUrl,
                                  exerciseType: widget.exercise.exerciseType,
                                  isCustom: widget.exercise.isCustom,
                                  videoUrl: widget.exercise.videoUrl,
                                  techniqueTips:
                                  tipsController.text.trim().isNotEmpty
                                      ? tipsController.text.trim()
                                      : null,
                                  commonMistakes:
                                  mistakesController.text.trim().isNotEmpty
                                      ? mistakesController.text.trim()
                                      : null,
                                  createdAt: widget.exercise.createdAt,
                                  updatedAt: DateTime.now(),
                                  defaultFormat:
                                  widget.exercise.defaultFormat,
                                );

                                await provider.updateExercise(updated);

                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                }

                                if (!context.mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: _Zal.lime,
                                          size: 19,
                                        ),
                                        SizedBox(width: r.s(9)),
                                        Text(
                                          'Изменения сохранены',
                                          style: _body(
                                            color: Colors.white,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    backgroundColor: _Zal.surfaceRaised,
                                    behavior: SnackBarBehavior.floating,
                                    margin: EdgeInsets.all(r.s(15)),
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                      BorderRadius.circular(r.s(15)),
                                    ),
                                  ),
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: _Zal.lime,
                                foregroundColor: _Zal.forestDeep,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    r.s(15),
                                  ),
                                ),
                              ),
                              child: Text(
                                'СОХРАНИТЬ',
                                style: _body(
                                  size: r.fs(12),
                                  color: _Zal.forestDeep,
                                  weight: FontWeight.w900,
                                  spacing: .7,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (widget.exercise.isCustom) ...[
                      SizedBox(height: r.s(12)),
                      SizedBox(
                        width: double.infinity,
                        height: r.s(49),
                        child: TextButton(
                          onPressed: () async {
                            HapticFeedback.mediumImpact();
                            await provider.deleteExercise(
                              widget.exercise.id,
                            );

                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) Navigator.pop(context);
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: _Zal.rose,
                            backgroundColor: _Zal.roseSoft,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.s(14)),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                              ),
                              SizedBox(width: r.s(7)),
                              Text(
                                'УДАЛИТЬ УПРАЖНЕНИЕ',
                                style: _body(
                                  size: r.fs(10),
                                  color: _Zal.rose,
                                  weight: FontWeight.w900,
                                  spacing: .8,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    descController.dispose();
    tipsController.dispose();
    mistakesController.dispose();
  }

  // ═════════════════════════════════════════════════════════════════
  // IMAGE SELECTOR
  // ═════════════════════════════════════════════════════════════════

  Widget _buildImageSelector({
    required _R r,
    required String? imageUrl,
    required VoidCallback onTap,
  }) {
    final hasImage = imageUrl != null && imageUrl.isNotEmpty;

    return Material(
      color: _Zal.surface,
      borderRadius: BorderRadius.circular(r.s(17)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.s(17)),
        child: Container(
          padding: EdgeInsets.all(r.s(12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.s(17)),
            border: Border.all(color: _Zal.line),
          ),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: r.s(60),
                  height: r.s(60),
                  child: hasImage
                      ? _AppImage(
                    path: imageUrl,
                    fit: BoxFit.cover,
                    fallback: _imagePlaceholder(r),
                  )
                      : _imagePlaceholder(r),
                ),
              ),
              SizedBox(width: r.s(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ИЗОБРАЖЕНИЕ',
                      style: _body(
                        size: r.fs(8),
                        color: _Zal.muted,
                        weight: FontWeight.w900,
                        spacing: 1.1,
                      ),
                    ),
                    SizedBox(height: r.s(5)),
                    Text(
                      hasImage
                          ? 'Изображение выбрано'
                          : 'Добавить изображение',
                      style: _display(
                        size: r.fs(13),
                        weight: FontWeight.w800,
                        spacing: -.3,
                      ),
                    ),
                    SizedBox(height: r.s(3)),
                    Text(
                      'Нажми, чтобы изменить',
                      style: _body(
                        size: r.fs(10),
                        color: _Zal.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: r.s(32),
                height: r.s(32),
                decoration: BoxDecoration(
                  color: _Zal.surfaceAlt,
                  borderRadius: BorderRadius.circular(r.s(10)),
                ),
                child: const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: _Zal.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder(_R r) {
    return Container(
      color: _Zal.forestSoft,
      child: const Icon(
        Icons.add_photo_alternate_outlined,
        color: _Zal.lime,
        size: 23,
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════
  // FORM FIELDS
  // ═════════════════════════════════════════════════════════════════

  Widget _buildField(
      TextEditingController controller,
      String label,
      _R r, {
        int maxLines = 1,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: r.s(3),
            bottom: r.s(7),
          ),
          child: Text(
            label,
            style: _body(
              size: r.fs(9),
              color: _Zal.muted,
              weight: FontWeight.w900,
              spacing: 1.1,
            ),
          ),
        ),
        TextField(
          controller: controller,
          maxLines: maxLines,
          cursorColor: _Zal.lime,
          textCapitalization: TextCapitalization.sentences,
          style: _body(
            size: r.fs(13),
            color: _Zal.ink,
            weight: FontWeight.w600,
            height: 1.5,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: _Zal.surface,
            hintText: 'Введите текст...',
            hintStyle: _body(
              size: r.fs(12),
              color: _Zal.muted,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: const BorderSide(
                color: _Zal.line,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: const BorderSide(
                color: _Zal.lime,
                width: 1.3,
              ),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.s(14),
              vertical: r.s(14),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SHARED IMAGE WIDGET
// ═══════════════════════════════════════════════════════════════════

class _AppImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? fallback;

  const _AppImage({
    this.path,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final source = path;
    final placeholder = fallback ?? const SizedBox.shrink();

    if (source == null || source.isEmpty) {
      return placeholder;
    }

    if (source.startsWith('assets/')) {
      return Image.asset(
        source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (source.startsWith('http://') ||
        source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return Image.file(
      File(source),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// SHEET HANDLE
// ═══════════════════════════════════════════════════════════════════

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 39,
        height: 4,
        decoration: BoxDecoration(
          color: _Zal.lineStrong,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
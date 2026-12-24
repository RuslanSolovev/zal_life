// features/fitness/database/ui/screens/exercise_detail_screen.dart
//
// ZAL LIFE — LIGHT EDITORIAL EDITION
// Тот же дизайн-язык, что и DayFeedScreen: палитра _Zal, бумага,
// хайрлайны, орнаменты, Manrope (заголовки/цифры) + Inter (капс).
// FitnessProvider API, модели, редактирование, выбор изображения,
// прогресс и история сохранены полностью.
//
// 🆕 Адаптировано под глобальную тему ZalThemeProvider.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/theme/zal_theme.dart';
import '../../../models/enums.dart';
import '../../../models/fitness_models.dart';
import '../../../models/helpers.dart';
import '../../../providers/fitness_provider.dart';
import '../widgets/exercise_image_selector.dart';

// ═══════════════════════════════════════════════════════════════════
// DESIGN SYSTEM — эталон DayFeedScreen (light editorial)
// 🆕 Proxy to Global Theme
// ═══════════════════════════════════════════════════════════════════

class _Zal {
  static Color get canvas => Zal.canvas;
  static Color get paper => Zal.paper;
  static Color get paperAlt => Zal.paperAlt;

  static Color get ink => Zal.ink;
  static Color get inkSoft => Zal.muted;
  static Color get muted => Zal.muted;

  static Color get line => Zal.line;
  static Color get lineStrong => Zal.line;

  static Color get forest => Zal.forest;
  static Color get lime => Zal.lime;
  static Color get sage => Zal.sage;
  static Color get sageSoft => Zal.sageSoft;

  static Color get peach => Zal.peach;
  static Color get peachSoft => Zal.peachSoft;

  static Color get blue => Zal.blue;
  static Color get blueSoft => Zal.blueSoft;

  static Color get rose => Zal.rose;
  static Color get roseSoft => Zal.roseSoft;

  static Color get yellow => Zal.yellow;
  static Color get yellowSoft => Zal.yellowSoft;

  static Color get track => Zal.track;
  static Color get gold => Zal.gold;

  static Color get shadow => Zal.isDark ? Colors.black : const Color(0xFF344333);
}

class _R {
  final double scale;

  _R(BuildContext context)
      : scale = (MediaQuery.sizeOf(context).width / 390)
      .clamp(0.85, 1.2)
      .toDouble();

  double s(double value) => value * scale;
  double fs(double value) => value * scale;
}

TextStyle _display({
  double size = 24,
  Color? color,
  FontWeight weight = FontWeight.w800,
  double height = 1.05,
  double spacing = -0.8,
}) {
  return GoogleFonts.manrope(
    fontSize: size,
    color: color ?? _Zal.ink,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );
}

TextStyle _body({
  double size = 13,
  Color? color,
  FontWeight weight = FontWeight.w500,
  double height = 1.45,
  double spacing = 0,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    color: color ?? _Zal.inkSoft,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );
}

/// Цифры — Manrope с табличными фигурами (editorial-стиль вместо моно).
TextStyle _mono({
  double size = 11,
  Color? color,
  FontWeight weight = FontWeight.w800,
}) {
  return GoogleFonts.manrope(
    fontSize: size,
    color: color ?? _Zal.ink,
    fontWeight: weight,
    letterSpacing: -0.3,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

String _fmtDecimal(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

String _fmtWeight(double v) {
  final s = v.toStringAsFixed(1);
  final trimmed = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  return trimmed.replaceAll('.', ',');
}

String _fmtVolume(double volume) => volume <= 0
    ? '—'
    : volume >= 1000
    ? '${_fmtDecimal(volume / 1000, 1)} т'
    : '${volume.round()} кг';

String _plural(int n, String one, String few, String many) {
  final h = n % 100;
  final t = n % 10;
  if (h >= 11 && h <= 14) return many;
  if (t == 1) return one;
  if (t >= 2 && t <= 4) return few;
  return many;
}

BoxDecoration _surface({
  Color? color,
  double radius = 20,
  Color? borderColor,
  Gradient? gradient,
  bool shadow = true,
}) =>
    BoxDecoration(
      color: gradient != null ? null : (color ?? _Zal.paper),
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? _Zal.line),
      boxShadow: shadow
          ? [
        BoxShadow(
          color: Zal.cardShadow,
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ]
          : null,
    );

// ═══════════════════════════════════════════════════════════════════
// EDITORIAL-ЭЛЕМЕНТЫ
// ═══════════════════════════════════════════════════════════════════

class _Diamond extends StatelessWidget {
  final double size;
  final Color? color;

  const _Diamond({this.size = 4, this.color});

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi / 4,
    child: Container(width: size, height: size, color: color ?? _Zal.gold),
  );
}

class _Ornament extends StatelessWidget {
  final double width;
  final Color? color;
  final String? label;
  final double fontSize;

  const _Ornament({
    this.width = 24,
    this.color,
    this.label,
    this.fontSize = 8,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? _Zal.sage;
    Widget line(double w) => Container(width: w, height: 1, color: c);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        line(width),
        SizedBox(width: width * .28),
        _Diamond(size: 4, color: c),
        if (label != null) ...[
          SizedBox(width: width * .28),
          Text(
            label!,
            style: _body(
              size: fontSize,
              color: c,
              weight: FontWeight.w900,
              spacing: 1.6,
            ),
          ),
          SizedBox(width: width * .28),
          _Diamond(size: 4, color: c),
        ],
        SizedBox(width: width * .28),
        line(width),
      ],
    );
  }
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
    this.isDark = false,
  });

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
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
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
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
    // 🆕 Подписка на глобальную тему — пересборка при переключении.
    context.watch<ZalThemeProvider>();

    final provider = context.watch<FitnessProvider>();
    final r = _R(context);

    final accent = widget.exercise.muscleGroups.isNotEmpty
        ? widget.exercise.muscleGroups.first.color
        : _Zal.sage;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Zal.isDark
          ? SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: _Zal.canvas,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      )
          : SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: _Zal.canvas,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: _Zal.canvas,
        body: NestedScrollView(
          physics: const BouncingScrollPhysics(),
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverToBoxAdapter(child: _buildHero(r, accent)),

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
                    tooltip: 'Назад',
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
                  style: _display(size: r.fs(15), weight: FontWeight.w800),
                ),
                centerTitle: true,
                actions: [
                  Padding(
                    padding: EdgeInsets.only(right: r.s(17)),
                    child: _roundAction(
                      icon: Icons.edit_outlined,
                      tooltip: 'Редактировать',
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
              SliverToBoxAdapter(child: _appear(0.22, _buildTabs(r))),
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
  // HERO — бумажная сцена с круглой фотографией
  // ═════════════════════════════════════════════════════════════════

  Widget _buildHero(_R r, Color accent) {
    final hasImage =
        widget.exercise.imageUrl != null && widget.exercise.imageUrl!.isNotEmpty;
    final topInset = MediaQuery.of(context).padding.top;
    final heroSize = r.s(244);

    return Container(
      height: r.s(470) + topInset,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_Zal.sageSoft, _Zal.paperAlt, _Zal.canvas],
          stops: const [0, .56, 1],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Тихое цветное сияние behind круглой фотографией.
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
                      accent.withValues(alpha: .20),
                      accent.withValues(alpha: .06),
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
                _Diamond(size: 5, color: _Zal.gold),
                SizedBox(width: r.s(8)),
                Text(
                  'ZAL / MOVEMENT LIBRARY',
                  style: _body(
                    size: r.fs(9),
                    color: _Zal.sage,
                    weight: FontWeight.w900,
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
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _Zal.line),
              ),
              child: Text(
                '01 / 01',
                style: _mono(size: r.fs(9), color: _Zal.muted),
              ),
            ),
          ),

          // Круглая фотография: бумажное кольцо + акцентное кольцо.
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
                  color: _Zal.paper,
                  border: Border.all(color: _Zal.line),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: .16),
                      blurRadius: 30,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: _Zal.shadow.withValues(alpha: .10),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: .55),
                      width: 1.2,
                    ),
                  ),
                  child: ClipOval(
                    child: hasImage
                        ? _AppImage(
                      path: widget.exercise.imageUrl,
                      fit: BoxFit.cover,
                      cachePx: (heroSize * 3).round(),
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
                      '${widget.exercise.exerciseType.emoji} '
                          '${widget.exercise.exerciseType.displayName}',
                      r,
                    ),
                    _heroTag('${_format.emoji} ${_format.shortName}', r),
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
                    color: _Zal.ink,
                    weight: FontWeight.w900,
                    height: 1.02,
                    spacing: -1.25,
                  ),
                ),
                SizedBox(height: r.s(11)),
                _Ornament(
                  width: r.s(22),
                  color: _Zal.sage.withValues(alpha: .75),
                  label: 'TRAIN WITH INTENTION',
                  fontSize: r.fs(8),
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
      color: _Zal.sageSoft,
      child: Stack(
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  accent.withValues(alpha: .26),
                  _Zal.sageSoft,
                  _Zal.paperAlt,
                ],
              ),
            ),
            child: const SizedBox.expand(),
          ),
          Opacity(
            opacity: .55,
            child: Text(
              widget.exercise.exerciseType.emoji,
              style: TextStyle(fontSize: r.fs(86)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroTag(String text, _R r, {bool lime = false}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.s(11), vertical: r.s(7)),
      decoration: BoxDecoration(
        color: lime ? _Zal.lime : _Zal.paper,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: lime ? _Zal.sage.withValues(alpha: .45) : _Zal.line,
          width: .9,
        ),
      ),
      child: Text(
        text,
        style: _body(
          size: r.fs(10),
          color: lime ? _Zal.forest : _Zal.ink,
          weight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _roundAction({
    required IconData icon,
    required VoidCallback onTap,
    required _R r,
    String? tooltip,
    bool accent = false,
  }) {
    final button = Material(
      color: accent ? null : _Zal.paper,
      shape: CircleBorder(
        side: BorderSide(
          color: accent
              ? _Zal.sage.withValues(alpha: .45)
              : _Zal.sage.withValues(alpha: .32),
        ),
      ),
      child: Ink(
        decoration: accent
            ? BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_Zal.forest, _Zal.sage],
          ),
          boxShadow: [
            BoxShadow(
              color: _Zal.sage.withValues(alpha: .28),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        )
            : null,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: r.s(39),
            height: r.s(39),
            child: Icon(
              icon,
              size: r.s(17),
              color: accent ? _Zal.lime : _Zal.forest,
            ),
          ),
        ),
      ),
    );

    return tooltip == null ? button : Tooltip(message: tooltip, child: button);
  }

  // ═════════════════════════════════════════════════════════════════
  // MUSCLE IDENTITY
  // ═════════════════════════════════════════════════════════════════

  Widget _buildMuscleSection(_R r) {
    final groups = widget.exercise.muscleGroups;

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
                  color: _Zal.sage,
                  weight: FontWeight.w900,
                  spacing: 1.35,
                ),
              ),
              SizedBox(width: r.s(10)),
              Expanded(child: Container(height: 1, color: _Zal.line)),
              SizedBox(width: r.s(10)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.s(8),
                  vertical: r.s(4),
                ),
                decoration: BoxDecoration(
                  color: _Zal.sageSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${groups.length} '
                      '${_plural(groups.length, 'ГРУППА', 'ГРУППЫ', 'ГРУПП')}',
                  style: _body(
                    size: r.fs(8),
                    color: _Zal.sage,
                    weight: FontWeight.w900,
                    spacing: .8,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: r.s(11)),
          Wrap(
            spacing: r.s(7),
            runSpacing: r.s(8),
            children: groups.map((muscle) {
              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.s(12),
                  vertical: r.s(9),
                ),
                decoration: _surface(radius: 30, shadow: false),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(muscle.emoji, style: TextStyle(fontSize: r.fs(13))),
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

    final bestLabel = best > 0 ? _fmtWeight(best) : '—';
    final volumeLabel = _fmtVolume(volume);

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
                  color: _Zal.sage,
                  weight: FontWeight.w900,
                  spacing: 1.5,
                ),
              ),
              SizedBox(width: r.s(10)),
              Expanded(child: Container(height: 1, color: _Zal.line)),
              SizedBox(width: r.s(10)),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.s(9),
                  vertical: r.s(5),
                ),
                decoration: BoxDecoration(
                  color: _Zal.lime,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _Zal.sage.withValues(alpha: .30)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.auto_graph_rounded,
                        size: 12, color: _Zal.forest),
                    SizedBox(width: r.s(5)),
                    Text(
                      '${records.length} '
                          '${_plural(records.length, 'ТРЕНИРОВКА', 'ТРЕНИРОВКИ', 'ТРЕНИРОВОК')}',
                      style: _body(
                        size: r.fs(8),
                        color: _Zal.forest,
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
            decoration: _surface(
              radius: r.s(23),
              borderColor: accent.withValues(alpha: .28),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: .13),
                  _Zal.sageSoft,
                  _Zal.paper,
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(r.s(22)),
              child: Stack(
                children: [
                  Positioned(
                    right: -r.s(16),
                    top: -r.s(22),
                    child: Icon(
                      Icons.emoji_events_rounded,
                      size: r.s(112),
                      color: _Zal.gold.withValues(alpha: .09),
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
                              color: _Zal.gold.withValues(alpha: .15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.emoji_events_rounded,
                              color: _Zal.gold,
                              size: 17,
                            ),
                          ),
                          SizedBox(width: r.s(9)),
                          Expanded(
                            child: Text(
                              'ЛУЧШИЙ РЕЗУЛЬТАТ',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _body(
                                size: r.fs(9),
                                color: _Zal.muted,
                                weight: FontWeight.w900,
                                spacing: 1.2,
                              ),
                            ),
                          ),
                          _Diamond(size: 5, color: _Zal.gold),
                        ],
                      ),
                      SizedBox(height: r.s(12)),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: ShaderMask(
                                blendMode: BlendMode.srcIn,
                                shaderCallback: (bounds) =>
                                    LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [_Zal.forest, _Zal.sage],
                                    ).createShader(bounds),
                                child: Text(
                                  bestLabel,
                                  style: _mono(
                                    size: r.fs(49),
                                    color: Colors.white,
                                    weight: FontWeight.w900,
                                  ).copyWith(letterSpacing: -2.5, height: 1),
                                ),
                              ),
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
                                color: best > 0 ? _Zal.sage : _Zal.muted,
                                weight: FontWeight.w900,
                                spacing: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: r.s(16)),
                      SizedBox(
                        height: 1,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _DashedLinePainter(
                            color: _Zal.muted.withValues(alpha: .35),
                          ),
                        ),
                      ),
                      SizedBox(height: r.s(15)),
                      Row(
                        children: [
                          Expanded(
                            child: _paperMetric(
                              value: '$sets',
                              label: 'ВСЕГО ПОДХОДОВ',
                              icon: Icons.repeat_rounded,
                              r: r,
                            ),
                          ),
                          Container(
                            height: r.s(36),
                            width: 1,
                            color: _Zal.line,
                          ),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(left: r.s(16)),
                              child: _paperMetric(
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
          ),
        ],
      ),
    );
  }

  Widget _paperMetric({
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
            Icon(icon, size: r.s(12), color: _Zal.sage),
            SizedBox(width: r.s(5)),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _body(
                  size: r.fs(8),
                  color: _Zal.muted,
                  weight: FontWeight.w900,
                  spacing: .4,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: r.s(6)),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _display(
            size: r.fs(20),
            color: _Zal.ink,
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
          color: _Zal.paperAlt,
          borderRadius: BorderRadius.circular(r.s(16)),
          border: Border.all(color: _Zal.line),
        ),
        child: TabBar(
          controller: _tabController,
          labelColor: _Zal.lime,
          unselectedLabelColor: _Zal.muted,
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          indicator: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.sage],
            ),
            borderRadius: BorderRadius.circular(r.s(12)),
            boxShadow: [
              BoxShadow(
                color: _Zal.sage.withValues(alpha: .26),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          labelStyle: _body(
            size: r.fs(9.5),
            color: _Zal.lime,
            weight: FontWeight.w900,
            spacing: .5,
          ),
          unselectedLabelStyle: _body(
            size: r.fs(9.5),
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
  // EMPTY STATE — пунктирная рамка, как «День ещё не написан»
  // ═════════════════════════════════════════════════════════════════

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    required _R r,
  }) {
    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.all(r.s(28)),
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: _Zal.sage.withValues(alpha: .55),
            radius: r.s(22),
          ),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: r.s(22),
              vertical: r.s(30),
            ),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(r.s(22)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: r.s(70),
                  height: r.s(70),
                  decoration: BoxDecoration(
                    color: _Zal.sageSoft,
                    borderRadius: BorderRadius.circular(r.s(22)),
                    border: Border.all(color: _Zal.sage.withValues(alpha: .22)),
                  ),
                  child: Icon(icon, size: r.s(28), color: _Zal.sage),
                ),
                SizedBox(height: r.s(17)),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: _display(size: r.fs(19), weight: FontWeight.w800),
                ),
                SizedBox(height: r.s(9)),
                _Ornament(width: r.s(26), color: _Zal.sage.withValues(alpha: .5)),
                SizedBox(height: r.s(10)),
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
      padding: EdgeInsets.fromLTRB(r.s(19), r.s(3), r.s(19), r.s(45)),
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
              accent: _Zal.sage,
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
              color: _Zal.sageSoft,
              borderRadius: BorderRadius.circular(r.s(18)),
              border: Border.all(color: _Zal.sage.withValues(alpha: .22)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.tips_and_updates_outlined,
                    color: _Zal.sage, size: 21),
                SizedBox(width: r.s(11)),
                Expanded(
                  child: Text(
                    'Качество каждого повторения важнее количества. '
                        'Сохраняй контроль движения.',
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
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_Zal.forest, _Zal.sage],
            ),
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
                  color: _Zal.sage,
                  weight: FontWeight.w900,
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
      decoration: _surface(radius: r.s(19)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: r.s(36),
                height: r.s(36),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(r.s(11)),
                ),
                child: Icon(icon, size: r.s(18), color: accent),
              ),
              SizedBox(width: r.s(10)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _body(
                        size: r.fs(8),
                        color: _Zal.muted,
                        weight: FontWeight.w900,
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
                style: _mono(size: r.fs(12), color: _Zal.lineStrong),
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
        'После первой тренировки здесь появится график изменения '
            'рабочего веса и история результатов.',
        r: r,
      );
    }

    final validRecords =
    records.where((record) => (record.bestWeight ?? 0) > 0).toList();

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
    final interval =
    range <= 0 ? (maxWeight <= 0 ? 10.0 : maxWeight / 4) : range / 3;

    final chartMin =
    (minWeight - interval).clamp(0.0, double.infinity).toDouble();
    final chartMax = maxWeight + interval;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(r.s(18), r.s(3), r.s(18), r.s(45)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionEyebrow('STRENGTH ANALYTICS', 'ДИНАМИКА СИЛЫ', r),
          SizedBox(height: r.s(14)),
          Container(
            padding: EdgeInsets.all(r.s(17)),
            decoration: _surface(radius: r.s(22)),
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
                              weight: FontWeight.w900,
                              spacing: 1,
                            ),
                          ),
                          SizedBox(height: r.s(4)),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    _fmtWeight(maxWeight),
                                    style: _mono(
                                      size: r.fs(36),
                                      color: _Zal.ink,
                                      weight: FontWeight.w900,
                                    ).copyWith(letterSpacing: -1.5),
                                  ),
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
                        color:
                        difference >= 0 ? _Zal.sageSoft : _Zal.roseSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (difference >= 0 ? _Zal.sage : _Zal.rose)
                              .withValues(alpha: .25),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Icon(
                            difference >= 0
                                ? Icons.trending_up_rounded
                                : Icons.trending_down_rounded,
                            color: difference >= 0 ? _Zal.sage : _Zal.rose,
                            size: 17,
                          ),
                          Text(
                            '${difference >= 0 ? '+' : '−'}'
                                '${_fmtDecimal(difference.abs(), 1)} кг',
                            style: _body(
                              size: r.fs(10),
                              color: difference >= 0 ? _Zal.sage : _Zal.rose,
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
                    _chartLegend(color: accent, label: 'РАБОЧИЙ ВЕС', r: r),
                    const Spacer(),
                    Text(
                      '${records.length} '
                          '${_plural(records.length, 'ЗАПИСЬ', 'ЗАПИСИ', 'ЗАПИСЕЙ')}',
                      style: _mono(size: r.fs(8), color: _Zal.muted),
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
                        maxY: chartMax <= chartMin ? chartMin + 10 : chartMax,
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
                              getTitlesWidget: (value, meta) => Padding(
                                padding: EdgeInsets.only(right: r.s(5)),
                                child: Text(
                                  value.toStringAsFixed(0),
                                  style: _mono(
                                    size: r.fs(8),
                                    color: _Zal.muted,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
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
                            getTooltipColor: (_) => _Zal.forest,
                            tooltipRoundedRadius: 10,
                            tooltipPadding: EdgeInsets.symmetric(
                              horizontal: r.s(10),
                              vertical: r.s(7),
                            ),
                            getTooltipItems: (spots) => spots.map((spot) {
                              return LineTooltipItem(
                                '${_fmtDecimal(spot.y, 1)} кг',
                                _body(
                                  size: r.fs(11),
                                  color: _Zal.lime,
                                  weight: FontWeight.w900,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: validRecords
                                .asMap()
                                .entries
                                .map((entry) => FlSpot(
                              entry.key.toDouble(),
                              (entry.value.bestWeight ?? 0).toDouble(),
                            ))
                                .toList(),
                            isCurved: true,
                            curveSmoothness: .24,
                            color: accent,
                            barWidth: 3,
                            isStrokeCapRound: true,
                            shadow: Shadow(
                              color: _Zal.shadow.withValues(alpha: .16),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (spot, percent, barData, index) =>
                                  FlDotCirclePainter(
                                    radius: 3.5,
                                    color: _Zal.paper,
                                    strokeWidth: 2.2,
                                    strokeColor: accent,
                                  ),
                            ),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  accent.withValues(alpha: .20),
                                  accent.withValues(alpha: .01),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      duration:
                      Duration(milliseconds: _reduceMotion ? 0 : 500),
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
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        SizedBox(width: r.s(6)),
        Text(
          label,
          style: _body(
            size: r.fs(8),
            color: _Zal.muted,
            weight: FontWeight.w900,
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
    final text = 'Зафиксировано $count '
        '${_plural(count, 'запись', 'записи', 'записей')}. '
        '${difference > 0 ? 'Рабочий вес вырос на ${_fmtDecimal(difference, 1)} кг.' : difference < 0 ? 'Последний показатель ниже первого на ${_fmtDecimal(difference.abs(), 1)} кг.' : 'Сохраняй регулярность и продолжай отслеживать результаты.'}';

    return Container(
      padding: EdgeInsets.all(r.s(16)),
      decoration: BoxDecoration(
        color: _Zal.sageSoft,
        borderRadius: BorderRadius.circular(r.s(18)),
        border: Border.all(color: _Zal.sage.withValues(alpha: .22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: r.s(34),
            height: r.s(34),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(r.s(11)),
              border: Border.all(color: _Zal.sage.withValues(alpha: .25)),
            ),
            child: Icon(Icons.insights_rounded,
                color: _Zal.sage, size: 18),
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
                    color: _Zal.sage,
                    weight: FontWeight.w900,
                    spacing: .8,
                  ),
                ),
                SizedBox(height: r.s(5)),
                Text(
                  text,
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
  // HISTORY TAB — TIMELINE С ПУНКТИРНЫМ РЕЛЬСОМ
  // ═════════════════════════════════════════════════════════════════

  Widget _buildHistoryTab(FitnessProvider provider, _R r) {
    final records = provider.getExerciseProgress(widget.exercise.id);

    if (records.isEmpty) {
      return _emptyState(
        icon: Icons.history_rounded,
        title: 'История пока пуста',
        subtitle: 'После тренировок здесь появятся все результаты упражнения.',
        r: r,
      );
    }

    final sortedRecords = List<ProgressRecord>.from(records)
      ..sort((a, b) => b.date.compareTo(a.date));

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(r.s(19), r.s(3), r.s(19), r.s(45)),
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
        final isLatest = index == 1;

        final dateLabel = '${record.date.day.toString().padLeft(2, '0')}.'
            '${record.date.month.toString().padLeft(2, '0')}.'
            '${record.date.year}';

        final weight = record.bestWeight ?? 0;
        final reps = record.bestReps ?? 0;
        final volume = record.totalVolume ?? 0;
        final oneRm = record.estimated1RM ?? 0;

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
                        color: isLatest ? _Zal.lime : _Zal.paper,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isLatest ? _Zal.forest : _Zal.lineStrong,
                          width: 2,
                        ),
                        boxShadow: isLatest
                            ? [
                          BoxShadow(
                            color: _Zal.lime.withValues(alpha: .65),
                            blurRadius: 9,
                            offset: const Offset(0, 2),
                          ),
                        ]
                            : null,
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: SizedBox(
                          width: 1.2,
                          child: CustomPaint(
                            painter: _VerticalDashedPainter(
                              color: _Zal.lineStrong,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Container(
                  margin: EdgeInsets.only(bottom: r.s(11)),
                  padding: EdgeInsets.all(r.s(14)),
                  decoration: _surface(radius: r.s(17)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dateLabel,
                              style: _mono(
                                size: r.fs(14),
                                color: _Zal.ink,
                                weight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isLatest)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: r.s(8),
                                vertical: r.s(5),
                              ),
                              decoration: BoxDecoration(
                                color: _Zal.lime,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _Zal.sage.withValues(alpha: .30),
                                ),
                              ),
                              child: Text(
                                'ПОСЛЕДНЯЯ',
                                style: _body(
                                  size: r.fs(8),
                                  color: _Zal.forest,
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
                              '${_fmtWeight(weight.toDouble())} × $reps',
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
                              _fmtVolume(volume),
                              'ТОННАЖ',
                              r,
                            ),
                          ),
                        ],
                      ),
                      if (oneRm > 0) ...[
                        SizedBox(height: r.s(12)),
                        Container(height: 1, color: _Zal.line),
                        SizedBox(height: r.s(10)),
                        Row(
                          children: [
                            Icon(Icons.bolt_rounded,
                                color: _Zal.peach, size: 15),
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
                              '${_fmtWeight(oneRm.toDouble())} кг',
                              style: _mono(
                                size: r.fs(13),
                                color: _Zal.sage,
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
          style: _mono(
            size: r.fs(15),
            color: _Zal.ink,
            weight: FontWeight.w900,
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
            weight: FontWeight.w900,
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
    final nameController = TextEditingController(text: widget.exercise.name);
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

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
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
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _SheetHandle(),
                    SizedBox(height: r.s(20)),
                    Row(
                      children: [
                        Container(
                          width: r.s(47),
                          height: r.s(47),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [_Zal.forest, _Zal.sage],
                            ),
                            borderRadius: BorderRadius.circular(r.s(15)),
                            boxShadow: [
                              BoxShadow(
                                color: _Zal.sage.withValues(alpha: .26),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Icon(Icons.tune_rounded,
                              color: _Zal.lime, size: 22),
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
                                  color: _Zal.sage,
                                  weight: FontWeight.w900,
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
                          color: _Zal.paper,
                          shape: CircleBorder(
                            side: BorderSide(
                              color: _Zal.sage.withValues(alpha: .28),
                            ),
                          ),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => Navigator.pop(ctx),
                            child: SizedBox(
                              width: r.s(37),
                              height: r.s(37),
                              child: Icon(Icons.close_rounded,
                                  color: _Zal.muted, size: 19),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.s(14)),
                    _Ornament(
                      width: r.s(34),
                      color: _Zal.sage.withValues(alpha: .45),
                    ),
                    SizedBox(height: r.s(18)),
                    _buildField(nameController, 'НАЗВАНИЕ УПРАЖНЕНИЯ', r),
                    SizedBox(height: r.s(15)),
                    _buildImageSelector(
                      r: r,
                      imageUrl: editImageUrl,
                      onTap: () async {
                        HapticFeedback.selectionClick();
                        final newUrl = await showExerciseImageSelector(
                          context: ctx,
                          currentImageUrl: editImageUrl,
                          isCustom: widget.exercise.isCustom,
                          defaultImageUrl: defaultImg,
                        );
                        if (newUrl != null && ctx.mounted) {
                          setSheetState(() {
                            editImageUrl = newUrl.isEmpty ? null : newUrl;
                          });
                        }
                      },
                    ),
                    SizedBox(height: r.s(15)),
                    _buildField(descController, 'ОПИСАНИЕ', r, maxLines: 4),
                    SizedBox(height: r.s(13)),
                    _buildField(tipsController, 'СОВЕТЫ ПО ТЕХНИКЕ', r,
                        maxLines: 3),
                    SizedBox(height: r.s(13)),
                    _buildField(mistakesController, 'ЧАСТЫЕ ОШИБКИ', r,
                        maxLines: 3),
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
                                side: BorderSide(color: _Zal.lineStrong),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(r.s(15)),
                                ),
                              ),
                              child: Text(
                                'Отмена',
                                style: _body(
                                  size: r.fs(13),
                                  color: _Zal.muted,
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
                                  defaultFormat: widget.exercise.defaultFormat,
                                );

                                await provider.updateExercise(updated);

                                if (ctx.mounted) Navigator.pop(ctx);
                                if (!mounted) return;

                                _showSnack(
                                  'Изменения сохранены',
                                  _Zal.sage,
                                  r,
                                  success: true,
                                );
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: _Zal.forest,
                                foregroundColor: _Zal.lime,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(r.s(15)),
                                ),
                              ),
                              child: Text(
                                'СОХРАНИТЬ',
                                style: _body(
                                  size: r.fs(12),
                                  color: _Zal.lime,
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
                            await provider.deleteExercise(widget.exercise.id);

                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) Navigator.pop(context);
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: _Zal.rose,
                            backgroundColor: _Zal.roseSoft,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.s(14)),
                              side: BorderSide(
                                color: _Zal.rose.withValues(alpha: .28),
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.delete_outline_rounded,
                                  size: 18),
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

  void _showSnack(String text, Color color, _R r, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Row(
          children: [
            Icon(
              success
                  ? Icons.check_circle_rounded
                  : Icons.error_outline_rounded,
              color: color,
              size: 19,
            ),
            SizedBox(width: r.s(9)),
            Expanded(
              child: Text(
                text,
                style: _body(
                  size: 12.5,
                  color: _Zal.ink,
                  weight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: _Zal.paper,
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        margin: EdgeInsets.all(r.s(15)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r.s(15)),
          side: BorderSide(color: color.withValues(alpha: .35)),
        ),
      ));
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
      color: _Zal.paper,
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
              Container(
                width: r.s(60),
                height: r.s(60),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.sage.withValues(alpha: .35)),
                ),
                child: hasImage
                    ? _AppImage(
                  path: imageUrl,
                  fit: BoxFit.cover,
                  cachePx: (r.s(60) * 3).round(),
                  fallback: _imagePlaceholder(r),
                )
                    : _imagePlaceholder(r),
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
                        color: _Zal.sage,
                        weight: FontWeight.w900,
                        spacing: 1.1,
                      ),
                    ),
                    SizedBox(height: r.s(5)),
                    Text(
                      hasImage ? 'Изображение выбрано' : 'Добавить изображение',
                      style: _display(
                        size: r.fs(13),
                        weight: FontWeight.w800,
                        spacing: -.3,
                      ),
                    ),
                    SizedBox(height: r.s(3)),
                    Text(
                      'Нажми, чтобы изменить',
                      style: _body(size: r.fs(10), color: _Zal.muted),
                    ),
                  ],
                ),
              ),
              Container(
                width: r.s(32),
                height: r.s(32),
                decoration: BoxDecoration(
                  color: _Zal.paperAlt,
                  borderRadius: BorderRadius.circular(r.s(10)),
                ),
                child: Icon(Icons.chevron_right_rounded,
                    size: 18, color: _Zal.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder(_R r) {
    return Container(
      color: _Zal.sageSoft,
      child: Icon(Icons.add_photo_alternate_outlined,
          color: _Zal.sage, size: 23),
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
          padding: EdgeInsets.only(left: r.s(3), bottom: r.s(7)),
          child: Row(
            children: [
              _Diamond(size: 4, color: _Zal.gold),
              SizedBox(width: r.s(7)),
              Text(
                label,
                style: _body(
                  size: r.fs(9),
                  color: _Zal.sage,
                  weight: FontWeight.w900,
                  spacing: 1.1,
                ),
              ),
            ],
          ),
        ),
        TextField(
          controller: controller,
          maxLines: maxLines,
          cursorColor: _Zal.sage,
          textCapitalization: TextCapitalization.sentences,
          style: _body(
            size: r.fs(13),
            color: _Zal.ink,
            weight: FontWeight.w600,
            height: 1.5,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: _Zal.paper,
            hintText: 'Введите текст...',
            hintStyle: _body(size: r.fs(12), color: _Zal.muted),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: BorderSide(color: _Zal.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(14)),
              borderSide: BorderSide(color: _Zal.sage, width: 1.4),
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
// SHARED IMAGE WIDGET (с ограничением декодирования)
// ═══════════════════════════════════════════════════════════════════

class _AppImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? fallback;
  final int? cachePx;

  const _AppImage({
    this.path,
    this.fit = BoxFit.cover,
    this.fallback,
    this.cachePx,
  });

  @override
  Widget build(BuildContext context) {
    final source = path;
    final placeholder = fallback ?? const SizedBox.shrink();
    final px = cachePx?.clamp(64, 1600);

    if (source == null || source.isEmpty) return placeholder;

    if (source.startsWith('assets/')) {
      return Image.asset(
        source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: px,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (source.startsWith('http://') || source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        memCacheWidth: px,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return Image.file(
      File(source),
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      cacheWidth: px,
      gaplessPlayback: true,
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
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: _Zal.line,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
// PAINTERS — пунктиры как в ленте дня
// ═══════════════════════════════════════════════════════════════════

class _DashedLinePainter extends CustomPainter {
  final Color color;
  final double dash;
  final double gap;

  _DashedLinePainter({required this.color, this.dash = 5, this.gap = 4});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, .5), Offset(x + dash, .5), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) => old.color != color;
}

class _VerticalDashedPainter extends CustomPainter {
  final Color color;

  _VerticalDashedPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const dashH = 4.0;
    const gapH = 4.0;
    var y = 0.0;
    while (y < size.height) {
      canvas.drawLine(Offset(0, y), Offset(0, y + dashH), paint);
      y += dashH + gapH;
    }
  }

  @override
  bool shouldRepaint(covariant _VerticalDashedPainter old) =>
      old.color != color;
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;
  final double dash;
  final double gap;

  _DashedBorderPainter({
    required this.color,
    required this.radius,
    this.dash = 6,
    this.gap = 4,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        Radius.circular(radius),
      ));
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final length = math.min(dash, metric.length - distance);
        canvas.drawPath(metric.extractPath(distance, distance + length), paint);
        distance += length + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}
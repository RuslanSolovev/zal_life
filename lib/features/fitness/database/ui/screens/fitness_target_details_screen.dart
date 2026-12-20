// features/fitness/database/ui/screens/fitness_target_details_screen.dart
//
// ZAL LIFE — LIGHT EDITORIAL EDITION
// Тот же дизайн-язык, что и DayFeedScreen: палитра _Zal, бумага,
// хайрлайны, орнаменты, Manrope (заголовки/цифры) + Inter (капс).
//
// v18: экран цели — «маршрут»:
//   — карточка плана темпа (статус, сегодня по плану, финиш, итоги недели)
//   — прогноз 2.0 (регрессия, два ETA, достоверность, плато)
//   — график: факт + плановая траектория + коридор ±10% + чекпоинты
//   — чекпоинты, офлайн-коуч, what-if симулятор
// Виджеты маршрута приходят из fitness_plan_widgets.dart.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/fitness_plan.dart';
import '../../../providers/fitness_provider.dart';
import '../widgets/fitness_plan_widgets.dart';

// ================================================================
// DESIGN SYSTEM — эталон DayFeedScreen (light editorial)
// ================================================================

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEEF0E9);

  static const ink = Color(0xFF202720);
  static const inkSoft = Color(0xFF4C564C);
  static const muted = Color(0xFF858D83);

  static const line = Color(0xFFE2E6DE);
  static const lineStrong = Color(0xFFCFD6CB);

  static const forest = Color(0xFF24382B);
  static const lime = Color(0xFFD8F29A);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);

  static const rose = Color(0xFFD77D82);
  static const roseSoft = Color(0xFFF7E9EA);

  static const peach = Color(0xFFC98760);
  static const peachSoft = Color(0xFFF6EBE2);

  static const blue = Color(0xFF7296C6);
  static const blueSoft = Color(0xFFE8EFF8);

  static const yellow = Color(0xFFC49B42);
  static const track = Color(0xFFE9ECE6);
  static const gold = Color(0xFFB98A3E);
  static const shadow = Color(0xFF344333);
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

// ── Форматтеры ────────────────────────────────────────────────

String _fmtDecimal(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

String _signed(double v, {int digits = 1}) {
  final sign = v > 0 ? '+' : (v < 0 ? '−' : '');
  return '$sign${_fmtDecimal(v.abs(), digits)}';
}

/// Яркий акцент цели не читается на бумаге как текст —
/// притягиваем к лесному, сохраняя оттенок.
Color _inkAccent(Color c) => Color.lerp(c, _Zal.forest, .45)!;

/// Заполнение полосы прогресса: чуть плотнее, чем track.
Color _trackFill(Color c) => Color.lerp(c, _Zal.forest, .28)!;

Color _onColor(Color c) =>
    ThemeData.estimateBrightnessForColor(c) == Brightness.dark
        ? _Zal.paper
        : _Zal.forest;

BoxDecoration _surface({
  Color color = _Zal.paper,
  double radius = 20,
  Color? borderColor,
  Gradient? gradient,
  bool shadow = true,
}) =>
    BoxDecoration(
      color: gradient != null ? null : color,
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? _Zal.line),
      boxShadow: shadow
          ? [
        BoxShadow(
          color: _Zal.shadow.withValues(alpha: .045),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ]
          : null,
    );

// ================================================================
// EDITORIAL-ЭЛЕМЕНТЫ
// ================================================================

class _Diamond extends StatelessWidget {
  final double size;
  final Color color;

  const _Diamond({this.size = 4, this.color = _Zal.gold});

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: math.pi / 4,
    child: Container(width: size, height: size, color: color),
  );
}

class _Ornament extends StatelessWidget {
  final double width;
  final Color color;

  const _Ornament({this.width = 24, this.color = _Zal.sage});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: width, height: 1, color: color),
      SizedBox(width: width * .3),
      _Diamond(size: 4, color: color),
      SizedBox(width: width * .3),
      Container(width: width, height: 1, color: color),
    ],
  );
}

// ================================================================
// IMAGE LOADER (с ограничением декодирования)
// ================================================================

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
        cacheWidth: px,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (source.startsWith('http://') || source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        memCacheWidth: px,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return Image.file(
      File(source),
      fit: fit,
      cacheWidth: px,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => placeholder,
    );
  }
}

// ================================================================
// SCREEN
// ================================================================

class FitnessTargetDetailsScreen extends StatefulWidget {
  final FitnessTarget target;
  final bool isDark;

  const FitnessTargetDetailsScreen({
    super.key,
    required this.target,
    this.isDark = false,
  });

  @override
  State<FitnessTargetDetailsScreen> createState() =>
      _FitnessTargetDetailsScreenState();
}

class _FitnessTargetDetailsScreenState
    extends State<FitnessTargetDetailsScreen> {
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  Exercise? _resolveExercise(FitnessProvider provider, String? exerciseId) {
    if (exerciseId == null || exerciseId.isEmpty) return null;
    try {
      return provider.exercises.firstWhere((e) => e.id == exerciseId);
    } catch (_) {
      return null;
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _fmt(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : _fmtDecimal(value, 1);
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD — маршрут цели
  // ══════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final r = _R(context);
    final target = provider.targets.firstWhere(
          (t) => t.id == widget.target.id,
      orElse: () => widget.target,
    );
    final entries = provider.getTargetEntries(target.id);
    final exercise = _resolveExercise(provider, target.exerciseId);
    final isActive = target.status == FitnessTargetStatus.active;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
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
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildAppBar(r, target, provider),
            SliverToBoxAdapter(child: _buildHero(r, target, exercise)),
            SliverToBoxAdapter(
              child: _buildQuickFacts(r, target, entries.length),
            ),

            // v18: план темпа + статус «укладываемся ли» + итоги недели
            SliverToBoxAdapter(child: TargetPlanCard(target: target)),

            // v18: прогноз 2.0 (по факту / по плану, достоверность, плато)
            SliverToBoxAdapter(child: TargetForecastCard(target: target)),

            // v18: график факт + плановая траектория + коридор ±10%
            if (entries.isNotEmpty || target.hasPlan)
              SliverToBoxAdapter(
                child: PlanTrajectoryChart(target: target, entries: entries),
              ),

            // v18: чекпоинты
            if (target.hasPlan)
              SliverToBoxAdapter(child: TargetMilestonesCard(target: target)),

            // v18: офлайн-коуч
            SliverToBoxAdapter(child: TargetAdviceCard(target: target)),

            // v18: what-if симулятор темпа
            if (isActive)
              SliverToBoxAdapter(child: TargetWhatIfCard(target: target)),

            SliverToBoxAdapter(child: _buildHistoryHeader(r, entries.length)),
            if (entries.isEmpty)
              SliverToBoxAdapter(child: _buildEmptyHistory(r))
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    final entry = entries[index];
                    final previous = index < entries.length - 1
                        ? entries[index + 1]
                        : null;
                    return Padding(
                      padding: EdgeInsets.symmetric(horizontal: r.s(20)),
                      child: _buildHistoryEntry(
                        r,
                        entry,
                        previous,
                        target,
                        index,
                        index == entries.length - 1,
                      ),
                    );
                  },
                  childCount: entries.length,
                ),
              ),
            SliverToBoxAdapter(child: SizedBox(height: r.s(120))),
          ],
        ),
        floatingActionButton:
        isActive ? _buildAddButton(r, target, provider) : null,
      ),
    );
  }

  // ==============================================================
  // APP BAR
  // ==============================================================

  Widget _buildAppBar(
      _R r,
      FitnessTarget target,
      FitnessProvider provider,
      ) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: _Zal.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: r.s(64),
      leading: Padding(
        padding: EdgeInsets.only(
          left: r.s(18),
          top: r.s(9),
          bottom: r.s(9),
        ),
        child: _RoundIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: 'Назад',
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.pop(context);
          },
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _Diamond(size: 4, color: _Zal.gold),
          SizedBox(width: r.s(7)),
          Text(
            'ЦЕЛЬ',
            style: GoogleFonts.inter(
              fontSize: r.fs(10),
              color: _Zal.sage,
              fontWeight: FontWeight.w900,
              letterSpacing: 2.2,
            ),
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: EdgeInsets.only(right: r.s(18)),
          child: PopupMenuButton<String>(
            tooltip: 'Действия',
            padding: EdgeInsets.zero,
            icon: Container(
              width: r.s(38),
              height: r.s(38),
              decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.sage.withValues(alpha: .32)),
              ),
              child: Icon(
                Icons.more_horiz_rounded,
                color: _Zal.forest,
                size: r.s(21),
              ),
            ),
            color: _Zal.paper,
            surfaceTintColor: Colors.transparent,
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.s(16)),
              side: const BorderSide(color: _Zal.line),
            ),
            onSelected: (value) => _handleMenuAction(value, target, provider),
            itemBuilder: (ctx) => [
              if (target.status == FitnessTargetStatus.active)
                _menuItem(
                  Icons.edit_rounded,
                  _Zal.sage,
                  'Изменить значение',
                  'edit_value',
                ),
              if (target.status == FitnessTargetStatus.active)
                _menuItem(
                  Icons.emoji_events_rounded,
                  _Zal.gold,
                  'Отметить достигнутой',
                  'complete',
                ),
              if (target.status == FitnessTargetStatus.active)
                _menuItem(
                  Icons.pause_circle_outline_rounded,
                  _Zal.peach,
                  'Приостановить',
                  'pause',
                ),
              if (target.status == FitnessTargetStatus.paused)
                _menuItem(
                  Icons.play_circle_outline_rounded,
                  _Zal.sage,
                  'Возобновить',
                  'resume',
                ),
              _menuItem(
                Icons.delete_outline_rounded,
                _Zal.rose,
                'Удалить цель',
                'delete',
                destructive: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(
      IconData icon,
      Color color,
      String label,
      String value, {
        bool destructive = false,
      }) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 11),
          Text(
            label,
            style: GoogleFonts.inter(
              color: destructive ? _Zal.rose : _Zal.ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(
      String action,
      FitnessTarget target,
      FitnessProvider provider,
      ) async {
    switch (action) {
      case 'edit_value':
        HapticFeedback.selectionClick();
        _editCurrentValue(context, target, provider);
        break;
      case 'complete':
        HapticFeedback.mediumImpact();
        await provider.completeTarget(target.id);
        break;
      case 'pause':
        HapticFeedback.selectionClick();
        await provider.pauseTarget(target.id);
        break;
      case 'resume':
        HapticFeedback.selectionClick();
        await provider.resumeTarget(target.id);
        break;
      case 'delete':
        _confirmDeleteTarget(target, provider);
        break;
    }
  }

  // ==============================================================
  // HERO
  // ==============================================================

  Widget _buildHero(_R r, FitnessTarget target, Exercise? exercise) {
    final hasImage =
        exercise?.imageUrl != null && exercise!.imageUrl!.isNotEmpty;
    final onDark = hasImage;
    final progress = target.progressPercent.clamp(0.0, 1.0).toDouble();
    final improvement = target.lastImprovement;
    final isImprovement =
    target.isAscending ? improvement > 0 : improvement < 0;
    final statusColor = _statusColor(target.status, onDark: onDark);
    final accent = target.accentColor;

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), r.s(8), r.s(20), r.s(20)),
      decoration: _surface(radius: r.s(28)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: r.s(205),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImage)
                  _AppImage(
                    path: exercise!.imageUrl,
                    fit: BoxFit.cover,
                    cachePx: (r.s(360) * 3).round(),
                    fallback: _heroPhotoFallback(target),
                  )
                else
                  _heroLightBackground(target),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: onDark
                          ? [
                        _Zal.forest.withValues(alpha: .18),
                        _Zal.forest.withValues(alpha: .40),
                        _Zal.forest.withValues(alpha: .92),
                      ]
                          : [
                        Colors.transparent,
                        _Zal.paper.withValues(alpha: .12),
                        _Zal.paper.withValues(alpha: .88),
                      ],
                      stops: const [0, 0.35, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: r.s(18),
                  left: r.s(18),
                  right: r.s(18),
                  child: Row(
                    children: [
                      Flexible(
                        child: _GlassTag(
                          label: '${target.type.emoji}  '
                              '${target.type.displayName.toUpperCase()}',
                          onDark: onDark,
                        ),
                      ),
                      const Spacer(),
                      if (target.deadline != null)
                        _GlassTag(
                          icon: Icons.calendar_today_rounded,
                          label: _formatDeadline(target.deadline!),
                          onDark: onDark,
                          color: target.isOverdue
                              ? (onDark ? _Zal.lime : _Zal.rose)
                              : null,
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: r.s(20),
                  right: r.s(20),
                  bottom: r.s(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: r.s(6),
                            height: r.s(6),
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: r.s(7)),
                          Flexible(
                            child: Text(
                              _statusLabel(target.status).toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                color: onDark
                                    ? Colors.white.withValues(alpha: .82)
                                    : _Zal.sage,
                                fontSize: r.fs(9),
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: r.s(8)),
                      Text(
                        target.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          color: onDark ? Colors.white : _Zal.ink,
                          fontSize: r.fs(27),
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.1,
                          height: 1.08,
                        ),
                      ),
                      if (target.description.trim().isNotEmpty) ...[
                        SizedBox(height: r.s(7)),
                        Text(
                          target.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: onDark
                                ? Colors.white.withValues(alpha: .74)
                                : _Zal.muted,
                            fontSize: r.fs(12),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(r.s(20), r.s(20), r.s(20), r.s(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Ornament(
                  width: r.s(30),
                  color: _Zal.sage.withValues(alpha: .45),
                ),
                SizedBox(height: r.s(16)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ТЕКУЩИЙ РЕЗУЛЬТАТ',
                            style: GoogleFonts.inter(
                              color: _Zal.sage,
                              fontSize: r.fs(9),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                            ),
                          ),
                          SizedBox(height: r.s(7)),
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
                                        const LinearGradient(
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                          colors: [_Zal.forest, _Zal.sage],
                                        ).createShader(bounds),
                                    child: Text(
                                      target.formattedCurrent,
                                      style: GoogleFonts.manrope(
                                        color: Colors.white,
                                        fontSize: r.fs(48),
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -2.8,
                                        height: 0.95,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: r.s(8)),
                              Padding(
                                padding: EdgeInsets.only(bottom: r.s(5)),
                                child: Text(
                                  target.unit,
                                  style: GoogleFonts.inter(
                                    color: _Zal.muted,
                                    fontSize: r.fs(14),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (improvement != 0 && target.entries.length >= 2)
                      _ImprovementBadge(
                        value: improvement,
                        isImprovement: isImprovement,
                      ),
                  ],
                ),
                SizedBox(height: r.s(22)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: GoogleFonts.manrope(
                        color: _inkAccent(accent),
                        fontSize: r.fs(18),
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.7,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    SizedBox(width: r.s(8)),
                    Text(
                      'ПУТЬ К ЦЕЛИ',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: r.fs(9),
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const Spacer(),
                    Flexible(
                      child: Text(
                        'ОСТАЛОСЬ ${target.formattedRemaining}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: r.fs(10),
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: r.s(11)),
                _ProgressTrack(
                  value: progress,
                  color: _trackFill(accent),
                  trackColor: _Zal.track,
                  height: r.s(9),
                  reduceMotion: _reduceMotion,
                ),
                SizedBox(height: r.s(18)),
                Container(height: 1, color: _Zal.line),
                SizedBox(height: r.s(15)),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        label: 'СТАРТ',
                        value: _fmt(target.startValue),
                        color: _Zal.muted,
                      ),
                    ),
                    Container(width: 1, height: r.s(32), color: _Zal.line),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: r.s(18)),
                        child: _HeroMetric(
                          label: 'ЦЕЛЬ',
                          value: _fmt(target.targetValue),
                          color: _inkAccent(accent),
                        ),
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

  /// Плейсхолдер под фото — тёмная плашка, чтобы белый текст оставался
  /// читаемым даже если картинка не загрузилась.
  Widget _heroPhotoFallback(FitnessTarget target) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(target.accentColor, _Zal.forest, .55)!,
            _Zal.forest,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -34,
            child: Opacity(
              opacity: .12,
              child: Text(
                target.type.emoji,
                style: const TextStyle(fontSize: 170, height: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Светлая editorial-сцена, когда фото нет.
  Widget _heroLightBackground(FitnessTarget target) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            target.accentColor.withValues(alpha: .20),
            _Zal.sageSoft,
            _Zal.paperAlt,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -34,
            child: Opacity(
              opacity: .16,
              child: Text(
                target.type.emoji,
                style: const TextStyle(fontSize: 170, height: 1),
              ),
            ),
          ),
          Positioned(
            right: 24,
            bottom: 20,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _inkAccent(target.accentColor).withValues(alpha: .18),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDeadline(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadline = DateTime(date.year, date.month, date.day);
    final days = deadline.difference(today).inDays;
    if (days < 0) return 'ПРОСРОЧЕНО';
    if (days == 0) return 'СЕГОДНЯ';
    if (days == 1) return 'ЗАВТРА';
    if (days <= 7) return '$days ДН.';
    return '${date.day}.${date.month.toString().padLeft(2, '0')}';
  }

  Color _statusColor(FitnessTargetStatus status, {bool onDark = false}) {
    switch (status) {
      case FitnessTargetStatus.active:
        return onDark ? _Zal.lime : _Zal.sage;
      case FitnessTargetStatus.completed:
        return onDark ? _Zal.sage : _Zal.forest;
      case FitnessTargetStatus.paused:
        return _Zal.peach;
      case FitnessTargetStatus.abandoned:
        return _Zal.rose;
    }
  }

  String _statusLabel(FitnessTargetStatus status) {
    switch (status) {
      case FitnessTargetStatus.active:
        return 'Активная цель';
      case FitnessTargetStatus.completed:
        return 'Цель достигнута';
      case FitnessTargetStatus.paused:
        return 'На паузе';
      case FitnessTargetStatus.abandoned:
        return 'Завершена';
    }
  }

  // ==============================================================
  // QUICK FACTS
  // ==============================================================

  Widget _buildQuickFacts(_R r, FitnessTarget target, int entriesCount) {
    final deadlineText = target.deadline == null
        ? 'Без срока'
        : _formatDeadline(target.deadline!);

    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(24)),
      child: Row(
        children: [
          Expanded(
            child: _QuickFact(
              icon: Icons.track_changes_rounded,
              label: 'ТИП ЦЕЛИ',
              value: target.type.displayName,
              accent: _inkAccent(target.accentColor),
            ),
          ),
          SizedBox(width: r.s(9)),
          Expanded(
            child: _QuickFact(
              icon: Icons.calendar_month_rounded,
              label: 'ДЕДЛАЙН',
              value: deadlineText,
              accent: target.isOverdue ? _Zal.rose : _Zal.peach,
            ),
          ),
          SizedBox(width: r.s(9)),
          Expanded(
            child: _QuickFact(
              icon: Icons.format_list_bulleted_rounded,
              label: 'ЗАПИСИ',
              value: '$entriesCount',
              accent: _Zal.sage,
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // HISTORY HEADER
  // ==============================================================

  Widget _buildHistoryHeader(_R r, int count) {
    return Padding(
      padding: EdgeInsets.fromLTRB(r.s(20), r.s(2), r.s(20), r.s(18)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: r.s(4),
            height: r.s(35),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [_Zal.peach, _Zal.gold],
              ),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          SizedBox(width: r.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ИСТОРИЯ',
                  style: GoogleFonts.inter(
                    color: _Zal.peach,
                    fontSize: r.fs(9),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                  ),
                ),
                SizedBox(height: r.s(3)),
                Text(
                  'Хронология прогресса',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: r.fs(19),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: r.s(10)),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: r.s(9),
              vertical: r.s(5),
            ),
            decoration: BoxDecoration(
              color: _Zal.peachSoft,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: _Zal.peach.withValues(alpha: .22)),
            ),
            child: Text(
              count.toString().padLeft(2, '0'),
              style: GoogleFonts.manrope(
                color: _Zal.peach,
                fontSize: r.fs(15),
                fontWeight: FontWeight.w900,
                letterSpacing: -.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // HISTORY ENTRY — пунктирный рельс, как в ленте дня
  // ==============================================================

  Widget _buildHistoryEntry(
      _R r,
      FitnessTargetEntry entry,
      FitnessTargetEntry? previous,
      FitnessTarget target,
      int index,
      bool isLast,
      ) {
    final diff = previous != null ? entry.value - previous.value : 0.0;
    final hasChange = previous != null && diff != 0;
    final isImprovement = target.isAscending ? diff > 0 : diff < 0;
    final changeColor = isImprovement ? _Zal.sage : _Zal.rose;
    final isLatest = index == 0;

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
                  margin: EdgeInsets.only(top: r.s(17)),
                  decoration: BoxDecoration(
                    color: isLatest ? _Zal.peach : _Zal.paper,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isLatest ? _Zal.peach : _Zal.lineStrong,
                      width: 2,
                    ),
                    boxShadow: isLatest
                        ? [
                      BoxShadow(
                        color: _Zal.peach.withValues(alpha: .30),
                        blurRadius: 9,
                        offset: const Offset(0, 2),
                      ),
                    ]
                        : null,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1,
                      margin: EdgeInsets.only(top: r.s(5)),
                      child: CustomPaint(
                        painter: _VerticalDashedPainter(color: _Zal.lineStrong),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: r.s(10)),
              padding: EdgeInsets.all(r.s(14)),
              decoration: _surface(
                radius: r.s(17),
                borderColor: isLatest
                    ? _Zal.peach.withValues(alpha: .35)
                    : _Zal.line,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _formatDate(entry.date),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  color: _Zal.ink,
                                  fontSize: r.fs(12),
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            if (isLatest) ...[
                              SizedBox(width: r.s(7)),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: r.s(6),
                                  vertical: r.s(3),
                                ),
                                decoration: BoxDecoration(
                                  color: _Zal.peachSoft,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                    color: _Zal.peach.withValues(alpha: .25),
                                  ),
                                ),
                                child: Text(
                                  'ПОСЛЕДНЯЯ',
                                  style: GoogleFonts.inter(
                                    color: _Zal.peach,
                                    fontSize: r.fs(7),
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: r.s(9)),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Flexible(
                              child: Text(
                                _fmt(entry.value),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: r.fs(25),
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -1.1,
                                  height: 1,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(width: r.s(6)),
                            Padding(
                              padding: EdgeInsets.only(bottom: r.s(3)),
                              child: Text(
                                target.unit,
                                style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: r.fs(11),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (hasChange)
                              _HistoryChange(
                                value: diff,
                                color: changeColor,
                                isPositive: diff > 0,
                              ),
                          ],
                        ),
                        if (entry.note != null &&
                            entry.note!.trim().isNotEmpty) ...[
                          SizedBox(height: r.s(9)),
                          Container(height: 1, color: _Zal.line),
                          SizedBox(height: r.s(8)),
                          Text(
                            entry.note!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: r.fs(11),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: r.s(8)),
                  _RoundIconButton(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Удалить запись',
                    color: _Zal.rose,
                    background: _Zal.roseSoft,
                    borderColor: _Zal.rose.withValues(alpha: .28),
                    size: r.s(34),
                    onTap: () => _confirmDeleteEntry(entry, target),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHistory(_R r) {
    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(20)),
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: _Zal.peach.withValues(alpha: .55),
          radius: r.s(22),
        ),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: r.s(24),
            vertical: r.s(30),
          ),
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(r.s(22)),
          ),
          child: Column(
            children: [
              Container(
                width: r.s(62),
                height: r.s(62),
                decoration: BoxDecoration(
                  color: _Zal.peachSoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.peach.withValues(alpha: .22)),
                ),
                alignment: Alignment.center,
                child: Icon(Icons.timeline_rounded,
                    color: _Zal.peach, size: r.s(27)),
              ),
              SizedBox(height: r.s(17)),
              Text(
                'ПЕРВАЯ ТОЧКА ОТСЧЁТА',
                style: GoogleFonts.inter(
                  color: _Zal.peach,
                  fontSize: r.fs(9),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              SizedBox(height: r.s(7)),
              Text(
                'История начинается здесь',
                textAlign: TextAlign.center,
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: r.fs(18),
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: r.s(9)),
              _Ornament(
                width: r.s(26),
                color: _Zal.peach.withValues(alpha: .45),
              ),
              SizedBox(height: r.s(10)),
              Text(
                'Добавьте первый результат. Последующие измерения '
                    'покажут, как меняется ваш прогресс.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: r.fs(12),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ==============================================================
  // ADD ENTRY BUTTON
  // ==============================================================

  Widget _buildAddButton(
      _R r,
      FitnessTarget target,
      FitnessProvider provider,
      ) {
    return Padding(
      padding: EdgeInsets.only(bottom: r.s(8)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          boxShadow: [
            BoxShadow(
              color: _Zal.shadow.withValues(alpha: .18),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: _Zal.sage.withValues(alpha: .22),
              blurRadius: 22,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          heroTag: 'fitness_target_add_entry',
          backgroundColor: _Zal.forest,
          foregroundColor: _Zal.lime,
          elevation: 0,
          onPressed: () {
            HapticFeedback.selectionClick();
            _showAddEntrySheet(context, target, provider, r);
          },
          icon: Icon(Icons.add_rounded, size: r.s(21)),
          label: Text(
            'ЗАПИСАТЬ РЕЗУЛЬТАТ',
            style: GoogleFonts.inter(
              fontSize: r.fs(10),
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }

  // ==============================================================
  // ADD ENTRY SHEET
  // ==============================================================

  void _showAddEntrySheet(
      BuildContext context,
      FitnessTarget target,
      FitnessProvider provider,
      _R r,
      ) {
    final controller = TextEditingController(
      text: target.currentValue.toStringAsFixed(1),
    );
    final noteController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: _EntrySheet(
            title: target.name,
            unit: target.unit,
            emoji: target.type.emoji,
            accent: target.accentColor,
            controller: controller,
            noteController: noteController,
            onSave: () {
              final normalized = controller.text.trim().replaceAll(',', '.');
              final value = double.tryParse(normalized);
              if (value == null || !value.isFinite) {
                HapticFeedback.heavyImpact();
                return;
              }
              HapticFeedback.mediumImpact();
              Navigator.pop(ctx);
              provider.addTargetEntry(
                target.id,
                value,
                note: noteController.text.trim().isEmpty
                    ? null
                    : noteController.text.trim(),
              );
            },
          ),
        );
      },
    ).whenComplete(() {
      controller.dispose();
      noteController.dispose();
    });
  }

  // ==============================================================
  // EDIT CURRENT VALUE
  // ==============================================================

  void _editCurrentValue(
      BuildContext context,
      FitnessTarget target,
      FitnessProvider provider,
      ) {
    final controller = TextEditingController(
      text: target.currentValue.toStringAsFixed(1),
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: _EditValueSheet(
            controller: controller,
            unit: target.unit,
            onSave: () {
              final normalized = controller.text.trim().replaceAll(',', '.');
              final value = double.tryParse(normalized);
              if (value == null || !value.isFinite) {
                HapticFeedback.heavyImpact();
                return;
              }
              HapticFeedback.mediumImpact();
              Navigator.pop(ctx);
              provider.addTargetEntry(
                target.id,
                value,
                note: 'Ручная корректировка',
              );
            },
          ),
        );
      },
    ).whenComplete(controller.dispose);
  }

  // ==============================================================
  // DELETE TARGET
  // ==============================================================

  void _confirmDeleteTarget(FitnessTarget target, FitnessProvider provider) {
    showDialog<void>(
      context: context,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => _IosDialog(
        title: 'Удалить цель?',
        message: '«${target.name}» и вся история прогресса будут удалены.',
        destructiveLabel: 'Удалить',
        onDestructive: () async {
          HapticFeedback.mediumImpact();
          await provider.deleteTarget(target.id);
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) Navigator.pop(context);
        },
      ),
    );
  }

  // ==============================================================
  // DELETE ENTRY
  // ==============================================================

  Future<void> _confirmDeleteEntry(
      FitnessTargetEntry entry,
      FitnessTarget target,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => _IosDialog(
        title: 'Удалить запись?',
        message: 'Результат за ${_formatDate(entry.date)} будет удалён.',
        destructiveLabel: 'Удалить',
        onDestructive: () {
          HapticFeedback.mediumImpact();
          Navigator.pop(ctx, true);
        },
      ),
    );

    if (confirm == true && mounted) {
      await context.read<FitnessProvider>().removeTargetEntry(
        target.id,
        entry.date,
      );
    }
  }
}

// ================================================================
// ENTRY SHEET
// ================================================================

class _EntrySheet extends StatelessWidget {
  final String title;
  final String unit;
  final String emoji;
  final Color accent;
  final TextEditingController controller;
  final TextEditingController noteController;
  final VoidCallback onSave;

  const _EntrySheet({
    required this.title,
    required this.unit,
    required this.emoji,
    required this.accent,
    required this.controller,
    required this.noteController,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return _SheetSurface(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SheetIcon(emoji: emoji, color: accent),
              SizedBox(width: r.s(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'НОВОЕ ИЗМЕРЕНИЕ',
                      style: GoogleFonts.inter(
                        color: _Zal.sage,
                        fontSize: r.fs(9),
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    SizedBox(height: r.s(3)),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: r.fs(17),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: r.s(14)),
          _Ornament(width: r.s(30), color: _Zal.sage.withValues(alpha: .45)),
          SizedBox(height: r.s(18)),
          const _FieldLabel(label: 'ТЕКУЩИЙ РЕЗУЛЬТАТ'),
          SizedBox(height: r.s(8)),
          _ValueInput(controller: controller, unit: unit),
          SizedBox(height: r.s(19)),
          const _FieldLabel(label: 'ЗАМЕТКА'),
          SizedBox(height: r.s(8)),
          TextField(
            controller: noteController,
            maxLines: 2,
            cursorColor: _Zal.sage,
            textCapitalization: TextCapitalization.sentences,
            style: GoogleFonts.inter(
              color: _Zal.ink,
              fontSize: r.fs(13),
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
            decoration: _fieldDecoration(
              hint: 'Как прошла тренировка? Что изменилось?',
            ),
          ),
          SizedBox(height: r.s(24)),
          _PrimarySheetButton(
            label: 'СОХРАНИТЬ РЕЗУЛЬТАТ',
            onPressed: onSave,
          ),
        ],
      ),
    );
  }
}

// ================================================================
// EDIT VALUE SHEET
// ================================================================

class _EditValueSheet extends StatelessWidget {
  final TextEditingController controller;
  final String unit;
  final VoidCallback onSave;

  const _EditValueSheet({
    required this.controller,
    required this.unit,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return _SheetSurface(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'РУЧНАЯ КОРРЕКТИРОВКА',
            style: GoogleFonts.inter(
              color: _Zal.sage,
              fontSize: r.fs(9),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
            ),
          ),
          SizedBox(height: r.s(6)),
          Text(
            'Изменить результат',
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: r.fs(22),
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          SizedBox(height: r.s(12)),
          _Ornament(width: r.s(30), color: _Zal.sage.withValues(alpha: .45)),
          SizedBox(height: r.s(18)),
          _ValueInput(controller: controller, unit: unit),
          SizedBox(height: r.s(24)),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: r.s(52),
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _Zal.muted,
                      side: const BorderSide(color: _Zal.lineStrong),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(r.s(15)),
                      ),
                    ),
                    child: Text(
                      'Отмена',
                      style: GoogleFonts.inter(
                        fontSize: r.fs(13),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: r.s(10)),
              Expanded(
                flex: 2,
                child: _PrimarySheetButton(label: 'СОХРАНИТЬ', onPressed: onSave),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ================================================================
// SHEET COMPONENTS
// ================================================================

class _SheetSurface extends StatelessWidget {
  final Widget child;

  const _SheetSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Container(
      padding: EdgeInsets.fromLTRB(r.s(20), r.s(12), r.s(20), r.s(24)),
      decoration: BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.s(30))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: r.s(38),
              height: r.s(4),
              decoration: BoxDecoration(
                color: _Zal.line,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            SizedBox(height: r.s(20)),
            child,
          ],
        ),
      ),
    );
  }
}

class _SheetIcon extends StatelessWidget {
  final String emoji;
  final Color color;

  const _SheetIcon({required this.emoji, required this.color});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Container(
      width: r.s(46),
      height: r.s(46),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(r.s(14)),
        border: Border.all(color: _inkAccent(color).withValues(alpha: .30)),
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: TextStyle(fontSize: r.fs(21))),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;

  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Row(
      children: [
        const _Diamond(size: 4, color: _Zal.gold),
        SizedBox(width: r.s(7)),
        Text(
          label,
          style: GoogleFonts.inter(
            color: _Zal.sage,
            fontSize: r.fs(9),
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

class _ValueInput extends StatelessWidget {
  final TextEditingController controller;
  final String unit;

  const _ValueInput({required this.controller, required this.unit});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: false,
      ),
      autofocus: true,
      cursorColor: _Zal.sage,
      style: GoogleFonts.manrope(
        color: _Zal.ink,
        fontSize: r.fs(33),
        fontWeight: FontWeight.w900,
        letterSpacing: -1.3,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: '0,0',
        hintStyle: GoogleFonts.manrope(
          color: _Zal.muted.withValues(alpha: .55),
          fontSize: r.fs(33),
          fontWeight: FontWeight.w800,
        ),
        suffixText: unit,
        suffixStyle: GoogleFonts.inter(
          color: _Zal.sage,
          fontSize: r.fs(14),
          fontWeight: FontWeight.w800,
        ),
        filled: true,
        fillColor: _Zal.paper,
        contentPadding: EdgeInsets.symmetric(
          horizontal: r.s(15),
          vertical: r.s(17),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.s(15)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.s(15)),
          borderSide: const BorderSide(color: _Zal.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.s(15)),
          borderSide: const BorderSide(color: _Zal.sage, width: 1.4),
        ),
      ),
    );
  }
}

class _PrimarySheetButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _PrimarySheetButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return SizedBox(
      width: double.infinity,
      height: r.s(53),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _Zal.forest,
          foregroundColor: _Zal.lime,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.s(15)),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.fs(11),
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}

InputDecoration _fieldDecoration({required String hint}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: 12),
    filled: true,
    fillColor: _Zal.paper,
    contentPadding: const EdgeInsets.all(14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _Zal.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _Zal.sage, width: 1.4),
    ),
  );
}

// ================================================================
// REUSABLE UI
// ================================================================

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final Color background;
  final Color? borderColor;
  final double size;
  final String? tooltip;

  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.color = _Zal.forest,
    this.background = _Zal.paper,
    this.borderColor,
    this.size = 38,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    final button = Material(
      color: background,
      shape: CircleBorder(
        side: BorderSide(
          color: borderColor ?? _Zal.sage.withValues(alpha: .32),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, color: color, size: r.s(18)),
        ),
      ),
    );

    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class _GlassTag extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color? color;
  final bool onDark;

  const _GlassTag({
    required this.label,
    this.icon,
    this.color,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final fg = color ?? (onDark ? Colors.white : _Zal.ink);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.s(10), vertical: r.s(7)),
      decoration: BoxDecoration(
        color: onDark
            ? Colors.black.withValues(alpha: .34)
            : _Zal.paper.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(r.s(9)),
        border: Border.all(
          color: onDark
              ? Colors.white.withValues(alpha: .22)
              : _Zal.line,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: fg, size: r.s(11)),
            SizedBox(width: r.s(5)),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: fg,
                fontSize: r.fs(8),
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _HeroMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: r.fs(8),
            fontWeight: FontWeight.w900,
            letterSpacing: 1.3,
          ),
        ),
        SizedBox(height: r.s(5)),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            color: color,
            fontSize: r.fs(17),
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ImprovementBadge extends StatelessWidget {
  final double value;
  final bool isImprovement;

  const _ImprovementBadge({
    required this.value,
    required this.isImprovement,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);
    final color = isImprovement ? _Zal.sage : _Zal.rose;
    final soft = isImprovement ? _Zal.sageSoft : _Zal.roseSoft;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.s(10), vertical: r.s(8)),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(r.s(11)),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            value > 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: color,
            size: r.s(15),
          ),
          SizedBox(width: r.s(5)),
          Text(
            _signed(value),
            style: GoogleFonts.inter(
              color: color,
              fontSize: r.fs(12),
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickFact extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _QuickFact({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.s(10), vertical: r.s(12)),
      decoration: _surface(radius: r.s(15)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: r.s(28),
            height: r.s(28),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(r.s(9)),
            ),
            child: Icon(icon, color: accent, size: r.s(15)),
          ),
          SizedBox(height: r.s(9)),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: r.fs(7),
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
            ),
          ),
          SizedBox(height: r.s(4)),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: r.fs(11),
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryChange extends StatelessWidget {
  final double value;
  final Color color;
  final bool isPositive;

  const _HistoryChange({
    required this.value,
    required this.color,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.s(7), vertical: r.s(5)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositive ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
            size: r.s(10),
            color: color,
          ),
          SizedBox(width: r.s(3)),
          Text(
            _signed(value),
            style: GoogleFonts.inter(
              color: color,
              fontSize: r.fs(10),
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

// ================================================================
// PROGRESS TRACK
// ================================================================

class _ProgressTrack extends StatelessWidget {
  final double value;
  final Color color;
  final Color trackColor;
  final double height;
  final bool reduceMotion;

  const _ProgressTrack({
    required this.value,
    required this.color,
    required this.trackColor,
    this.height = 7,
    this.reduceMotion = false,
  });

  @override
  Widget build(BuildContext context) {
    final progress = value.clamp(0.0, 1.0).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                Positioned.fill(child: ColoredBox(color: trackColor)),
                AnimatedContainer(
                  duration: Duration(milliseconds: reduceMotion ? 0 : 850),
                  curve: Curves.easeOutCubic,
                  width: constraints.maxWidth * progress,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                if (progress > 0.025)
                  Positioned(
                    left: (constraints.maxWidth * progress - height * 0.72)
                        .clamp(0.0, constraints.maxWidth)
                        .toDouble(),
                    top: height * 0.16,
                    child: Container(
                      width: height * 0.68,
                      height: height * 0.68,
                      decoration: BoxDecoration(
                        color: _onColor(color),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ================================================================
// DIALOG
// ================================================================

class _IosDialog extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onDestructive;
  final String cancelLabel;
  final String destructiveLabel;

  const _IosDialog({
    required this.title,
    required this.message,
    required this.onDestructive,
    this.cancelLabel = 'Отмена',
    this.destructiveLabel = 'Удалить',
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 36),
      child: Container(
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _Zal.line),
          boxShadow: [
            BoxShadow(
              color: _Zal.shadow.withValues(alpha: .12),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 23, 22, 20),
              child: Column(
                children: [
                  const _Diamond(size: 5, color: _Zal.gold),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 12,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            Container(height: 1, color: _Zal.line),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      child: Center(
                        child: Text(
                          cancelLabel,
                          style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 49, color: _Zal.line),
                Expanded(
                  child: InkWell(
                    onTap: onDestructive,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      child: Center(
                        child: Text(
                          destructiveLabel,
                          style: GoogleFonts.inter(
                            color: _Zal.rose,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ================================================================
// PAINTERS — пунктиры как в ленте дня
// ================================================================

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
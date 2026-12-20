// features/fitness/database/ui/screens/fitness_targets_screen.dart
//
// ZAL LIFE — LIGHT EDITORIAL EDITION
// Тот же дизайн-язык, что и DayFeedScreen: палитра _Zal, бумага,
// хайрлайны, орнаменты, Manrope (заголовки/цифры) + Inter (капс).
//
// v18: ПЛАНЫ ДОСТИЖЕНИЯ —
//   — бейдж «в графике / отстаём / опережаем» + темп на карточке цели
//   — селектор темпа при создании («+2 кг/нед» или «от дедлайна»)
//     с guardrails-проверкой реалистичности
//   — пункт «План темпа» в меню долгого тапа
// ═══════════════════════════════════════════════════════════════════

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/fitness_plan.dart';
import '../../../providers/fitness_provider.dart';
import '../widgets/fitness_plan_widgets.dart';
import 'fitness_target_details_screen.dart';

// ═══════════════════════════════════════════════════════════════════
//  DESIGN SYSTEM — эталон DayFeedScreen (light editorial)
// ═══════════════════════════════════════════════════════════════════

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
  static const yellowSoft = Color(0xFFF6EFDD);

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

  double s(double v) => v * scale;
  double fs(double v) => v * scale;
}

/// Яркий акцент цели не читается на бумаге как текст —
/// притягиваем к лесному, сохраняя оттенок.
Color _inkAccent(Color c) => Color.lerp(c, _Zal.forest, .45)!;

/// Заполнение полосы прогресса: плотнее, чем track.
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

// ═══════════════════════════════════════════════════════════════════
//  EDITORIAL-ЭЛЕМЕНТЫ
// ═══════════════════════════════════════════════════════════════════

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

class _SheetHandle extends StatelessWidget {
  final double width;
  final double topMargin;

  const _SheetHandle({this.width = 38, this.topMargin = 12});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: width,
      height: 4,
      margin: EdgeInsets.only(top: topMargin),
      decoration: BoxDecoration(
        color: _Zal.line,
        borderRadius: BorderRadius.circular(5),
      ),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════════
//  EXERCISE THUMB & COVER
// ═══════════════════════════════════════════════════════════════════

class _ExerciseThumb extends StatelessWidget {
  final Exercise? exercise;
  final String fallbackEmoji;
  final double size;
  final double radius;
  final Color accent;

  const _ExerciseThumb({
    this.exercise,
    required this.fallbackEmoji,
    required this.size,
    required this.radius,
    required this.accent,
  });

  Widget _fallback() => Text(
    fallbackEmoji,
    style: TextStyle(fontSize: size * 0.45, height: 1),
  );

  @override
  Widget build(BuildContext context) {
    final hasImage = exercise?.imageUrl != null && exercise!.imageUrl!.isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: hasImage
            ? null
            : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: .22),
            accent.withValues(alpha: .08),
          ],
        ),
        color: hasImage ? _Zal.paperAlt : null,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: hasImage ? _Zal.line : _inkAccent(accent).withValues(alpha: .25),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasImage
          ? _AppImage(
        path: exercise!.imageUrl,
        fit: BoxFit.cover,
        cachePx: (size * 3).round(),
        fallback: _fallback(),
      )
          : _fallback(),
    );
  }
}

/// Обложка: с фото — тёмный скрим и белый текст;
/// без фото — светлая editorial-сцена с чернильным текстом.
class _ExerciseCover extends StatelessWidget {
  final Exercise? exercise;
  final String fallbackEmoji;
  final Color accent;
  final Widget Function(BuildContext context, bool onDark) contentBuilder;
  final int? cachePx;

  const _ExerciseCover({
    this.exercise,
    required this.fallbackEmoji,
    required this.accent,
    required this.contentBuilder,
    this.cachePx,
  });

  @override
  Widget build(BuildContext context) {
    final url = exercise?.imageUrl;
    final hasImage = url != null && url.isNotEmpty;
    final onDark = hasImage;

    // Плейсхолдер под фото — тёмная плашка: белый текст остаётся читаемым
    // даже если картинка не загрузилась.
    final photoFallback = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(accent, _Zal.forest, .55)!,
            _Zal.forest,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -30,
            child: Opacity(
              opacity: .12,
              child: Text(
                fallbackEmoji,
                style: const TextStyle(fontSize: 140, height: 1),
              ),
            ),
          ),
        ],
      ),
    );

    final lightPlate = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: .22),
            _Zal.sageSoft,
            _Zal.paperAlt,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            bottom: -30,
            child: Opacity(
              opacity: .16,
              child: Text(
                fallbackEmoji,
                style: const TextStyle(fontSize: 140, height: 1),
              ),
            ),
          ),
          Positioned(
            left: -40,
            top: -40,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: .55),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        hasImage
            ? _AppImage(
          path: url!,
          fit: BoxFit.cover,
          cachePx: cachePx ?? 900,
          fallback: photoFallback,
        )
            : lightPlate,
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: onDark
                  ? [
                Colors.transparent,
                Colors.transparent,
                _Zal.forest.withValues(alpha: .42),
                _Zal.forest.withValues(alpha: .90),
              ]
                  : [
                Colors.transparent,
                Colors.transparent,
                _Zal.paper.withValues(alpha: .40),
                _Zal.paper.withValues(alpha: .90),
              ],
              stops: const [0.0, 0.35, 0.70, 1.0],
            ),
          ),
        ),
        contentBuilder(context, onDark),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════

class FitnessTargetsScreen extends StatefulWidget {
  final bool isDark;

  const FitnessTargetsScreen({super.key, this.isDark = false});

  @override
  State<FitnessTargetsScreen> createState() => _FitnessTargetsScreenState();
}

class _FitnessTargetsScreenState extends State<FitnessTargetsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Exercise? _resolveExercise(FitnessProvider provider, String? exerciseId) {
    if (exerciseId == null || exerciseId.isEmpty) return null;
    try {
      return provider.exercises.firstWhere((e) => e.id == exerciseId);
    } catch (_) {
      return null;
    }
  }

  String _plural(int n, String one, String few, String many) {
    final mod10 = n % 10;
    final mod100 = n % 100;
    if (mod10 == 1 && mod100 != 11) return one;
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return few;
    return many;
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final r = _R(context);

    final active = provider.targets
        .where((t) => t.status == FitnessTargetStatus.active)
        .toList();
    final completed = provider.targets
        .where((t) => t.status == FitnessTargetStatus.completed)
        .toList();
    final other = provider.targets
        .where((t) =>
    t.status == FitnessTargetStatus.paused ||
        t.status == FitnessTargetStatus.abandoned)
        .toList();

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
            SliverAppBar(
              pinned: true,
              backgroundColor: _Zal.canvas,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              leadingWidth: 60,
              leading: Padding(
                padding: EdgeInsets.only(
                  left: r.s(16),
                  top: r.s(10),
                  bottom: r.s(10),
                ),
                child: _RoundBtn(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Назад',
                  size: r.s(36),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(context);
                  },
                ),
              ),
              title: Text(
                'Цели',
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
                  child: _RoundBtn(
                    icon: Icons.add_rounded,
                    tooltip: 'Новая цель',
                    size: r.s(36),
                    filled: true,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      _showCreateTargetSheet(context, provider, r);
                    },
                  ),
                ),
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(r.s(20), r.s(8), r.s(20), r.s(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const _Diamond(size: 5, color: _Zal.gold),
                        SizedBox(width: r.s(7)),
                        Text(
                          'МОИ ЦЕЛИ',
                          style: GoogleFonts.inter(
                            color: _Zal.sage,
                            fontSize: r.fs(9),
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                        SizedBox(width: r.s(9)),
                        Expanded(
                          child: Container(height: 1, color: _Zal.line),
                        ),
                      ],
                    ),
                    SizedBox(height: r.s(6)),
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_Zal.forest, _Zal.sage, _Zal.gold],
                        stops: [0.0, 0.62, 1.0],
                      ).createShader(bounds),
                      child: Text(
                        'Цели',
                        style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: r.fs(28),
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.9,
                        ),
                      ),
                    ),
                    SizedBox(height: r.s(2)),
                    Text(
                      '${provider.targets.length} '
                          '${_plural(provider.targets.length, "цель", "цели", "целей")}',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: r.fs(13),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(r.s(16), r.s(4), r.s(16), r.s(12)),
                child: Container(
                  padding: EdgeInsets.all(r.s(4)),
                  decoration: BoxDecoration(
                    color: _Zal.paperAlt,
                    borderRadius: BorderRadius.circular(r.s(14)),
                    border: Border.all(color: _Zal.line),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    labelColor: _Zal.lime,
                    unselectedLabelColor: _Zal.muted,
                    indicator: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_Zal.forest, _Zal.sage],
                      ),
                      borderRadius: BorderRadius.circular(r.s(11)),
                      boxShadow: [
                        BoxShadow(
                          color: _Zal.sage.withValues(alpha: .26),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    labelStyle: GoogleFonts.inter(
                      fontSize: r.fs(10),
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                    unselectedLabelStyle: GoogleFonts.inter(
                      fontSize: r.fs(10),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                    tabs: [
                      Tab(text: 'АКТИВНЫЕ ${active.length}'),
                      Tab(text: 'ГОТОВО ${completed.length}'),
                      Tab(text: 'АРХИВ ${other.length}'),
                    ],
                  ),
                ),
              ),
            ),

            SliverFillRemaining(
              hasScrollBody: true,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTargetsList(r, active, provider,
                      emptyMessage: 'НЕТ АКТИВНЫХ',
                      emptyHint: 'Поставьте первую цель'),
                  _buildTargetsList(r, completed, provider,
                      emptyMessage: 'НИЧЕГО НЕ ДОСТИГНУТО',
                      emptyHint: 'Продолжайте тренироваться'),
                  _buildTargetsList(r, other, provider,
                      emptyMessage: 'АРХИВ ПУСТ',
                      emptyHint: 'Приостановленные цели появятся здесь'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetsList(
      _R r,
      List<FitnessTarget> targets,
      FitnessProvider provider, {
        required String emptyMessage,
        required String emptyHint,
      }) {
    if (targets.isEmpty) return _buildEmptyState(r, emptyMessage, emptyHint);

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(r.s(16), r.s(4), r.s(16), 40),
      itemCount: targets.length,
      itemBuilder: (context, index) =>
          _buildTargetCard(r, targets[index], provider),
    );
  }

  Widget _buildEmptyState(_R r, String title, String hint) {
    return Padding(
      padding: EdgeInsets.all(r.s(28)),
      child: Center(
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: _Zal.sage.withValues(alpha: .55),
            radius: r.s(22),
          ),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(
              horizontal: r.s(22),
              vertical: r.s(32),
            ),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(r.s(22)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: r.s(76),
                  height: r.s(76),
                  decoration: BoxDecoration(
                    color: _Zal.sageSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Zal.sage.withValues(alpha: .22)),
                  ),
                  child: Icon(Icons.flag_rounded,
                      size: r.s(32), color: _Zal.sage),
                ),
                SizedBox(height: r.s(18)),
                Text(
                  'ЦЕЛИ',
                  style: GoogleFonts.inter(
                    fontSize: r.fs(9),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                    color: _Zal.sage,
                  ),
                ),
                SizedBox(height: r.s(6)),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.manrope(
                    fontSize: r.fs(19),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: _Zal.ink,
                  ),
                ),
                SizedBox(height: r.s(9)),
                _Ornament(
                  width: r.s(26),
                  color: _Zal.sage.withValues(alpha: .5),
                ),
                SizedBox(height: r.s(10)),
                Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: r.fs(12.5),
                    height: 1.45,
                    color: _Zal.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // v18: карточка цели + бейдж статуса плана + темп
  Widget _buildTargetCard(
      _R r, FitnessTarget target, FitnessProvider provider) {
    final progress = target.progressPercent;
    final isCompleted = target.status == FitnessTargetStatus.completed;
    final isPaused = target.status == FitnessTargetStatus.paused;
    final exercise = _resolveExercise(provider, target.exerciseId);

    final accent = isCompleted ? _Zal.sage : target.accentColor;
    final coverAccent = isPaused ? _Zal.muted : accent;
    final valueColor = isCompleted
        ? _Zal.sage
        : isPaused
        ? _Zal.muted
        : _inkAccent(target.accentColor);
    final barColor = isCompleted
        ? _Zal.sage
        : isPaused
        ? _Zal.lineStrong
        : _trackFill(target.accentColor);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: FitnessTargetDetailsScreen(
                target: target,
                isDark: widget.isDark,
              ),
            ),
          ),
        );
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _showTargetOptions(context, target, provider, r);
      },
      child: Container(
        margin: EdgeInsets.only(bottom: r.s(12)),
        decoration: _surface(radius: r.s(20)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: r.s(170),
              child: _ExerciseCover(
                exercise: exercise,
                fallbackEmoji: target.type.emoji,
                accent: coverAccent,
                cachePx: (r.s(360) * 3).round(),
                contentBuilder: (context, onDark) => Padding(
                  padding: EdgeInsets.all(r.s(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: r.s(9),
                                vertical: r.s(5),
                              ),
                              decoration: BoxDecoration(
                                color: onDark
                                    ? Colors.black.withValues(alpha: .34)
                                    : _Zal.paper.withValues(alpha: .92),
                                borderRadius: BorderRadius.circular(r.s(8)),
                                border: Border.all(
                                  color: onDark
                                      ? Colors.white.withValues(alpha: .22)
                                      : _Zal.line,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    target.type.emoji,
                                    style: TextStyle(fontSize: r.fs(10)),
                                  ),
                                  SizedBox(width: r.s(4)),
                                  Flexible(
                                    child: Text(
                                      target.type.displayName.toUpperCase(),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        color:
                                        onDark ? Colors.white : _Zal.ink,
                                        fontSize: r.fs(8),
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.0,
                                        height: 1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (isCompleted)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: r.s(9),
                                vertical: r.s(5),
                              ),
                              decoration: BoxDecoration(
                                color: _Zal.lime,
                                borderRadius: BorderRadius.circular(r.s(8)),
                                border: Border.all(
                                  color: _Zal.sage.withValues(alpha: .35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.emoji_events_rounded,
                                      color: _Zal.forest, size: 11),
                                  const SizedBox(width: 4),
                                  Text(
                                    'ГОТОВО',
                                    style: GoogleFonts.inter(
                                      color: _Zal.forest,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.0,
                                      height: 1,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (target.deadline != null)
                            _buildDeadlineChipOnCover(r, target, onDark),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        target.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          color: onDark ? Colors.white : _Zal.ink,
                          fontSize: r.fs(20),
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                          height: 1.15,
                        ),
                      ),
                      if (target.description.isNotEmpty) ...[
                        SizedBox(height: r.s(4)),
                        Text(
                          target.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: onDark
                                ? Colors.white.withValues(alpha: .82)
                                : _Zal.muted,
                            fontSize: r.fs(11),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(r.s(16)),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          target.formattedCurrent,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            fontSize: r.fs(30),
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1.2,
                            height: 1,
                            color: valueColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      SizedBox(width: r.s(4)),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          target.unit,
                          style: GoogleFonts.inter(
                            fontSize: r.fs(12),
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: _Zal.muted,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          'ИЗ ${target.formattedTarget}',
                          style: GoogleFonts.inter(
                            fontSize: r.fs(10),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            color: _Zal.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: r.s(12)),
                  _ProgressTrack(
                    value: progress,
                    color: barColor,
                    trackColor: _Zal.track,
                    height: r.s(6),
                    reduceMotion: _reduceMotion,
                  ),
                  SizedBox(height: r.s(8)),
                  Row(
                    children: [
                      Text(
                        '${(progress * 100).toInt()}% ВЫПОЛНЕНО',
                        style: GoogleFonts.inter(
                          fontSize: r.fs(9.5),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                          color: isCompleted ? _Zal.sage : _Zal.muted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: Text(
                          'ОСТАЛОСЬ ${target.formattedRemaining}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: r.fs(9.5),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: _Zal.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // v18: статус плана + темп
                  if (target.hasPlan) ...[
                    SizedBox(height: r.s(11)),
                    Container(height: 1, color: _Zal.line),
                    SizedBox(height: r.s(10)),
                    Row(
                      children: [
                        PlanStatusBadge(target: target),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            '${target.isAscending ? '+' : '−'}'
                                '${FitnessPlan.f(target.planPace ?? 0)} '
                                '${target.unit}/${target.planPeriod.short}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: r.fs(10),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: _Zal.inkSoft,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeadlineChipOnCover(_R r, FitnessTarget target, bool onDark) {
    final days = target.daysUntilDeadline ?? 0;
    final isOverdue = target.isOverdue;
    final fg = isOverdue
        ? _Zal.rose
        : (onDark ? Colors.white : _Zal.ink);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.s(9), vertical: r.s(5)),
      decoration: BoxDecoration(
        color: onDark
            ? Colors.black.withValues(alpha: .38)
            : _Zal.paper.withValues(alpha: .92),
        borderRadius: BorderRadius.circular(r.s(9)),
        border: Border.all(
          color: isOverdue
              ? _Zal.rose.withValues(alpha: .45)
              : (onDark ? Colors.white.withValues(alpha: .22) : _Zal.line),
          width: .8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOverdue ? Icons.warning_rounded : Icons.schedule_rounded,
            size: r.s(11),
            color: fg,
          ),
          SizedBox(width: r.s(4)),
          Text(
            isOverdue ? 'ПРОСРОЧЕНО' : '$days ДН.',
            style: GoogleFonts.inter(
              fontSize: r.fs(9.5),
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
              height: 1,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateTargetSheet(
      BuildContext context, FitnessProvider provider, _R r) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.92,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (ctx, scrollController) => Container(
          decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius: BorderRadius.vertical(top: Radius.circular(r.s(30))),
          ),
          child: _TargetBuilderSheet(
            provider: provider,
            r: r,
            scrollController: scrollController,
          ),
        ),
      ),
    );
  }

  void _showTargetOptions(BuildContext context, FitnessTarget target,
      FitnessProvider provider, _R r) {
    final isActive = target.status == FitnessTargetStatus.active;
    final isPaused = target.status == FitnessTargetStatus.paused;
    final isCompleted = target.status == FitnessTargetStatus.completed;
    final exercise = _resolveExercise(provider, target.exerciseId);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(r.s(20), r.s(12), r.s(20), r.s(24)),
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(r.s(30))),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SheetHandle(topMargin: 0),
              SizedBox(height: r.s(18)),
              Row(
                children: [
                  _ExerciseThumb(
                    exercise: exercise,
                    fallbackEmoji: target.type.emoji,
                    size: r.s(48),
                    radius: r.s(12),
                    accent: target.accentColor,
                  ),
                  SizedBox(width: r.s(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          target.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            fontSize: r.fs(17),
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.1,
                            color: _Zal.ink,
                          ),
                        ),
                        SizedBox(height: r.s(3)),
                        Text(
                          '${target.formattedCurrent} / '
                              '${target.formattedTarget} ${target.unit}',
                          style: GoogleFonts.inter(
                            fontSize: r.fs(12),
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: _inkAccent(target.accentColor),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: r.s(12)),
              _Ornament(
                width: r.s(30),
                color: _Zal.sage.withValues(alpha: .45),
              ),
              SizedBox(height: r.s(16)),
              _buildMenuItem(
                r,
                icon: Icons.analytics_rounded,
                iconColor: _inkAccent(target.accentColor),
                iconBg: target.accentColor.withValues(alpha: .16),
                title: 'Открыть детали',
                subtitle: 'График, история, прогноз',
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: provider,
                        child: FitnessTargetDetailsScreen(
                          target: target,
                          isDark: widget.isDark,
                        ),
                      ),
                    ),
                  );
                },
              ),

              // v18: план темпа прямо из списка
              if (!isCompleted)
                _buildMenuItem(
                  r,
                  icon: Icons.route_rounded,
                  iconColor: _Zal.sage,
                  iconBg: _Zal.sageSoft,
                  title: target.hasPlan
                      ? 'Изменить план темпа'
                      : 'Задать план темпа',
                  subtitle: target.hasPlan
                      ? '${target.isAscending ? '+' : '−'}'
                      '${FitnessPlan.f(target.planPace ?? 0)} '
                      '${target.unit}/${target.planPeriod.short} · '
                      '${target.planMode == TargetPlanMode.deadline ? "от дедлайна" : "свой темп"}'
                      : 'Как достигать: темп, график, статус',
                  onTap: () {
                    Navigator.pop(ctx);
                    showTargetPlanSheet(context, provider, target);
                  },
                ),
              if (isActive)
                _buildMenuItem(
                  r,
                  icon: Icons.emoji_events_rounded,
                  iconColor: _Zal.gold,
                  iconBg: _Zal.yellowSoft,
                  title: 'Отметить достигнутой',
                  onTap: () {
                    Navigator.pop(ctx);
                    provider.completeTarget(target.id);
                  },
                ),
              if (isActive)
                _buildMenuItem(
                  r,
                  icon: Icons.pause_circle_outline_rounded,
                  iconColor: _Zal.peach,
                  iconBg: _Zal.peachSoft,
                  title: 'Приостановить',
                  onTap: () {
                    Navigator.pop(ctx);
                    provider.pauseTarget(target.id);
                  },
                ),
              if (isPaused)
                _buildMenuItem(
                  r,
                  icon: Icons.play_circle_outline_rounded,
                  iconColor: _Zal.sage,
                  iconBg: _Zal.sageSoft,
                  title: 'Возобновить',
                  onTap: () {
                    Navigator.pop(ctx);
                    provider.resumeTarget(target.id);
                  },
                ),
              if (!isCompleted)
                _buildMenuItem(
                  r,
                  icon: Icons.delete_outline_rounded,
                  iconColor: _Zal.rose,
                  iconBg: _Zal.roseSoft,
                  title: 'Удалить',
                  destructive: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _confirmDeleteTarget(context, target, provider, r);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteTarget(BuildContext context, FitnessTarget target,
      FitnessProvider provider, _R r) {
    showDialog<void>(
      context: context,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => _IosDialog(
        r: r,
        title: 'Удалить цель?',
        message: '«${target.name}» будет удалена',
        onDestructive: () {
          HapticFeedback.mediumImpact();
          Navigator.pop(ctx, true);
          provider.deleteTarget(target.id);
        },
      ),
    );
  }

  Widget _buildMenuItem(
      _R r, {
        required IconData icon,
        required Color iconColor,
        required Color iconBg,
        required String title,
        String? subtitle,
        bool destructive = false,
        required VoidCallback onTap,
      }) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(r.s(14)),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(r.s(14)),
        child: Container(
          margin: EdgeInsets.only(bottom: r.s(8)),
          padding: EdgeInsets.all(r.s(12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.s(14)),
            border: Border.all(
              color: destructive
                  ? _Zal.rose.withValues(alpha: .28)
                  : _Zal.line,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: r.s(40),
                height: r.s(40),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(r.s(10)),
                ),
                child: Icon(icon, color: iconColor, size: r.s(19)),
              ),
              SizedBox(width: r.s(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: r.fs(13.5),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: destructive ? _Zal.rose : _Zal.ink,
                      ),
                    ),
                    if (subtitle != null) ...[
                      SizedBox(height: r.s(2)),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.fs(10.5),
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                          color: _Zal.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: _Zal.muted, size: r.s(20)),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  ROUND BUTTON
// ═══════════════════════════════════════════════════════════════════

class _RoundBtn extends StatelessWidget {
  final IconData icon;
  final double size;
  final bool filled;
  final String? tooltip;
  final VoidCallback onTap;

  const _RoundBtn({
    required this.icon,
    required this.size,
    required this.onTap,
    this.filled = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: filled ? null : _Zal.paper,
      shape: CircleBorder(
        side: BorderSide(
          color: filled
              ? _Zal.sage.withValues(alpha: .45)
              : _Zal.sage.withValues(alpha: .32),
        ),
      ),
      child: Ink(
        decoration: filled
            ? BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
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
            width: size,
            height: size,
            child: Icon(
              icon,
              size: size * .55,
              color: filled ? _Zal.lime : _Zal.forest,
            ),
          ),
        ),
      ),
    );

    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

// ═══════════════════════════════════════════════════════════════════
//  DIALOGS & SHEETS
// ═══════════════════════════════════════════════════════════════════

class _IosDialog extends StatelessWidget {
  const _IosDialog({
    required this.r,
    required this.title,
    required this.message,
    required this.onDestructive,
    this.cancelLabel = 'Отмена',
    this.destructiveLabel = 'Удалить',
  });

  final _R r;
  final String title;
  final String message;
  final VoidCallback onDestructive;
  final String cancelLabel;
  final String destructiveLabel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: r.s(48)),
      child: Container(
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(20)),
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
              padding: EdgeInsets.all(r.s(20)),
              child: Column(
                children: [
                  const _Diamond(size: 5, color: _Zal.gold),
                  SizedBox(height: r.s(12)),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(
                      fontSize: r.fs(17),
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.4,
                      color: _Zal.ink,
                    ),
                  ),
                  SizedBox(height: r.s(6)),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: r.fs(12.5),
                      color: _Zal.muted,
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
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: r.s(14)),
                      alignment: Alignment.center,
                      child: Text(
                        cancelLabel,
                        style: GoogleFonts.inter(
                          fontSize: r.fs(14),
                          fontWeight: FontWeight.w700,
                          color: _Zal.muted,
                        ),
                      ),
                    ),
                  ),
                ),
                Container(width: 1, height: 49, color: _Zal.line),
                Expanded(
                  child: InkWell(
                    onTap: onDestructive,
                    child: Container(
                      padding: EdgeInsets.symmetric(vertical: r.s(14)),
                      alignment: Alignment.center,
                      child: Text(
                        destructiveLabel,
                        style: GoogleFonts.inter(
                          fontSize: r.fs(14),
                          fontWeight: FontWeight.w900,
                          color: _Zal.rose,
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

// ═══════════════════════════════════════════════════════════════════
//  TARGET BUILDER
// ═══════════════════════════════════════════════════════════════════

class _TargetBuilderSheet extends StatefulWidget {
  final FitnessProvider provider;
  final _R r;
  final ScrollController? scrollController;

  const _TargetBuilderSheet({
    required this.provider,
    required this.r,
    this.scrollController,
  });

  @override
  State<_TargetBuilderSheet> createState() => _TargetBuilderSheetState();
}

class _TargetBuilderSheetState extends State<_TargetBuilderSheet> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _valueController = TextEditingController();
  final _repsController = TextEditingController(text: '10');

  FitnessTargetType _type = FitnessTargetType.strengthMax;
  Exercise? _selectedExercise;
  DateTime? _deadline;
  Color _selectedColor = _Zal.peach;
  String? _measurement;
  PlanConfig? _planConfig; // v18: конфиг плана темпа из селектора

  static const _colors = [
    _Zal.peach,
    _Zal.sage,
    _Zal.forest,
    _Zal.rose,
    _Zal.yellow,
    _Zal.blue,
  ];

  bool get _reduce => MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  Duration _dur(int ms) => Duration(milliseconds: _reduce ? 0 : ms);

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _valueController.dispose();
    _repsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.provider;
    final r = widget.r;
    final templates = provider.getTargetTemplates();
    final showRepsField = _type == FitnessTargetType.strengthReps;
    final showExercisePicker = _type.requiresExercise;
    final showMeasurementPicker = _type.requiresMeasurement;
    final accentInk = _inkAccent(_selectedColor);

    return Column(
      children: [
        _SheetHandle(width: r.s(38), topMargin: r.s(12)),
        Padding(
          padding: EdgeInsets.fromLTRB(r.s(20), r.s(18), r.s(20), 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const _Diamond(size: 4, color: _Zal.gold),
                        SizedBox(width: r.s(7)),
                        Text(
                          'НОВАЯ ЦЕЛЬ',
                          style: GoogleFonts.inter(
                            color: _Zal.sage,
                            fontSize: r.fs(9),
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: r.s(3)),
                    Text(
                      'Создать',
                      style: GoogleFonts.manrope(
                        fontSize: r.fs(26),
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.9,
                        height: 1.1,
                        color: _Zal.ink,
                      ),
                    ),
                  ],
                ),
              ),
              _RoundBtn(
                icon: Icons.close_rounded,
                tooltip: 'Закрыть',
                size: r.s(36),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        SizedBox(height: r.s(12)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: r.s(20)),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _Ornament(
              width: r.s(32),
              color: _Zal.sage.withValues(alpha: .45),
            ),
          ),
        ),
        SizedBox(height: r.s(16)),
        Expanded(
          child: ListView(
            controller: widget.scrollController,
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(32)),
            children: [
              if (templates.isNotEmpty) ...[
                _buildSectionLabel(r, 'ШАБЛОНЫ'),
                SizedBox(height: r.s(10)),
                SizedBox(
                  height: r.s(168),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: templates.length,
                    separatorBuilder: (_, __) => SizedBox(width: r.s(10)),
                    itemBuilder: (ctx, i) => _buildTemplateChip(r, templates[i]),
                  ),
                ),
                SizedBox(height: r.s(24)),
              ],

              _buildSectionLabel(r, 'ТИП ЦЕЛИ'),
              SizedBox(height: r.s(10)),
              Wrap(
                spacing: r.s(6),
                runSpacing: r.s(6),
                children: FitnessTargetType.values.map((type) {
                  final isSelected = type == _type;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _type = type;
                        if (!type.requiresExercise) _selectedExercise = null;
                        if (!type.requiresMeasurement) _measurement = null;
                      });
                    },
                    child: AnimatedContainer(
                      duration: _dur(180),
                      padding: EdgeInsets.symmetric(
                        horizontal: r.s(12),
                        vertical: r.s(8),
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? _selectedColor.withValues(alpha: .18)
                            : _Zal.paper,
                        borderRadius: BorderRadius.circular(r.s(10)),
                        border: Border.all(
                          color: isSelected ? accentInk : _Zal.line,
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(type.emoji,
                              style: TextStyle(fontSize: r.fs(13))),
                          SizedBox(width: r.s(4)),
                          Text(
                            type.displayName,
                            style: GoogleFonts.inter(
                              fontSize: r.fs(11),
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.1,
                              color: isSelected ? accentInk : _Zal.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),

              SizedBox(height: r.s(20)),
              _buildField(r,
                  controller: _nameController,
                  label: 'НАЗВАНИЕ',
                  hint: _hintName(_type)),
              SizedBox(height: r.s(12)),
              _buildField(r,
                  controller: _descController,
                  label: 'ОПИСАНИЕ',
                  hint: 'Опционально',
                  maxLines: 2),

              if (showExercisePicker) ...[
                SizedBox(height: r.s(20)),
                _buildSectionLabel(r, 'УПРАЖНЕНИЕ'),
                SizedBox(height: r.s(10)),
                GestureDetector(
                  onTap: () => _pickExercise(context, r),
                  child: Container(
                    padding: EdgeInsets.all(r.s(12)),
                    decoration: _surface(radius: r.s(12), shadow: false),
                    child: Row(
                      children: [
                        _ExerciseThumb(
                          exercise: _selectedExercise,
                          fallbackEmoji: _defaultExerciseEmoji(_type),
                          size: r.s(36),
                          radius: r.s(10),
                          accent: _selectedColor,
                        ),
                        SizedBox(width: r.s(10)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedExercise?.name ?? 'Выбрать упражнение',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: r.fs(14),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                  color: _selectedExercise != null
                                      ? _Zal.ink
                                      : _Zal.muted,
                                ),
                              ),
                              if (_selectedExercise != null)
                                Text(
                                  _selectedExercise!.muscleGroups
                                      .map((m) => m.displayName)
                                      .join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: r.fs(10),
                                    fontWeight: FontWeight.w500,
                                    color: _Zal.muted,
                                  ),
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
              ],

              if (showMeasurementPicker) ...[
                SizedBox(height: r.s(20)),
                _buildSectionLabel(r, 'ОБХВАТ'),
                SizedBox(height: r.s(10)),
                Wrap(
                  spacing: r.s(6),
                  runSpacing: r.s(6),
                  children: const [
                    ('chest', 'Грудь'),
                    ('waist', 'Талия'),
                    ('hips', 'Бёдра'),
                    ('biceps', 'Бицепс'),
                    ('thigh', 'Бедро'),
                    ('calf', 'Икра'),
                    ('neck', 'Шея'),
                    ('forearm', 'Предплечье'),
                  ].map((m) {
                    final isSelected = _measurement == m.$1;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _measurement = m.$1);
                      },
                      child: AnimatedContainer(
                        duration: _dur(180),
                        padding: EdgeInsets.symmetric(
                          horizontal: r.s(12),
                          vertical: r.s(8),
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _selectedColor.withValues(alpha: .18)
                              : _Zal.paper,
                          borderRadius: BorderRadius.circular(r.s(10)),
                          border: Border.all(
                            color: isSelected ? accentInk : _Zal.line,
                            width: 1.2,
                          ),
                        ),
                        child: Text(
                          m.$2,
                          style: GoogleFonts.inter(
                            fontSize: r.fs(12),
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.1,
                            color: isSelected ? accentInk : _Zal.inkSoft,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],

              SizedBox(height: r.s(20)),
              _buildSectionLabel(r, 'ЦЕЛЕВОЕ ЗНАЧЕНИЕ'),
              SizedBox(height: r.s(10)),
              Row(
                children: [
                  Expanded(
                    child: _buildValueField(r,
                        controller: _valueController,
                        suffix: _type.defaultUnit),
                  ),
                  if (showRepsField) ...[
                    SizedBox(width: r.s(10)),
                    SizedBox(
                      width: r.s(100),
                      child: _buildValueField(r,
                          controller: _repsController,
                          suffix: 'повт',
                          hint: '10'),
                    ),
                  ],
                ],
              ),

              SizedBox(height: r.s(20)),
              _buildSectionLabel(r, 'ДЕДЛАЙН'),
              SizedBox(height: r.s(10)),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: _pickDeadline,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.s(12),
                          vertical: r.s(12),
                        ),
                        decoration: _surface(radius: r.s(12), shadow: false),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today_rounded,
                                size: r.s(16), color: _Zal.sage),
                            SizedBox(width: r.s(10)),
                            Text(
                              _deadline != null
                                  ? '${_deadline!.day.toString().padLeft(2, '0')}.'
                                  '${_deadline!.month.toString().padLeft(2, '0')}.'
                                  '${_deadline!.year}'
                                  : 'Опционально',
                              style: GoogleFonts.inter(
                                fontSize: r.fs(14),
                                fontWeight: FontWeight.w700,
                                color: _deadline != null
                                    ? _Zal.ink
                                    : _Zal.muted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_deadline != null) ...[
                    SizedBox(width: r.s(8)),
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _deadline = null);
                      },
                      child: Container(
                        width: r.s(44),
                        height: r.s(44),
                        decoration: BoxDecoration(
                          color: _Zal.roseSoft,
                          borderRadius: BorderRadius.circular(r.s(10)),
                          border: Border.all(
                            color: _Zal.rose.withValues(alpha: .28),
                          ),
                        ),
                        child: const Icon(Icons.close_rounded,
                            color: _Zal.rose, size: 18),
                      ),
                    ),
                  ],
                ],
              ),

              SizedBox(height: r.s(20)),
              // v18: ПЛАН ТЕМПА — как достигать цели
              PlanPaceSelector(
                type: _type,
                unit: _type.defaultUnit,
                targetController: _valueController,
                parentDeadline: _deadline,
                profile: provider.profile,
                showStartValue: true,
                initialStartValue: _type == FitnessTargetType.bodyWeight
                    ? (provider.profile?.currentWeight ?? 0)
                    : 0,
                onChanged: (c) => _planConfig = c,
              ),

              SizedBox(height: r.s(20)),
              _buildSectionLabel(r, 'АКЦЕНТНЫЙ ЦВЕТ'),
              SizedBox(height: r.s(10)),
              Wrap(
                spacing: r.s(10),
                runSpacing: r.s(10),
                children: _colors.map((c) {
                  final isSelected = c.value == _selectedColor.value;
                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedColor = c);
                    },
                    child: AnimatedContainer(
                      duration: _dur(180),
                      width: r.s(40),
                      height: r.s(40),
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? _Zal.ink : _Zal.line,
                          width: isSelected ? 2.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: c.withValues(alpha: isSelected ? .40 : .18),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: isSelected
                          ? Icon(Icons.check_rounded,
                          color: _onColor(c), size: r.s(20))
                          : null,
                    ),
                  );
                }).toList(),
              ),

              SizedBox(height: r.s(32)),
              SizedBox(
                width: double.infinity,
                height: r.s(56),
                child: FilledButton(
                  onPressed: () => _createTarget(provider, r),
                  style: FilledButton.styleFrom(
                    backgroundColor: _Zal.forest,
                    foregroundColor: _Zal.lime,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.s(15)),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.flag_rounded, size: r.s(21)),
                      SizedBox(width: r.s(8)),
                      Text(
                        'СОЗДАТЬ ЦЕЛЬ',
                        style: GoogleFonts.inter(
                          fontSize: r.fs(13),
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _hintName(FitnessTargetType type) {
    switch (type) {
      case FitnessTargetType.strengthMax:
        return 'Например: Жим 100 кг';
      case FitnessTargetType.strengthReps:
        return 'Например: Жим 50×50';
      case FitnessTargetType.bodyweightReps:
        return 'Например: 10 подтягиваний';
      case FitnessTargetType.cardioDistance:
        return 'Например: Пробежать 10 км';
      case FitnessTargetType.cardioTime:
        return 'Например: 5 км за 25 мин';
      case FitnessTargetType.endurance:
        return 'Например: Планка 3 мин';
      case FitnessTargetType.bodyMeasurement:
        return 'Например: Бицепс 40 см';
      case FitnessTargetType.bodyWeight:
        return 'Например: Похудеть до 75 кг';
      case FitnessTargetType.volume:
        return 'Например: 10 тонн за тренировку';
      case FitnessTargetType.custom:
        return 'Своя цель';
      case FitnessTargetType.boxingRounds:
        return 'Например: 100 раундов';
      case FitnessTargetType.holdTime:
        return 'Например: Планка 3 минуты';
    }
  }

  String _defaultExerciseEmoji(FitnessTargetType type) {
    switch (type) {
      case FitnessTargetType.boxingRounds:
        return '🥊';
      case FitnessTargetType.holdTime:
        return '🧘';
      case FitnessTargetType.bodyweightReps:
        return '🤸';
      case FitnessTargetType.endurance:
        return '⚡';
      default:
        return '🏋️';
    }
  }

  List<ExerciseType> _allowedExerciseTypes(FitnessTargetType type) {
    switch (type) {
      case FitnessTargetType.boxingRounds:
        return [ExerciseType.boxing];
      case FitnessTargetType.holdTime:
        return [ExerciseType.yoga, ExerciseType.bodyweight];
      case FitnessTargetType.bodyweightReps:
        return [ExerciseType.bodyweight];
      case FitnessTargetType.endurance:
        return [
          ExerciseType.bodyweight,
          ExerciseType.cardio,
          ExerciseType.yoga,
        ];
      case FitnessTargetType.strengthMax:
      case FitnessTargetType.strengthReps:
        return [ExerciseType.strength];
      case FitnessTargetType.cardioDistance:
      case FitnessTargetType.cardioTime:
        return [ExerciseType.cardio];
      default:
        return ExerciseType.values;
    }
  }

  Widget _buildSectionLabel(_R r, String text) {
    return Padding(
      padding: EdgeInsets.only(left: r.s(2)),
      child: Row(
        children: [
          const _Diamond(size: 4, color: _Zal.gold),
          SizedBox(width: r.s(7)),
          Text(
            text,
            style: GoogleFonts.inter(
              fontSize: r.fs(9),
              fontWeight: FontWeight.w900,
              letterSpacing: 1.4,
              color: _Zal.sage,
            ),
          ),
          SizedBox(width: r.s(9)),
          Expanded(child: Container(height: 1, color: _Zal.line)),
        ],
      ),
    );
  }

  Widget _buildField(
      _R r, {
        required TextEditingController controller,
        required String label,
        required String hint,
        int maxLines = 1,
      }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(r, label),
        SizedBox(height: r.s(8)),
        TextField(
          controller: controller,
          maxLines: maxLines,
          cursorColor: _Zal.sage,
          textCapitalization: TextCapitalization.sentences,
          style: GoogleFonts.inter(
            fontSize: r.fs(15),
            fontWeight: FontWeight.w600,
            height: 1.4,
            color: _Zal.ink,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: r.fs(14),
              fontWeight: FontWeight.w500,
            ),
            filled: true,
            fillColor: _Zal.paper,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(12)),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(12)),
              borderSide: const BorderSide(color: _Zal.line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(12)),
              borderSide: const BorderSide(color: _Zal.sage, width: 1.4),
            ),
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.s(12),
              vertical: r.s(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildValueField(
      _R r, {
        required TextEditingController controller,
        required String suffix,
        String? hint,
      }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      cursorColor: _Zal.sage,
      style: GoogleFonts.manrope(
        fontSize: r.fs(22),
        fontWeight: FontWeight.w900,
        letterSpacing: -0.8,
        color: _Zal.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      decoration: InputDecoration(
        hintText: hint ?? '0',
        hintStyle: GoogleFonts.manrope(
          color: _Zal.muted.withValues(alpha: .55),
          fontSize: r.fs(22),
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
        ),
        suffixText: suffix,
        suffixStyle: GoogleFonts.inter(
          fontSize: r.fs(12),
          fontWeight: FontWeight.w800,
          color: _Zal.sage,
        ),
        filled: true,
        fillColor: _Zal.paper,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.s(12)),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.s(12)),
          borderSide: const BorderSide(color: _Zal.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.s(12)),
          borderSide: const BorderSide(color: _Zal.sage, width: 1.4),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: r.s(12),
          vertical: r.s(16),
        ),
      ),
    );
  }

  Widget _buildTemplateChip(_R r, FitnessTarget t) {
    Exercise? exercise;
    if (t.exerciseId != null && t.exerciseId!.isNotEmpty) {
      try {
        exercise =
            widget.provider.exercises.firstWhere((e) => e.id == t.exerciseId);
      } catch (_) {}
    }

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        _nameController.text = t.name;
        _descController.text = t.description;
        _valueController.text = t.targetValue.toString();
        setState(() {
          _type = t.type;
          _selectedColor = _nearestPowerColor(t.accentColor);
          if (t.exerciseId != null) {
            try {
              _selectedExercise = widget.provider.exercises
                  .firstWhere((e) => e.id == t.exerciseId);
            } catch (_) {
              _selectedExercise = null;
            }
          } else {
            _selectedExercise = null;
          }
          if (t.extra.containsKey('measurement')) {
            _measurement = t.extra['measurement'] as String?;
          } else {
            _measurement = null;
          }
          if (t.extra.containsKey('reps')) {
            _repsController.text = (t.extra['reps'] as int).toString();
          } else {
            _repsController.text = '10';
          }
        });
      },
      child: Container(
        width: r.s(155),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(r.s(14)),
          border: Border.all(color: _Zal.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: r.s(168),
          child: _ExerciseCover(
            exercise: exercise,
            fallbackEmoji: t.type.emoji,
            accent: t.accentColor,
            cachePx: 480,
            contentBuilder: (context, onDark) => Padding(
              padding: EdgeInsets.all(r.s(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.s(7),
                      vertical: r.s(4),
                    ),
                    decoration: BoxDecoration(
                      color: onDark
                          ? Colors.black.withValues(alpha: .34)
                          : _Zal.paper.withValues(alpha: .92),
                      borderRadius: BorderRadius.circular(r.s(6)),
                      border: Border.all(
                        color: onDark
                            ? Colors.white.withValues(alpha: .20)
                            : _Zal.line,
                      ),
                    ),
                    child: Text(
                      t.type.displayName.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: onDark ? Colors.white : _Zal.ink,
                        fontSize: r.fs(7.5),
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        height: 1,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    t.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: r.fs(13),
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      height: 1.2,
                      color: onDark ? Colors.white : _Zal.ink,
                    ),
                  ),
                  SizedBox(height: r.s(4)),
                  Text(
                    '${t.formattedTarget} ${t.unit}',
                    style: GoogleFonts.inter(
                      fontSize: r.fs(11),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      color: onDark
                          ? Colors.white.withValues(alpha: .85)
                          : _Zal.sage,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Ближайший акцент из editorial-палитры.
  Color _nearestPowerColor(Color original) {
    var best = _colors.first;
    var bestDist = double.infinity;
    for (final c in _colors) {
      final dr = (c.red - original.red).toDouble();
      final dg = (c.green - original.green).toDouble();
      final db = (c.blue - original.blue).toDouble();
      final dist = dr * dr + dg * dg + db * db;
      if (dist < bestDist) {
        bestDist = dist;
        best = c;
      }
    }
    return best;
  }

  Future<void> _pickExercise(BuildContext context, _R r) async {
    final allowedTypes = _allowedExerciseTypes(_type);
    final filtered = widget.provider.exercises
        .where((e) => allowedTypes.contains(e.exerciseType))
        .toList();

    final result = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: _Zal.ink.withValues(alpha: .32),
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: BoxDecoration(
          color: _Zal.canvas,
          borderRadius: BorderRadius.vertical(top: Radius.circular(r.s(30))),
        ),
        child: _ExercisePickerSheet(
          exercises: filtered.isEmpty ? widget.provider.exercises : filtered,
          r: r,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() => _selectedExercise = result);
    }
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _Zal.sage,
            onPrimary: _Zal.paper,
            surface: _Zal.paper,
            onSurface: _Zal.ink,
          ),
          dialogTheme: const DialogThemeData(backgroundColor: _Zal.paper),
        ),
        child: child!,
      ),
    );

    if (date != null && mounted) setState(() => _deadline = date);
  }

  // v18: создание цели + плана темпа одним сценарием
  Future<void> _createTarget(FitnessProvider provider, _R r) async {
    final name = _nameController.text.trim();
    final value =
        double.tryParse(_valueController.text.replaceAll(',', '.')) ?? 0;

    if (name.isEmpty) {
      HapticFeedback.mediumImpact();
      _snack(r, 'Введите название цели', _Zal.rose);
      return;
    }
    if (value <= 0) {
      HapticFeedback.mediumImpact();
      _snack(r, 'Введите целевое значение', _Zal.rose);
      return;
    }
    if (_type.requiresExercise && _selectedExercise == null) {
      HapticFeedback.mediumImpact();
      _snack(r, 'Выберите упражнение', _Zal.rose);
      return;
    }
    if (_type.requiresMeasurement && _measurement == null) {
      HapticFeedback.mediumImpact();
      _snack(r, 'Выберите обхват', _Zal.rose);
      return;
    }

    final cfg = _planConfig;
    if (cfg != null && cfg.enabled && !cfg.isValid) {
      HapticFeedback.mediumImpact();
      _snack(r, 'Проверь настройки плана темпа', _Zal.rose);
      return;
    }

    final extra = <String, dynamic>{};
    if (_type == FitnessTargetType.strengthReps) {
      extra['reps'] = int.tryParse(_repsController.text) ?? 10;
    }
    if (_measurement != null) extra['measurement'] = _measurement;

    // v18: точка А берётся из селектора плана (текущий результат),
    // иначе — как раньше (вес тела из профиля, остальное 0).
    double startValue = 0;
    if (cfg != null && cfg.enabled && cfg.isValid) {
      startValue = cfg.startValue;
    } else if (_type == FitnessTargetType.bodyWeight) {
      startValue = provider.profile?.currentWeight ?? 0;
    }

    final target = FitnessTarget(
      id: const Uuid().v4(),
      name: name,
      description: _descController.text.trim(),
      type: _type,
      exerciseId: _selectedExercise?.id,
      targetValue: value,
      startValue: startValue,
      currentValue: startValue,
      unit: _type.defaultUnit,
      deadline: (cfg != null && cfg.enabled ? cfg.deadline : null) ?? _deadline,
      accentColor: _selectedColor,
      extra: extra,
    );

    final created = await provider.addTarget(target);

    if (cfg != null && cfg.enabled && cfg.isValid) {
      await provider.setTargetPlan(
        created.id,
        pace: cfg.pace,
        period: cfg.period,
        mode: cfg.mode,
        deadline: cfg.deadline ?? _deadline,
      );
    }

    HapticFeedback.mediumImpact();
    if (!mounted) return;

    Navigator.pop(context);
    _snack(
      r,
      cfg != null && cfg.enabled
          ? 'Цель создана · план ${FitnessPlan.f(cfg.pace)} '
          '${_type.defaultUnit}/${cfg.period.short}'
          : 'Цель «$name» создана',
      _Zal.sage,
    );
  }

  void _snack(_R r, String text, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Row(
          children: [
            Icon(
              color == _Zal.rose
                  ? Icons.warning_amber_rounded
                  : Icons.check_circle_rounded,
              color: color,
              size: 18,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: _Zal.paper,
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r.s(14)),
          side: BorderSide(color: color.withValues(alpha: .35)),
        ),
      ));
  }
}

// ═══════════════════════════════════════════════════════════════════
//  EXERCISE PICKER
// ═══════════════════════════════════════════════════════════════════

class _ExercisePickerSheet extends StatefulWidget {
  final List<Exercise> exercises;
  final _R r;

  const _ExercisePickerSheet({required this.exercises, required this.r});

  @override
  State<_ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<_ExercisePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    final filtered = widget.exercises
        .where((e) =>
    _query.isEmpty ||
        e.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Column(
      children: [
        _SheetHandle(width: r.s(38), topMargin: r.s(12)),
        Padding(
          padding: EdgeInsets.fromLTRB(r.s(20), r.s(18), r.s(20), r.s(12)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _Diamond(size: 4, color: _Zal.gold),
                  SizedBox(width: r.s(7)),
                  Text(
                    'ВЫБОР УПРАЖНЕНИЯ',
                    style: GoogleFonts.inter(
                      color: _Zal.sage,
                      fontSize: r.fs(9),
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              SizedBox(height: r.s(3)),
              Text(
                'Упражнения',
                style: GoogleFonts.manrope(
                  fontSize: r.fs(22),
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                  color: _Zal.ink,
                ),
              ),
              SizedBox(height: r.s(3)),
              Text(
                '${filtered.length} в выборке',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: r.fs(10.5),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(12)),
          child: Container(
            decoration: _surface(radius: r.s(12), shadow: false),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              cursorColor: _Zal.sage,
              style: GoogleFonts.inter(
                fontSize: r.fs(15),
                fontWeight: FontWeight.w600,
                color: _Zal.ink,
              ),
              decoration: InputDecoration(
                hintText: 'Поиск…',
                hintStyle: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: r.fs(15),
                  fontWeight: FontWeight.w500,
                ),
                prefixIcon: Icon(Icons.search_rounded,
                    color: _Zal.sage, size: r.s(20)),
                filled: false,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: r.s(12),
                  vertical: r.s(12),
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
            child: Text(
              'Ничего не найдено',
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: r.fs(12),
              ),
            ),
          )
              : ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(24)),
            itemCount: filtered.length,
            itemBuilder: (ctx, i) {
              final ex = filtered[i];
              final accent = ex.muscleGroups.isNotEmpty
                  ? ex.muscleGroups.first.color
                  : _Zal.peach;

              return Padding(
                padding: EdgeInsets.only(bottom: r.s(8)),
                child: Material(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(r.s(14)),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context, ex);
                    },
                    borderRadius: BorderRadius.circular(r.s(14)),
                    child: Container(
                      padding: EdgeInsets.all(r.s(12)),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(r.s(14)),
                        border: Border.all(color: _Zal.line),
                      ),
                      child: Row(
                        children: [
                          _ExerciseThumb(
                            exercise: ex,
                            fallbackEmoji: ex.exerciseType.emoji,
                            size: r.s(44),
                            radius: r.s(10),
                            accent: accent,
                          ),
                          SizedBox(width: r.s(12)),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ex.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.manrope(
                                    fontSize: r.fs(14),
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                    color: _Zal.ink,
                                  ),
                                ),
                                if (ex.muscleGroups.isNotEmpty) ...[
                                  SizedBox(height: r.s(3)),
                                  Text(
                                    ex.muscleGroups
                                        .map((m) => m.displayName)
                                        .join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: r.fs(11),
                                      fontWeight: FontWeight.w500,
                                      color: _Zal.muted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: _Zal.muted, size: r.s(20)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════

class _ProgressTrack extends StatelessWidget {
  final double value;
  final Color color, trackColor;
  final double height;
  final bool reduceMotion;

  const _ProgressTrack({
    required this.value,
    required this.color,
    required this.trackColor,
    this.height = 6,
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
          builder: (context, constraints) => Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: trackColor)),
              AnimatedContainer(
                duration: Duration(milliseconds: reduceMotion ? 0 : 750),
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
          ),
        ),
      ),
    );
  }
}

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

// ═══════════════════════════════════════════════════════════════════
//  PAINTERS — пунктир как в ленте дня
// ═══════════════════════════════════════════════════════════════════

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
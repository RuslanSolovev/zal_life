// features/fitness/database/ui/screens/fitness_targets_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана целей сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки с фото-обложками,
//   глянцевые прогресс-бары, тёмные листы создания и настроек.
// 🆕 v18: ПЛАНЫ ДОСТИЖЕНИЯ —
//   — бейдж «в графике / отстаём / опережаем» + темп на карточке цели
//   — селектор темпа при создании («+2 кг/нед» или «от дедлайна»)
//     с guardrails-проверкой реалистичности
//   — пункт «План темпа» в меню долгого тапа
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:ui' show FontFeature;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/fitness_plan.dart'; // 🆕 v18
import '../../../providers/fitness_provider.dart';
import '../widgets/fitness_plan_widgets.dart';
import 'fitness_target_details_screen.dart';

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

  Widget _fallback() => Text(fallbackEmoji,
      style: TextStyle(fontSize: size * 0.45, height: 1));

  @override
  Widget build(BuildContext context) {
    final hasImage =
        exercise?.imageUrl != null && exercise!.imageUrl!.isNotEmpty;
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
              accent.withOpacity(0.22),
              accent.withOpacity(0.08)
            ]),
        color: hasImage ? _Zal.forest2 : null,
        borderRadius: BorderRadius.circular(radius),
        border: hasImage ? Border.all(color: _Zal.line, width: 1) : null,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: hasImage
          ? _AppImage(
          path: exercise!.imageUrl,
          fit: BoxFit.cover,
          fallback: _fallback())
          : _fallback(),
    );
  }
}

class _ExerciseCover extends StatelessWidget {
  final Exercise? exercise;
  final String fallbackEmoji;
  final Color accent;
  final WidgetBuilder contentBuilder;
  const _ExerciseCover({
    this.exercise,
    required this.fallbackEmoji,
    required this.accent,
    required this.contentBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final url = exercise?.imageUrl;
    final hasImage = url != null && url.isNotEmpty;
    final fallback = Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent,
              accent.withOpacity(0.55),
              _Zal.forest.withOpacity(0.8)
            ],
            stops: const [0.0, 0.6, 1.0]),
      ),
      child: Stack(
        children: [
          Positioned(
              right: -30,
              bottom: -30,
              child: Text(fallbackEmoji,
                  style: TextStyle(
                      fontSize: 140,
                      color: Colors.white.withOpacity(0.10),
                      height: 1))),
          Positioned(
              left: -40,
              top: -40,
              child: Container(
                  width: 160,
                  height: 160,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        Color(0x29FFFFFF),
                        Color(0x00FFFFFF)
                      ])))),
        ],
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        hasImage
            ? _AppImage(path: url!, fit: BoxFit.cover, fallback: fallback)
            : fallback,
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withOpacity(0.40),
                  Colors.black.withOpacity(0.85)
                ],
                stops: const [0.0, 0.35, 0.70, 1.0]),
          ),
        ),
        contentBuilder(context),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════
class FitnessTargetsScreen extends StatefulWidget {
  final bool isDark;
  const FitnessTargetsScreen({super.key, this.isDark = true});
  @override
  State<FitnessTargetsScreen> createState() => _FitnessTargetsScreenState();
}

class _FitnessTargetsScreenState extends State<FitnessTargetsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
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
    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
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
            title: Text('Цели',
                style: GoogleFonts.manrope(
                    fontSize: r.fs(16),
                    fontWeight: FontWeight.w800,
                    color: _Zal.ink,
                    letterSpacing: -0.3)),
            centerTitle: true,
            actions: [
              Padding(
                padding: EdgeInsets.only(right: r.s(16)),
                child: GestureDetector(
                  onTap: () => _showCreateTargetSheet(context, provider, r),
                  child: Container(
                    width: r.s(36),
                    height: r.s(36),
                    decoration: BoxDecoration(
                      color: _Zal.lime,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: _Zal.lime.withOpacity(0.35),
                            blurRadius: 12)
                      ],
                    ),
                    child: Icon(Icons.add_rounded,
                        color: _Zal.forest, size: r.s(20)),
                  ),
                ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding:
              EdgeInsets.fromLTRB(r.s(20), r.s(8), r.s(20), r.s(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                          width: 14,
                          height: 2,
                          decoration: BoxDecoration(
                              color: _Zal.limeDark,
                              borderRadius: BorderRadius.circular(2))),
                      SizedBox(width: r.s(8)),
                      Text('МОИ ЦЕЛИ',
                          style: GoogleFonts.inter(
                              color: _Zal.limeDark,
                              fontSize: r.fs(9),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4)),
                    ],
                  ),
                  SizedBox(height: r.s(4)),
                  Text('Цели',
                      style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: r.fs(28),
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7)),
                  SizedBox(height: r.s(2)),
                  Text(
                      '${provider.targets.length} ${_plural(provider.targets.length, "цель", "цели", "целей")}',
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: r.fs(13))),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding:
              EdgeInsets.fromLTRB(r.s(16), r.s(4), r.s(16), r.s(12)),
              child: Container(
                padding: EdgeInsets.all(r.s(3)),
                decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(r.s(14)),
                    border: Border.all(color: _Zal.line)),
                child: TabBar(
                  controller: _tabController,
                  labelColor: _Zal.forest,
                  unselectedLabelColor: _Zal.muted,
                  indicator: BoxDecoration(
                      color: _Zal.lime,
                      borderRadius: BorderRadius.circular(r.s(11))),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelStyle: GoogleFonts.inter(
                      fontSize: r.fs(11),
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6),
                  unselectedLabelStyle: GoogleFonts.inter(
                      fontSize: r.fs(11),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3),
                  tabs: [
                    Tab(text: 'АКТИВНЫЕ ${active.length}'),
                    Tab(text: 'ГОТОВО ${completed.length}'),
                    Tab(text: 'АРХИВ ${other.length}')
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
    );
  }

  Widget _buildTargetsList(
      _R r, List<FitnessTarget> targets, FitnessProvider provider,
      {required String emptyMessage, required String emptyHint}) {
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
      padding: EdgeInsets.all(r.s(40)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: r.s(96),
            height: r.s(96),
            decoration: BoxDecoration(
                color: _Zal.lime.withOpacity(0.12),
                shape: BoxShape.circle),
            child: Icon(Icons.flag_rounded,
                size: r.s(42), color: _Zal.limeDark),
          ),
          SizedBox(height: r.s(20)),
          Text('ЦЕЛИ',
              style: GoogleFonts.inter(
                  fontSize: r.fs(10),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.2,
                  color: _Zal.limeDark)),
          SizedBox(height: r.s(4)),
          Text(title,
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(
                  fontSize: r.fs(20),
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: _Zal.ink)),
          SizedBox(height: r.s(8)),
          Text(hint,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: r.fs(13), height: 1.4, color: _Zal.muted)),
        ],
      ),
    );
  }

  // 🆕 v18: карточка цели + бейдж статуса плана + темп
  Widget _buildTargetCard(
      _R r, FitnessTarget target, FitnessProvider provider) {
    final progress = target.progressPercent;
    final isCompleted = target.status == FitnessTargetStatus.completed;
    final isPaused = target.status == FitnessTargetStatus.paused;
    final exercise = _resolveExercise(provider, target.exerciseId);
    final accent = isCompleted ? _Zal.limeDark : target.accentColor;
    final coverAccent = isPaused ? _Zal.muted : accent;
    return GestureDetector(
      onTap: () {
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                    value: provider,
                    child: FitnessTargetDetailsScreen(
                        target: target, isDark: true))));
      },
      onLongPress: () {
        HapticFeedback.mediumImpact();
        _showTargetOptions(context, target, provider, r);
      },
      child: Container(
        margin: EdgeInsets.only(bottom: r.s(12)),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(20)),
          border: Border.all(color: _Zal.line, width: 1),
        ),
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
                contentBuilder: (context) => Padding(
                  padding: EdgeInsets.all(r.s(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: r.s(9), vertical: r.s(5)),
                            decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.45),
                                borderRadius:
                                BorderRadius.circular(r.s(8)),
                                border: Border.all(
                                    color:
                                    Colors.white.withOpacity(0.15))),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(target.type.emoji,
                                    style: TextStyle(
                                        fontSize: r.fs(10))),
                                SizedBox(width: r.s(4)),
                                Text(
                                    target.type.displayName
                                        .toUpperCase(),
                                    style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontSize: r.fs(8),
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.0,
                                        height: 1)),
                              ],
                            ),
                          ),
                          const Spacer(),
                          if (isCompleted)
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: r.s(9), vertical: r.s(5)),
                              decoration: BoxDecoration(
                                  color: _Zal.limeDark,
                                  borderRadius:
                                  BorderRadius.circular(r.s(8))),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.emoji_events_rounded,
                                        color: _Zal.forest, size: 11),
                                    const SizedBox(width: 4),
                                    Text('ГОТОВО',
                                        style: TextStyle(
                                            color: _Zal.forest,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.0,
                                            height: 1)),
                                  ]),
                            )
                          else if (target.deadline != null)
                            _buildDeadlineChipOnCover(r, target),
                        ],
                      ),
                      const Spacer(),
                      Text(target.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                              color: Colors.white,
                              fontSize: r.fs(20),
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                              height: 1.15)),
                      if (target.description.isNotEmpty) ...[
                        SizedBox(height: r.s(4)),
                        Text(target.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.85),
                                fontSize: r.fs(11),
                                fontWeight: FontWeight.w500)),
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
                        child: Text(target.formattedCurrent,
                            style: GoogleFonts.manrope(
                                fontSize: r.fs(30),
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.2,
                                height: 1,
                                color: isCompleted
                                    ? _Zal.limeDark
                                    : isPaused
                                    ? _Zal.muted
                                    : target.accentColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      SizedBox(width: r.s(4)),
                      Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(target.unit,
                              style: GoogleFonts.inter(
                                  fontSize: r.fs(12),
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.3,
                                  color: _Zal.muted))),
                      const Spacer(),
                      Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text('ИЗ ${target.formattedTarget}',
                              style: GoogleFonts.inter(
                                  fontSize: r.fs(10),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0,
                                  color: _Zal.muted,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ]))),
                    ],
                  ),
                  SizedBox(height: r.s(12)),
                  _ProgressTrack(
                    value: progress,
                    color: isCompleted
                        ? _Zal.limeDark
                        : (isPaused ? _Zal.muted : target.accentColor),
                    trackColor: _Zal.line,
                    height: r.s(6),
                  ),
                  SizedBox(height: r.s(8)),
                  Row(
                    children: [
                      Text('${(progress * 100).toInt()}% ВЫПОЛНЕНО',
                          style: GoogleFonts.inter(
                              fontSize: r.fs(10),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.0,
                              color: isCompleted
                                  ? _Zal.limeDark
                                  : _Zal.muted,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                      const Spacer(),
                      Text('ОСТАЛОСЬ ${target.formattedRemaining}',
                          style: GoogleFonts.inter(
                              fontSize: r.fs(10),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: _Zal.muted,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                    ],
                  ),
                  // 🆕 v18: статус плана + темп
                  if (target.hasPlan) ...[
                    SizedBox(height: r.s(11)),
                    Row(children: [
                      PlanStatusBadge(target: target),
                      const Spacer(),
                      Text(
                          '${target.isAscending ? '+' : '−'}${FitnessPlan.f(target.planPace ?? 0)} ${target.unit}/${target.planPeriod.short}',
                          style: GoogleFonts.inter(
                              fontSize: r.fs(10),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: _Zal.muted,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                    ]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeadlineChipOnCover(_R r, FitnessTarget target) {
    final days = target.daysUntilDeadline ?? 0;
    final isOverdue = target.isOverdue;
    return Container(
      padding:
      EdgeInsets.symmetric(horizontal: r.s(9), vertical: r.s(5)),
      decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.45),
          borderRadius: BorderRadius.circular(r.s(9)),
          border: Border.all(
              color: Colors.white.withOpacity(0.20), width: 0.6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
              isOverdue
                  ? Icons.warning_rounded
                  : Icons.schedule_rounded,
              size: r.s(11),
              color: isOverdue
                  ? _Zal.rose
                  : Colors.white.withOpacity(0.9)),
          SizedBox(width: r.s(4)),
          Text(isOverdue ? 'ПРОСРОЧЕНО' : '$days ДН.',
              style: GoogleFonts.inter(
                  fontSize: r.fs(10),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  height: 1,
                  color: isOverdue ? _Zal.rose : Colors.white,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ],
      ),
    );
  }

  void _showCreateTargetSheet(
      BuildContext context, FitnessProvider provider, _R r) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.92,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (ctx, scrollController) => Container(
          decoration: BoxDecoration(
              color: _Zal.canvas,
              borderRadius:
              BorderRadius.vertical(top: Radius.circular(r.s(28)))),
          child: _TargetBuilderSheet(provider: provider, r: r),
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
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding:
        EdgeInsets.fromLTRB(r.s(20), r.s(12), r.s(20), r.s(24)),
        decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(r.s(28)))),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Container(
                      width: r.s(36),
                      height: r.s(5),
                      decoration: BoxDecoration(
                          color: _Zal.line,
                          borderRadius:
                          BorderRadius.circular(r.s(3))))),
              SizedBox(height: r.s(20)),
              Row(
                children: [
                  _ExerciseThumb(
                      exercise: exercise,
                      fallbackEmoji: target.type.emoji,
                      size: r.s(48),
                      radius: r.s(12),
                      accent: target.accentColor),
                  SizedBox(width: r.s(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(target.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(
                                fontSize: r.fs(17),
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                height: 1.1,
                                color: _Zal.ink)),
                        SizedBox(height: r.s(3)),
                        Text(
                            '${target.formattedCurrent} / ${target.formattedTarget} ${target.unit}',
                            style: GoogleFonts.inter(
                                fontSize: r.fs(12),
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.2,
                                color: target.accentColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: r.s(20)),
              _buildMenuItem(r,
                  icon: Icons.analytics_rounded,
                  iconColor: target.accentColor,
                  iconBg: target.accentColor.withOpacity(0.14),
                  title: 'Открыть детали',
                  subtitle: 'График, история, прогноз', onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => ChangeNotifierProvider.value(
                                value: provider,
                                child: FitnessTargetDetailsScreen(
                                    target: target, isDark: true))));
                  }),
              // 🆕 v18: план темпа прямо из списка
              if (!isCompleted)
                _buildMenuItem(r,
                    icon: Icons.route_rounded,
                    iconColor: _Zal.lime,
                    iconBg: _Zal.lime.withOpacity(0.14),
                    title: target.hasPlan
                        ? 'Изменить план темпа'
                        : 'Задать план темпа',
                    subtitle: target.hasPlan
                        ? '${target.isAscending ? '+' : '−'}${FitnessPlan.f(target.planPace ?? 0)} ${target.unit}/${target.planPeriod.short} · ${target.planMode == TargetPlanMode.deadline ? "от дедлайна" : "свой темп"}'
                        : 'Как достигать: темп, график, статус',
                    onTap: () {
                      Navigator.pop(ctx);
                      showTargetPlanSheet(context, provider, target);
                    }),
              if (isActive)
                _buildMenuItem(r,
                    icon: Icons.emoji_events_rounded,
                    iconColor: _Zal.limeDark,
                    iconBg: _Zal.lime.withOpacity(0.14),
                    title: 'Отметить достигнутой', onTap: () {
                      Navigator.pop(ctx);
                      provider.completeTarget(target.id);
                    }),
              if (isActive)
                _buildMenuItem(r,
                    icon: Icons.pause_circle_outline_rounded,
                    iconColor: _Zal.peach,
                    iconBg: _Zal.peachSoft,
                    title: 'Приостановить', onTap: () {
                      Navigator.pop(ctx);
                      provider.pauseTarget(target.id);
                    }),
              if (isPaused)
                _buildMenuItem(r,
                    icon: Icons.play_circle_outline_rounded,
                    iconColor: _Zal.limeDark,
                    iconBg: _Zal.lime.withOpacity(0.14),
                    title: 'Возобновить', onTap: () {
                      Navigator.pop(ctx);
                      provider.resumeTarget(target.id);
                    }),
              if (!isCompleted)
                _buildMenuItem(r,
                    icon: Icons.delete_outline_rounded,
                    iconColor: _Zal.rose,
                    iconBg: _Zal.roseSoft,
                    title: 'Удалить',
                    destructive: true, onTap: () {
                      Navigator.pop(ctx);
                      _confirmDeleteTarget(context, target, provider, r);
                    }),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteTarget(BuildContext context, FitnessTarget target,
      FitnessProvider provider, _R r) {
    showDialog(
      context: context,
      builder: (ctx) => _IosDialog(
          r: r,
          title: 'Удалить цель?',
          message: '«${target.name}» будет удалена',
          onDestructive: () {
            HapticFeedback.mediumImpact();
            Navigator.pop(ctx, true);
            provider.deleteTarget(target.id);
          }),
    );
  }

  Widget _buildMenuItem(_R r,
      {required IconData icon,
        required Color iconColor,
        required Color iconBg,
        required String title,
        String? subtitle,
        bool destructive = false,
        required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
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
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(r.s(14)),
              border: Border.all(color: _Zal.line)),
          child: Row(
            children: [
              Container(
                  width: r.s(40),
                  height: r.s(40),
                  decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(r.s(10))),
                  child: Icon(icon, color: iconColor, size: r.s(19))),
              SizedBox(width: r.s(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.inter(
                            fontSize: r.fs(14),
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color:
                            destructive ? _Zal.rose : _Zal.ink)),
                    if (subtitle != null) ...[
                      SizedBox(height: r.s(2)),
                      Text(subtitle,
                          style: GoogleFonts.inter(
                              fontSize: r.fs(11),
                              fontWeight: FontWeight.w500,
                              color: _Zal.muted))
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
      insetPadding: EdgeInsets.symmetric(horizontal: r.s(60)),
      child: Container(
        decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(r.s(14)),
            border: Border.all(color: _Zal.line)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
                padding: EdgeInsets.all(r.s(20)),
                child: Column(children: [
                  Text(title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                          fontSize: r.fs(17),
                          fontWeight: FontWeight.w800,
                          color: _Zal.ink)),
                  SizedBox(height: r.s(6)),
                  Text(message,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                          fontSize: r.fs(13),
                          color: _Zal.muted,
                          height: 1.4))
                ])),
            Container(height: 0.5, color: _Zal.line),
            Row(
              children: [
                Expanded(
                    child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                            padding:
                            EdgeInsets.symmetric(vertical: r.s(14)),
                            alignment: Alignment.center,
                            child: Text(cancelLabel,
                                style: GoogleFonts.inter(
                                    fontSize: r.fs(15),
                                    fontWeight: FontWeight.w600,
                                    color: _Zal.muted))))),
                Container(width: 0.5, height: 50, color: _Zal.line),
                Expanded(
                    child: GestureDetector(
                        onTap: onDestructive,
                        child: Container(
                            padding:
                            EdgeInsets.symmetric(vertical: r.s(14)),
                            alignment: Alignment.center,
                            child: Text(destructiveLabel,
                                style: GoogleFonts.inter(
                                    fontSize: r.fs(15),
                                    fontWeight: FontWeight.w800,
                                    color: _Zal.rose))))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetBuilderSheet extends StatefulWidget {
  final FitnessProvider provider;
  final _R r;
  const _TargetBuilderSheet({required this.provider, required this.r});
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
  PlanConfig? _planConfig; // 🆕 v18: конфиг плана темпа из селектора

  static const _colors = [
    _Zal.peach,
    _Zal.limeDark,
    _Zal.sage,
    _Zal.rose,
    _Zal.yellow,
    _Zal.blue
  ];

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
    return Column(
      children: [
        Container(
            width: r.s(36),
            height: r.s(5),
            margin: EdgeInsets.only(top: r.s(12)),
            decoration: BoxDecoration(
                color: _Zal.line,
                borderRadius: BorderRadius.circular(r.s(3)))),
        Padding(
          padding: EdgeInsets.fromLTRB(r.s(20), r.s(20), r.s(20), 0),
          child: Row(
            children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('НОВАЯ ЦЕЛЬ',
                            style: GoogleFonts.inter(
                                color: _Zal.limeDark,
                                fontSize: r.fs(9),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4)),
                        SizedBox(height: r.s(2)),
                        Text('Создать',
                            style: GoogleFonts.manrope(
                                fontSize: r.fs(26),
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.9,
                                height: 1.1,
                                color: _Zal.ink))
                      ])),
              GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                      width: r.s(36),
                      height: r.s(36),
                      decoration: BoxDecoration(
                          color: _Zal.paper,
                          shape: BoxShape.circle,
                          border: Border.all(color: _Zal.line)),
                      child: Icon(Icons.close_rounded,
                          color: _Zal.ink, size: r.s(20)))),
            ],
          ),
        ),
        SizedBox(height: r.s(20)),
        Expanded(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding:
            EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(32)),
            children: [
              if (templates.isNotEmpty) ...[
                _buildSectionLabel(r, 'ШАБЛОНЫ'),
                SizedBox(height: r.s(10)),
                SizedBox(
                    height: r.s(168),
                    child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: templates.length,
                        separatorBuilder: (_, __) =>
                            SizedBox(width: r.s(10)),
                        itemBuilder: (ctx, i) =>
                            _buildTemplateChip(r, templates[i]))),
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
                          if (!type.requiresExercise) {
                            _selectedExercise = null;
                          }
                          if (!type.requiresMeasurement) {
                            _measurement = null;
                          }
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: EdgeInsets.symmetric(
                            horizontal: r.s(12), vertical: r.s(8)),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _selectedColor.withOpacity(0.14)
                              : _Zal.paper,
                          borderRadius:
                          BorderRadius.circular(r.s(10)),
                          border: Border.all(
                              color: isSelected
                                  ? _selectedColor
                                  : _Zal.line,
                              width: 1.2),
                        ),
                        child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(type.emoji,
                                  style: TextStyle(
                                      fontSize: r.fs(13))),
                              SizedBox(width: r.s(4)),
                              Text(type.displayName,
                                  style: GoogleFonts.inter(
                                      fontSize: r.fs(11),
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.1,
                                      color: isSelected
                                          ? _selectedColor
                                          : _Zal.ink))
                            ]),
                      ),
                    );
                  }).toList()),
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
                    decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius:
                        BorderRadius.circular(r.s(12)),
                        border: Border.all(
                            color: _Zal.line, width: 1)),
                    child: Row(
                      children: [
                        _ExerciseThumb(
                            exercise: _selectedExercise,
                            fallbackEmoji:
                            _defaultExerciseEmoji(_type),
                            size: r.s(36),
                            radius: r.s(10),
                            accent: _selectedColor),
                        SizedBox(width: r.s(10)),
                        Expanded(
                            child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      _selectedExercise?.name ??
                                          'Выбрать упражнение',
                                      style: GoogleFonts.inter(
                                          fontSize: r.fs(14),
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                          color:
                                          _selectedExercise != null
                                              ? _Zal.ink
                                              : _Zal.muted)),
                                  if (_selectedExercise != null)
                                    Text(
                                        _selectedExercise!.muscleGroups
                                            .map((m) => m.displayName)
                                            .join(' • '),
                                        style: GoogleFonts.inter(
                                            fontSize: r.fs(10),
                                            fontWeight: FontWeight.w500,
                                            color: _Zal.muted))
                                ])),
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
                    children: [
                      ('chest', 'Грудь'),
                      ('waist', 'Талия'),
                      ('hips', 'Бёдра'),
                      ('biceps', 'Бицепс'),
                      ('thigh', 'Бедро'),
                      ('calf', 'Икра'),
                      ('neck', 'Шея'),
                      ('forearm', 'Предплечье')
                    ].map((m) {
                      final isSelected = _measurement == m.$1;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _measurement = m.$1);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: EdgeInsets.symmetric(
                              horizontal: r.s(12), vertical: r.s(8)),
                          decoration: BoxDecoration(
                              color: isSelected
                                  ? _selectedColor.withOpacity(0.14)
                                  : _Zal.paper,
                              borderRadius:
                              BorderRadius.circular(r.s(10)),
                              border: Border.all(
                                  color: isSelected
                                      ? _selectedColor
                                      : _Zal.line,
                                  width: 1.2)),
                          child: Text(m.$2,
                              style: GoogleFonts.inter(
                                  fontSize: r.fs(12),
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.1,
                                  color: isSelected
                                      ? _selectedColor
                                      : _Zal.ink)),
                        ),
                      );
                    }).toList()),
              ],
              SizedBox(height: r.s(20)),
              _buildSectionLabel(r, 'ЦЕЛЕВОЕ ЗНАЧЕНИЕ'),
              SizedBox(height: r.s(10)),
              Row(children: [
                Expanded(
                    child: _buildValueField(r,
                        controller: _valueController,
                        suffix: _type.defaultUnit)),
                if (showRepsField) ...[
                  SizedBox(width: r.s(10)),
                  SizedBox(
                      width: r.s(100),
                      child: _buildValueField(r,
                          controller: _repsController,
                          suffix: 'повт',
                          hint: '10'))
                ]
              ]),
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
                                  vertical: r.s(12)),
                              decoration: BoxDecoration(
                                  color: _Zal.paper,
                                  borderRadius:
                                  BorderRadius.circular(r.s(12)),
                                  border: Border.all(
                                      color: _Zal.line, width: 1)),
                              child: Row(children: [
                                Icon(Icons.calendar_today_rounded,
                                    size: r.s(16), color: _Zal.muted),
                                SizedBox(width: r.s(10)),
                                Text(
                                    _deadline != null
                                        ? '${_deadline!.day.toString().padLeft(2, '0')}.${_deadline!.month.toString().padLeft(2, '0')}.${_deadline!.year}'
                                        : 'Опционально',
                                    style: GoogleFonts.inter(
                                        fontSize: r.fs(14),
                                        fontWeight: FontWeight.w600,
                                        color: _deadline != null
                                            ? _Zal.ink
                                            : _Zal.muted,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ]))
                              ])))),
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
                                borderRadius:
                                BorderRadius.circular(r.s(10))),
                            child: const Icon(Icons.close_rounded,
                                color: _Zal.rose, size: 18))),
                  ],
                ],
              ),
              SizedBox(height: r.s(20)),
              // 🆕 v18: ПЛАН ТЕМПА — как достигать цели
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
                        duration: const Duration(milliseconds: 180),
                        width: r.s(40),
                        height: r.s(40),
                        decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                color: _Zal.ink, width: 2.5)
                                : null,
                            boxShadow: [
                              BoxShadow(
                                  color: c.withOpacity(
                                      isSelected ? 0.5 : 0.25),
                                  blurRadius: 8)
                            ]),
                        child: isSelected
                            ? Icon(Icons.check_rounded,
                            color: Colors.white, size: r.s(20))
                            : null,
                      ),
                    );
                  }).toList()),
              SizedBox(height: r.s(32)),
              SizedBox(
                width: double.infinity,
                height: r.s(56),
                child: FilledButton(
                  onPressed: () => _createTarget(provider, r),
                  style: FilledButton.styleFrom(
                      backgroundColor: _Zal.lime,
                      foregroundColor: _Zal.forest,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                          BorderRadius.circular(r.s(14)))),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.flag_rounded, size: r.s(22)),
                        SizedBox(width: r.s(8)),
                        Text('СОЗДАТЬ ЦЕЛЬ',
                            style: GoogleFonts.inter(
                                fontSize: r.fs(14),
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2))
                      ]),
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
          ExerciseType.yoga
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
        child: Text(text,
            style: GoogleFonts.inter(
                fontSize: r.fs(9),
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: _Zal.muted)));
  }

  Widget _buildField(_R r,
      {required TextEditingController controller,
        required String label,
        required String hint,
        int maxLines = 1}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildSectionLabel(r, label),
      SizedBox(height: r.s(6)),
      TextField(
          controller: controller,
          maxLines: maxLines,
          cursorColor: _Zal.limeDark,
          style: GoogleFonts.inter(
              fontSize: r.fs(15),
              fontWeight: FontWeight.w600,
              color: _Zal.ink),
          decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: r.fs(14),
                  fontWeight: FontWeight.w500),
              filled: true,
              fillColor: _Zal.paper,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(r.s(12)),
                  borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(r.s(12)),
                  borderSide:
                  BorderSide(color: _Zal.line, width: 1)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(r.s(12)),
                  borderSide: BorderSide(
                      color: _Zal.limeDark, width: 1.5)),
              contentPadding: EdgeInsets.symmetric(
                  horizontal: r.s(12), vertical: r.s(12)))),
    ]);
  }

  Widget _buildValueField(_R r,
      {required TextEditingController controller,
        required String suffix,
        String? hint}) {
    return TextField(
      controller: controller,
      keyboardType:
      const TextInputType.numberWithOptions(decimal: true),
      cursorColor: _Zal.limeDark,
      style: GoogleFonts.manrope(
          fontSize: r.fs(22),
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
          color: _Zal.ink,
          fontFeatures: const [FontFeature.tabularFigures()]),
      decoration: InputDecoration(
          hintText: hint ?? '0',
          hintStyle: GoogleFonts.manrope(
              color: _Zal.muted,
              fontSize: r.fs(22),
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8),
          suffixText: suffix,
          suffixStyle: GoogleFonts.inter(
              fontSize: r.fs(12),
              fontWeight: FontWeight.w600,
              color: _Zal.muted),
          filled: true,
          fillColor: _Zal.paper,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(12)),
              borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(12)),
              borderSide:
              BorderSide(color: _Zal.line, width: 1)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.s(12)),
              borderSide:
              BorderSide(color: _Zal.limeDark, width: 1.5)),
          contentPadding: EdgeInsets.symmetric(
              horizontal: r.s(12), vertical: r.s(16))),
    );
  }

  Widget _buildTemplateChip(_R r, FitnessTarget t) {
    Exercise? exercise;
    if (t.exerciseId != null && t.exerciseId!.isNotEmpty) {
      try {
        exercise = widget.provider.exercises
            .firstWhere((e) => e.id == t.exerciseId);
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
            border: Border.all(color: _Zal.line)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: r.s(168),
          child: _ExerciseCover(
            exercise: exercise,
            fallbackEmoji: t.type.emoji,
            accent: t.accentColor,
            contentBuilder: (context) => Padding(
              padding: EdgeInsets.all(r.s(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: r.s(7), vertical: r.s(4)),
                      decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.45),
                          borderRadius:
                          BorderRadius.circular(r.s(6))),
                      child: Text(t.type.displayName.toUpperCase(),
                          style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: r.fs(8),
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.8,
                              height: 1))),
                  const Spacer(),
                  Text(t.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(
                          fontSize: r.fs(13),
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          height: 1.2,
                          color: Colors.white)),
                  SizedBox(height: r.s(4)),
                  Text('${t.formattedTarget} ${t.unit}',
                      style: GoogleFonts.inter(
                          fontSize: r.fs(11),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                          color: Colors.white.withOpacity(0.85),
                          fontFeatures: const [
                            FontFeature.tabularFigures()
                          ])),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _nearestPowerColor(Color original) {
    if (original == _Zal.peach || original == const Color(0xFFC79475)) {
      return _Zal.peach;
    }
    if (original == _Zal.sage || original == const Color(0xFF8CAB93)) {
      return _Zal.sage;
    }
    if (original == _Zal.rose || original == const Color(0xFFBB8F9D)) {
      return _Zal.rose;
    }
    if (original == _Zal.yellow || original == const Color(0xFFE7D9B8)) {
      return _Zal.yellow;
    }
    return _Zal.limeDark;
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
      builder: (ctx) => Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(
                  top: Radius.circular(r.s(28)))),
          child: _ExercisePickerSheet(
              exercises:
              filtered.isEmpty ? widget.provider.exercises : filtered,
              r: r)),
    );
    if (result != null) setState(() => _selectedExercise = result);
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
        context: context,
        initialDate: _deadline ?? DateTime.now().add(const Duration(days: 30)),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
        builder: (c, child) => Theme(
          data: Theme.of(c).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _Zal.lime,
              onPrimary: _Zal.forest,
              surface: _Zal.paper,
              onSurface: _Zal.ink,
            ),
            dialogTheme:
            const DialogThemeData(backgroundColor: _Zal.paper),
          ),
          child: child!,
        ));
    if (date != null) setState(() => _deadline = date);
  }

  // 🆕 v18: создание цели + плана темпа одним сценарием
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

    // 🆕 v18: точка А берётся из селектора плана (текущий результат),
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
      deadline: (cfg != null && cfg.enabled ? cfg.deadline : null) ??
          _deadline,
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
            ? 'Цель создана · план ${FitnessPlan.f(cfg.pace)} ${_type.defaultUnit}/${cfg.period.short}'
            : 'Цель «$name» создана',
        _Zal.limeDark);
  }

  void _snack(_R r, String text, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(
          children: [
            Icon(color == _Zal.rose ? Icons.warning_amber_rounded : Icons.check_circle_rounded, color: color, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w700))),
          ],
        ),
        backgroundColor: _Zal.forest2,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.s(12)))));
  }
}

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
        Container(
            width: r.s(36),
            height: r.s(5),
            margin: EdgeInsets.only(top: r.s(12)),
            decoration: BoxDecoration(
                color: _Zal.line,
                borderRadius: BorderRadius.circular(r.s(3)))),
        Padding(
            padding: EdgeInsets.fromLTRB(
                r.s(20), r.s(20), r.s(20), r.s(12)),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ВЫБОР УПРАЖНЕНИЯ',
                      style: GoogleFonts.inter(
                          color: _Zal.limeDark,
                          fontSize: r.fs(9),
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4)),
                  SizedBox(height: r.s(2)),
                  Text('Упражнения',
                      style: GoogleFonts.manrope(
                          fontSize: r.fs(22),
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.7,
                          color: _Zal.ink))
                ])),
        Padding(
            padding:
            EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(12)),
            child: Container(
                decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(r.s(12)),
                    border: Border.all(color: _Zal.line, width: 1)),
                child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    cursorColor: _Zal.limeDark,
                    style: GoogleFonts.inter(
                        fontSize: r.fs(15),
                        fontWeight: FontWeight.w600,
                        color: _Zal.ink),
                    decoration: InputDecoration(
                        hintText: 'Поиск…',
                        hintStyle: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: r.fs(15),
                            fontWeight: FontWeight.w500),
                        prefixIcon: Icon(Icons.search_rounded,
                            color: _Zal.muted, size: r.s(20)),
                        filled: false,
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: r.s(12),
                            vertical: r.s(12)))))),
        Expanded(
            child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                    r.s(20), 0, r.s(20), r.s(24)),
                itemCount: filtered.length,
                itemBuilder: (ctx, i) {
                  final ex = filtered[i];
                  final accent = ex.muscleGroups.isNotEmpty
                      ? ex.muscleGroups.first.color
                      : _Zal.peach;
                  return Material(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(r.s(14)),
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.pop(context, ex);
                      },
                      borderRadius: BorderRadius.circular(r.s(14)),
                      child: Container(
                        margin: EdgeInsets.only(bottom: r.s(8)),
                        padding: EdgeInsets.all(r.s(12)),
                        decoration: BoxDecoration(
                            color: _Zal.paper,
                            borderRadius:
                            BorderRadius.circular(r.s(14)),
                            border: Border.all(
                                color: _Zal.line, width: 1)),
                        child: Row(
                          children: [
                            _ExerciseThumb(
                                exercise: ex,
                                fallbackEmoji:
                                ex.exerciseType.emoji,
                                size: r.s(44),
                                radius: r.s(10),
                                accent: accent),
                            SizedBox(width: r.s(12)),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(ex.name,
                                          style: GoogleFonts.manrope(
                                              fontSize: r.fs(14),
                                              fontWeight:
                                              FontWeight.w800,
                                              letterSpacing: -0.2,
                                              color: _Zal.ink),
                                          maxLines: 1,
                                          overflow:
                                          TextOverflow.ellipsis),
                                      if (ex.muscleGroups.isNotEmpty) ...[
                                        SizedBox(height: r.s(3)),
                                        Text(
                                            ex.muscleGroups
                                                .map((m) => m.displayName)
                                                .join(' • '),
                                            style: GoogleFonts.inter(
                                                fontSize: r.fs(11),
                                                fontWeight:
                                                FontWeight.w500,
                                                color: _Zal.muted),
                                            maxLines: 1,
                                            overflow:
                                            TextOverflow.ellipsis)
                                      ]
                                    ])),
                            Icon(Icons.chevron_right_rounded,
                                color: _Zal.muted, size: r.s(20)),
                          ],
                        ),
                      ),
                    ),
                  );
                })),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  SHARED WIDGETS — эталон
// ═══════════════════════════════════════════════════════════════════
class _ProgressTrack extends StatelessWidget {
  final double value;
  final Color color, trackColor;
  final double height;
  const _ProgressTrack({
    required this.value,
    required this.color,
    required this.trackColor,
    this.height = 6,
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
                duration: const Duration(milliseconds: 750),
                curve: Curves.easeOutCubic,
                width: constraints.maxWidth * progress,
                decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99)),
              ),
              if (progress > 0.025)
                Positioned(
                  left: (constraints.maxWidth * progress -
                      height * 0.72)
                      .clamp(0.0, constraints.maxWidth)
                      .toDouble(),
                  top: height * 0.16,
                  child: Container(
                      width: height * 0.68,
                      height: height * 0.68,
                      decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle)),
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
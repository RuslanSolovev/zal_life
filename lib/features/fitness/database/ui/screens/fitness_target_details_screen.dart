// features/fitness/database/ui/screens/fitness_target_details_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана деталей цели сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки с фото-обложками,
//   editorial-заголовки, тёмные листы и диалоги.
// ═══════════════════════════════════════════════════════════════════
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

class _R {
  final double scale;
  _R(BuildContext context)
      : scale =
  (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2);
  double s(double v) => v * scale;
  double fs(double v) => v * scale;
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

// ═══════════════════════════════════════════════════════════════════
//  MAIN SCREEN
// ═══════════════════════════════════════════════════════════════════
class FitnessTargetDetailsScreen extends StatefulWidget {
  final FitnessTarget target;
  final bool isDark;
  const FitnessTargetDetailsScreen(
      {super.key, required this.target, this.isDark = true});

  @override
  State<FitnessTargetDetailsScreen> createState() =>
      _FitnessTargetDetailsScreenState();
}

class _FitnessTargetDetailsScreenState
    extends State<FitnessTargetDetailsScreen> {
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

  String _formatDate(DateTime date) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final r = _R(context);

    final target = provider.targets.firstWhere(
            (t) => t.id == widget.target.id,
        orElse: () => widget.target);
    final entries = provider.getTargetEntries(target.id);
    final forecast = provider.calculateForecast(target);
    final exercise = _resolveExercise(provider, target.exerciseId);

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
                onTap: () => Navigator.pop(context),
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
            title: Text(target.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                    fontSize: r.fs(16),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: _Zal.ink)),
            centerTitle: true,
            actions: [
              Padding(
                padding: EdgeInsets.only(right: r.s(16)),
                child: PopupMenuButton<String>(
                  icon: Container(
                    width: r.s(36),
                    height: r.s(36),
                    decoration: BoxDecoration(
                        color: _Zal.paper,
                        shape: BoxShape.circle,
                        border: Border.all(color: _Zal.line)),
                    child: Icon(Icons.more_horiz_rounded,
                        color: _Zal.ink, size: r.s(20)),
                  ),
                  color: _Zal.paper,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.s(14)),
                      side: const BorderSide(color: _Zal.line)),
                  onSelected: (value) =>
                      _handleMenuAction(value, target, provider),
                  itemBuilder: (ctx) => [
                    if (target.status == FitnessTargetStatus.active)
                      _buildMenuItem(Icons.edit_rounded, _Zal.limeDark,
                          'Изменить значение', 'edit_value'),
                    if (target.status == FitnessTargetStatus.active)
                      _buildMenuItem(Icons.emoji_events_rounded, _Zal.lime,
                          'Отметить достигнутой', 'complete'),
                    if (target.status == FitnessTargetStatus.active)
                      _buildMenuItem(Icons.pause_circle_outline_rounded,
                          _Zal.peach, 'Приостановить', 'pause'),
                    if (target.status == FitnessTargetStatus.paused)
                      _buildMenuItem(Icons.play_circle_outline_rounded,
                          _Zal.lime, 'Возобновить', 'resume'),
                    _buildMenuItem(Icons.delete_outline_rounded, _Zal.rose,
                        'Удалить', 'delete',
                        destructive: true),
                  ],
                ),
              ),
            ],
          ),

          // ═══ HERO CARD ═══
          SliverToBoxAdapter(
              child: _buildHeroCard(r, target, exercise)),
          SliverToBoxAdapter(
              child: _buildForecastCard(r, target, forecast)),

          if (entries.isNotEmpty)
            SliverToBoxAdapter(
                child: _buildChartCard(r, target, entries)),

          SliverToBoxAdapter(
            child: Padding(
              padding:
              EdgeInsets.fromLTRB(r.s(20), r.s(24), r.s(20), r.s(12)),
              child: Row(
                children: [
                  Container(
                      width: 3,
                      height: 24,
                      decoration: BoxDecoration(
                          color: _Zal.peach,
                          borderRadius: BorderRadius.circular(4))),
                  SizedBox(width: r.s(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ИСТОРИЯ',
                            style: GoogleFonts.inter(
                                color: _Zal.peach,
                                fontSize: r.fs(9),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4)),
                        const SizedBox(height: 2),
                        Text('Записи прогресса',
                            style: GoogleFonts.manrope(
                                color: _Zal.ink,
                                fontSize: r.fs(18),
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4)),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: r.s(10), vertical: r.s(4)),
                    decoration: BoxDecoration(
                        color: _Zal.paper,
                        borderRadius: BorderRadius.circular(r.s(20)),
                        border: Border.all(color: _Zal.line)),
                    child: Text('${entries.length}',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: r.fs(11),
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ),
                ],
              ),
            ),
          ),

          if (entries.isEmpty)
            SliverToBoxAdapter(child: _buildEmptyHistory(r))
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final entry = entries[index];
                  final prev = index < entries.length - 1
                      ? entries[index + 1]
                      : null;
                  return Padding(
                      padding:
                      EdgeInsets.symmetric(horizontal: r.s(20)),
                      child: _buildEntryCard(r, entry, prev, target));
                },
                childCount: entries.length,
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
      floatingActionButton: target.status == FitnessTargetStatus.active
          ? Padding(
        padding: EdgeInsets.only(bottom: r.s(8)),
        child: Container(
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: _Zal.lime.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6))
              ]),
          child: FloatingActionButton.extended(
            backgroundColor: _Zal.lime,
            foregroundColor: _Zal.forest,
            elevation: 0,
            onPressed: () =>
                _showAddEntrySheet(context, target, provider, r),
            icon: Icon(Icons.add_rounded, size: r.s(20)),
            label: Text('ЗАПИСАТЬ',
                style: GoogleFonts.inter(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    fontSize: r.fs(12))),
          ),
        ),
      )
          : null,
    );
  }

  PopupMenuItem<String> _buildMenuItem(
      IconData icon, Color color, String label, String value,
      {bool destructive = false}) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 16)),
          const SizedBox(width: 10),
          Text(label,
              style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: destructive ? _Zal.rose : _Zal.ink)),
        ],
      ),
    );
  }

  void _handleMenuAction(
      String action, FitnessTarget target, FitnessProvider provider) async {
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

  void _confirmDeleteTarget(
      FitnessTarget target, FitnessProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) => _IosDialog(
          title: 'Удалить цель?',
          message: '«${target.name}» и вся история будут удалены',
          onDestructive: () async {
            HapticFeedback.mediumImpact();
            await provider.deleteTarget(target.id);
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) Navigator.pop(context);
          }),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HERO CARD
  // ═════════════════════════════════════════════════════════
  Widget _buildHeroCard(
      _R r, FitnessTarget target, Exercise? exercise) {
    final progress = target.progressPercent;
    final improvement = target.lastImprovement;
    final bool isImprovement =
    target.isAscending ? improvement > 0 : improvement < 0;
    final hasImage =
        exercise?.imageUrl != null && exercise!.imageUrl!.isNotEmpty;

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), r.s(4), r.s(20), r.s(20)),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(r.s(24)),
        border: Border.all(color: _Zal.line, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: r.s(220),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImage)
                  _AppImage(
                      path: exercise!.imageUrl,
                      fit: BoxFit.cover,
                      fallback: _heroFallback(
                          target.accentColor, target.type.emoji))
                else
                  _heroFallback(
                      target.accentColor, target.type.emoji),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.15),
                          Colors.black.withOpacity(0.85),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(r.s(20)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: r.s(10), vertical: r.s(6)),
                            decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.4),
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
                                        fontSize: r.fs(11))),
                                SizedBox(width: r.s(5)),
                                Text(
                                    target.type.displayName
                                        .toUpperCase(),
                                    style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontSize: r.fs(9),
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.0,
                                        height: 1)),
                              ],
                            ),
                          ),
                          const Spacer(),
                          if (target.deadline != null)
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: r.s(8), vertical: r.s(5)),
                              decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.4),
                                  borderRadius:
                                  BorderRadius.circular(r.s(8)),
                                  border: Border.all(
                                      color: Colors.white
                                          .withOpacity(0.15))),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.calendar_today_rounded,
                                      color: target.isOverdue
                                          ? _Zal.rose
                                          : Colors.white.withOpacity(0.9),
                                      size: r.s(11)),
                                  SizedBox(width: r.s(4)),
                                  Text(_formatDeadline(target.deadline!),
                                      style: GoogleFonts.inter(
                                          color: target.isOverdue
                                              ? _Zal.rose
                                              : Colors.white,
                                          fontSize: r.fs(11),
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                          height: 1,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ])),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      Text(target.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                              color: Colors.white,
                              fontSize: r.fs(26),
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.0,
                              height: 1.1)),
                      SizedBox(height: r.s(6)),
                      Text(
                          target.isAscending
                              ? 'из ${target.formattedTarget} ${target.unit}'
                              : 'до ${target.formattedTarget} ${target.unit}',
                          style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: r.fs(13),
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(r.s(20)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(target.formattedCurrent,
                            style: GoogleFonts.manrope(
                                color: _Zal.ink,
                                fontSize: r.fs(42),
                                fontWeight: FontWeight.w800,
                                height: 1,
                                letterSpacing: -2.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                      ),
                    ),
                    SizedBox(width: r.s(8)),
                    Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(target.unit,
                            style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: r.fs(15),
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3))),
                    const Spacer(),
                    if (improvement != 0 && target.entries.length >= 2)
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: r.s(10), vertical: r.s(6)),
                        decoration: BoxDecoration(
                            color: (isImprovement
                                ? _Zal.lime.withOpacity(0.15)
                                : _Zal.roseSoft),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(
                                color: (isImprovement
                                    ? _Zal.lime
                                    : _Zal.rose)
                                    .withOpacity(0.3))),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                                isImprovement
                                    ? Icons.trending_up_rounded
                                    : Icons.trending_down_rounded,
                                color: isImprovement
                                    ? _Zal.limeDark
                                    : _Zal.rose,
                                size: r.s(14)),
                            SizedBox(width: r.s(4)),
                            Text(
                                '${improvement > 0 ? '+' : ''}${improvement.toStringAsFixed(1)}',
                                style: GoogleFonts.inter(
                                    color: isImprovement
                                        ? _Zal.limeDark
                                        : _Zal.rose,
                                    fontSize: r.fs(13),
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    height: 1,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ])),
                          ],
                        ),
                      ),
                  ],
                ),
                SizedBox(height: r.s(16)),
                _ProgressTrack(
                  value: progress,
                  color: target.accentColor,
                  trackColor: _Zal.line,
                  height: r.s(6),
                ),
                SizedBox(height: r.s(10)),
                Row(
                  children: [
                    Text('${(progress * 100).toInt()}% ВЫПОЛНЕНО',
                        style: GoogleFonts.inter(
                            color: target.accentColor,
                            fontSize: r.fs(10),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                    const Spacer(),
                    Text('ОСТАЛОСЬ ${target.formattedRemaining}',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: r.fs(10),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
                if (target.startValue > 0 &&
                    target.startValue != target.currentValue) ...[
                  SizedBox(height: r.s(14)),
                  Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: r.s(14), vertical: r.s(10)),
                    decoration: BoxDecoration(
                        color: _Zal.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _Zal.line)),
                    child: Row(
                      children: [
                        Icon(Icons.flag_outlined,
                            size: r.s(12), color: _Zal.muted),
                        SizedBox(width: r.s(6)),
                        Text('СТАРТ',
                            style: GoogleFonts.inter(
                                fontSize: r.fs(9),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                color: _Zal.muted)),
                        SizedBox(width: r.s(6)),
                        Text(_fmt(target.startValue),
                            style: GoogleFonts.inter(
                                fontSize: r.fs(12),
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: _Zal.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                        const Spacer(),
                        Text('ЦЕЛЬ',
                            style: GoogleFonts.inter(
                                fontSize: r.fs(9),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                color: _Zal.muted)),
                        SizedBox(width: r.s(6)),
                        Text(_fmt(target.targetValue),
                            style: GoogleFonts.inter(
                                fontSize: r.fs(12),
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: target.accentColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroFallback(Color accent, String emoji) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accent.withOpacity(0.4),
              _Zal.forest,
              _Zal.canvas,
            ]),
      ),
      child: Stack(
        children: [
          Positioned(
              right: -30,
              bottom: -30,
              child: Text(emoji,
                  style: TextStyle(
                      fontSize: 140,
                      color: Colors.white.withOpacity(0.05),
                      height: 1))),
        ],
      ),
    );
  }

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  String _formatDeadline(DateTime date) {
    final days = date.difference(DateTime.now()).inDays;
    if (days < 0) return 'ПРОСРОЧЕНО';
    if (days == 0) return 'СЕГОДНЯ';
    if (days == 1) return 'ЗАВТРА';
    if (days <= 7) return '$days ДН.';
    return '${date.day}.${date.month.toString().padLeft(2, '0')}';
  }

  // ═════════════════════════════════════════════════════════
  //  FORECAST & CHART
  // ═════════════════════════════════════════════════════════
  Widget _buildForecastCard(
      _R r, FitnessTarget target, Map<String, dynamic> forecast) {
    final isRealistic = forecast['isRealistic'] as bool? ?? false;
    final days = forecast['days'] as int?;

    Color accent = _Zal.muted;
    IconData icon = Icons.analytics_outlined;
    String title = 'Прогноз недоступен';
    String subtitle = 'Недостаточно данных';

    if (isRealistic && days != null) {
      if (days <= 7) {
        accent = _Zal.limeDark;
        icon = Icons.bolt_rounded;
        title = 'Совсем скоро!';
        subtitle = 'Осталось $days ${_daysWord(days)}';
      } else if (days <= 30) {
        accent = _Zal.sage;
        icon = Icons.trending_up_rounded;
        title = 'Отличный темп';
        subtitle = 'Примерно через $days ${_daysWord(days)}';
      } else {
        accent = _Zal.peach;
        icon = Icons.schedule_rounded;
        title = 'Стабильный прогресс';
        subtitle = '~${(days / 30).ceil()} месяцев';
      }
    }

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(20)),
      padding: EdgeInsets.all(r.s(16)),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(20)),
          border: Border.all(color: _Zal.line, width: 1)),
      child: Row(
        children: [
          Container(
              width: r.s(48),
              height: r.s(48),
              decoration: BoxDecoration(
                  color: accent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(r.s(12)),
                  border:
                  Border.all(color: accent.withOpacity(0.25))),
              alignment: Alignment.center,
              child: Icon(icon, color: accent, size: r.s(22))),
          SizedBox(width: r.s(14)),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ПРОГНОЗ',
                        style: GoogleFonts.inter(
                            fontSize: r.fs(9),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                            color: _Zal.muted)),
                    SizedBox(height: r.s(3)),
                    Text(title,
                        style: GoogleFonts.manrope(
                            fontSize: r.fs(16),
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.1,
                            color: _Zal.ink)),
                    SizedBox(height: r.s(2)),
                    Text(subtitle,
                        style: GoogleFonts.inter(
                            fontSize: r.fs(12),
                            fontWeight: FontWeight.w500,
                            color: _Zal.muted))
                  ])),
        ],
      ),
    );
  }

  Widget _buildChartCard(
      _R r, FitnessTarget target, List<FitnessTargetEntry> entries) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final sorted = List<FitnessTargetEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date));
    final values = sorted.map((e) => e.value).toList();
    final maxVal = values.reduce(math.max);
    final minVal = values.reduce(math.min);
    final chartRange =
    (maxVal - minVal).abs() == 0 ? 1.0 : (maxVal - minVal).abs();

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(20)),
      padding: EdgeInsets.all(r.s(16)),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(20)),
          border: Border.all(color: _Zal.line, width: 1)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
                width: r.s(32),
                height: r.s(32),
                decoration: BoxDecoration(
                    color: target.accentColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: target.accentColor.withOpacity(0.25))),
                alignment: Alignment.center,
                child: Icon(Icons.show_chart_rounded,
                    color: target.accentColor, size: r.s(17))),
            SizedBox(width: r.s(10)),
            Text('ДИНАМИКА',
                style: GoogleFonts.inter(
                    fontSize: r.fs(10),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: _Zal.ink))
          ]),
          SizedBox(height: r.s(16)),
          SizedBox(
              height: r.s(160),
              child: CustomPaint(
                  size: Size(double.infinity, r.s(160)),
                  painter: _TargetChartPainter(
                      points: sorted
                          .map((e) => (value: e.value, date: e.date))
                          .toList(),
                      targetValue: target.targetValue,
                      startValue: target.startValue,
                      accentColor: target.accentColor,
                      chartMin: minVal,
                      chartRange: chartRange,
                      gridColor: _Zal.line,
                      textColor: _Zal.muted))),
          SizedBox(height: r.s(14)),
          Container(height: 1, color: _Zal.line),
          SizedBox(height: r.s(14)),
          Row(children: [
            _buildChartStat(
                r, 'МИН', minVal.toStringAsFixed(1), _Zal.muted),
            _buildChartStat(r, 'МАКС', maxVal.toStringAsFixed(1),
                target.accentColor),
            _buildChartStat(r, 'ЦЕЛЬ',
                target.targetValue.toStringAsFixed(1), _Zal.limeDark)
          ]),
        ],
      ),
    );
  }

  Widget _buildChartStat(
      _R r, String label, String value, Color color) {
    return Expanded(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(value,
                  style: GoogleFonts.manrope(
                      fontSize: r.fs(17),
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1,
                      color: color,
                      fontFeatures: const [FontFeature.tabularFigures()])),
              SizedBox(height: r.s(4)),
              Text(label,
                  style: GoogleFonts.inter(
                      fontSize: r.fs(9),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: _Zal.muted))
            ]));
  }

  String _daysWord(int n) {
    if (n % 10 == 1 && n % 100 != 11) return 'день';
    if ([2, 3, 4].contains(n % 10) && ![12, 13, 14].contains(n % 100)) {
      return 'дня';
    }
    return 'дней';
  }

  // ═════════════════════════════════════════════════════════
  //  HISTORY LIST
  // ═════════════════════════════════════════════════════════
  Widget _buildEntryCard(_R r, FitnessTargetEntry entry,
      FitnessTargetEntry? prev, FitnessTarget target) {
    final diff = prev != null ? entry.value - prev.value : 0.0;
    final isImprovement = target.isAscending ? diff > 0 : diff < 0;
    final hasChange = diff != 0 && prev != null;

    return Container(
      margin: EdgeInsets.only(bottom: r.s(10)),
      padding: EdgeInsets.all(r.s(14)),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(16)),
          border: Border.all(color: _Zal.line, width: 1)),
      child: Row(
        children: [
          Container(
              width: r.s(48),
              height: r.s(48),
              decoration: BoxDecoration(
                  color: target.accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(r.s(12)),
                  border: Border.all(
                      color: target.accentColor.withOpacity(0.25))),
              alignment: Alignment.center,
              child: Text(_fmt(entry.value),
                  style: GoogleFonts.manrope(
                      color: target.accentColor,
                      fontSize: r.fs(16),
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1,
                      fontFeatures: const [
                        FontFeature.tabularFigures()
                      ]))),
          SizedBox(width: r.s(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                        child: Text(_formatDate(entry.date),
                            style: GoogleFonts.inter(
                                fontSize: r.fs(13),
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.2,
                                color: _Zal.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ]))),
                    if (hasChange)
                      Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: r.s(6), vertical: r.s(3)),
                          decoration: BoxDecoration(
                              color: (isImprovement
                                  ? _Zal.lime.withOpacity(0.12)
                                  : _Zal.roseSoft),
                              borderRadius: BorderRadius.circular(7),
                              border: Border.all(
                                  color: (isImprovement
                                      ? _Zal.lime
                                      : _Zal.rose)
                                      .withOpacity(0.3))),
                          child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                    isImprovement
                                        ? Icons.arrow_upward_rounded
                                        : Icons.arrow_downward_rounded,
                                    size: r.s(11),
                                    color: isImprovement
                                        ? _Zal.limeDark
                                        : _Zal.rose),
                                SizedBox(width: r.s(3)),
                                Text(
                                    '${diff > 0 ? '+' : ''}${diff.toStringAsFixed(1)}',
                                    style: GoogleFonts.inter(
                                        fontSize: r.fs(11),
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.2,
                                        height: 1,
                                        color: isImprovement
                                            ? _Zal.limeDark
                                            : _Zal.rose,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ]))
                              ])),
                  ],
                ),
                if (entry.note != null && entry.note!.isNotEmpty) ...[
                  SizedBox(height: r.s(5)),
                  Text(entry.note!,
                      style: GoogleFonts.inter(
                          fontSize: r.fs(12),
                          fontWeight: FontWeight.w500,
                          color: _Zal.muted,
                          height: 1.3),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis)
                ],
              ],
            ),
          ),
          SizedBox(width: r.s(8)),
          GestureDetector(
              onTap: () => _confirmDeleteEntry(entry, target),
              child: Container(
                  width: r.s(32),
                  height: r.s(32),
                  decoration: BoxDecoration(
                      color: _Zal.roseSoft,
                      shape: BoxShape.circle,
                      border:
                      Border.all(color: _Zal.rose.withOpacity(0.2))),
                  alignment: Alignment.center,
                  child: Icon(Icons.delete_outline_rounded,
                      color: _Zal.rose, size: r.s(16)))),
        ],
      ),
    );
  }

  Widget _buildEmptyHistory(_R r) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: r.s(20)),
      padding: EdgeInsets.all(r.s(24)),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(r.s(20)),
          border: Border.all(color: _Zal.line, width: 1)),
      child: Column(children: [
        Container(
            width: r.s(72),
            height: r.s(72),
            decoration: BoxDecoration(
                color: _Zal.peachSoft,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.peach.withOpacity(0.2))),
            alignment: Alignment.center,
            child: Icon(Icons.history_rounded,
                size: r.s(30), color: _Zal.peach)),
        SizedBox(height: r.s(16)),
        Text('ИСТОРИЯ',
            style: GoogleFonts.inter(
                fontSize: r.fs(10),
                fontWeight: FontWeight.w800,
                letterSpacing: 2.2,
                color: _Zal.peach)),
        SizedBox(height: r.s(4)),
        Text('Пока пусто',
            style: GoogleFonts.manrope(
                fontSize: r.fs(18),
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: _Zal.ink)),
        SizedBox(height: r.s(8)),
        Text('Добавьте первую запись, чтобы отслеживать прогресс',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
                fontSize: r.fs(12), height: 1.4, color: _Zal.muted))
      ]),
    );
  }

  Future<void> _confirmDeleteEntry(
      FitnessTargetEntry entry, FitnessTarget target) async {
    final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => _IosDialog(
            title: 'Удалить запись?',
            message: 'Запись за ${_formatDate(entry.date)} будет удалена',
            onDestructive: () {
              HapticFeedback.mediumImpact();
              Navigator.pop(ctx, true);
            }));
    if (confirm == true) {
      await context
          .read<FitnessProvider>()
          .removeTargetEntry(target.id, entry.date);
    }
  }

  // ═════════════════════════════════════════════════════════
  //  ADD ENTRY SHEET
  // ═════════════════════════════════════════════════════════
  void _showAddEntrySheet(BuildContext context, FitnessTarget target,
      FitnessProvider provider, _R r) {
    final controller =
    TextEditingController(text: target.currentValue.toStringAsFixed(1));
    final noteController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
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
                Row(children: [
                  Container(
                      width: r.s(42),
                      height: r.s(42),
                      decoration: BoxDecoration(
                          color: target.accentColor.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                              color:
                              target.accentColor.withOpacity(0.25))),
                      alignment: Alignment.center,
                      child: Text(target.type.emoji,
                          style: TextStyle(fontSize: r.fs(20)))),
                  SizedBox(width: r.s(12)),
                  Expanded(
                      child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            Text('НОВАЯ ЗАПИСЬ',
                                style: GoogleFonts.inter(
                                    color: _Zal.limeDark,
                                    fontSize: r.fs(9),
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4)),
                            SizedBox(height: r.s(2)),
                            Text(target.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                    fontSize: r.fs(18),
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                    color: _Zal.ink))
                          ]))
                ]),
                SizedBox(height: r.s(20)),
                Text('ТЕКУЩИЙ РЕЗУЛЬТАТ',
                    style: GoogleFonts.inter(
                        fontSize: r.fs(9),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: _Zal.muted)),
                SizedBox(height: r.s(6)),
                TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                        decimal: true),
                    autofocus: true,
                    cursorColor: _Zal.limeDark,
                    style: GoogleFonts.manrope(
                        fontSize: r.fs(32),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.2,
                        color: _Zal.ink,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ]),
                    decoration: InputDecoration(
                        hintText: '0.0',
                        hintStyle: GoogleFonts.manrope(
                            color: _Zal.muted,
                            fontSize: r.fs(32),
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.2),
                        suffixText: target.unit,
                        suffixStyle: GoogleFonts.inter(
                            fontSize: r.fs(14),
                            fontWeight: FontWeight.w600,
                            color: _Zal.muted),
                        filled: true,
                        fillColor: _Zal.paper,
                        border: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(r.s(12)),
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(r.s(12)),
                            borderSide:
                            const BorderSide(color: _Zal.line)),
                        focusedBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(r.s(12)),
                            borderSide: const BorderSide(
                                color: _Zal.limeDark, width: 1.5)),
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: r.s(12), vertical: r.s(16)))),
                SizedBox(height: r.s(16)),
                Text('ЗАМЕТКА',
                    style: GoogleFonts.inter(
                        fontSize: r.fs(9),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: _Zal.muted)),
                SizedBox(height: r.s(6)),
                TextField(
                    controller: noteController,
                    maxLines: 2,
                    cursorColor: _Zal.limeDark,
                    style: GoogleFonts.inter(
                        fontSize: r.fs(14),
                        fontWeight: FontWeight.w500,
                        color: _Zal.ink),
                    decoration: InputDecoration(
                        hintText: 'Опционально',
                        hintStyle: GoogleFonts.inter(
                            color: _Zal.muted, fontSize: r.fs(13)),
                        filled: true,
                        fillColor: _Zal.paper,
                        border: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(r.s(12)),
                            borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(r.s(12)),
                            borderSide:
                            const BorderSide(color: _Zal.line)),
                        focusedBorder: OutlineInputBorder(
                            borderRadius:
                            BorderRadius.circular(r.s(12)),
                            borderSide: const BorderSide(
                                color: _Zal.limeDark, width: 1.5)),
                        contentPadding: EdgeInsets.symmetric(
                            horizontal: r.s(12), vertical: r.s(12)))),
                SizedBox(height: r.s(24)),
                SizedBox(
                    width: double.infinity,
                    height: r.s(54),
                    child: FilledButton(
                        onPressed: () {
                          final value =
                          double.tryParse(controller.text);
                          if (value == null) return;
                          HapticFeedback.mediumImpact();
                          Navigator.pop(ctx);
                          provider.addTargetEntry(
                              target.id, value,
                              note: noteController.text.trim().isEmpty
                                  ? null
                                  : noteController.text.trim());
                        },
                        style: FilledButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            foregroundColor: _Zal.forest,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    r.s(14)))),
                        child: Text('СОХРАНИТЬ',
                            style: GoogleFonts.inter(
                                fontSize: r.fs(14),
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2)))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _editCurrentValue(BuildContext context, FitnessTarget target,
      FitnessProvider provider) {
    final controller =
    TextEditingController(text: target.currentValue.toStringAsFixed(1));
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(
              color: _Zal.canvas,
              borderRadius:
              BorderRadius.vertical(top: Radius.circular(28))),
          child: SafeArea(
              top: false,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                        child: Container(
                            width: 36,
                            height: 5,
                            decoration: BoxDecoration(
                                color: _Zal.line,
                                borderRadius:
                                BorderRadius.circular(3)))),
                    const SizedBox(height: 20),
                    Text('РУЧНАЯ КОРРЕКТИРОВКА',
                        style: GoogleFonts.inter(
                            color: _Zal.limeDark,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4)),
                    const SizedBox(height: 4),
                    Text('Текущее значение',
                        style: GoogleFonts.manrope(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.7,
                            color: _Zal.ink)),
                    const SizedBox(height: 20),
                    TextField(
                        controller: controller,
                        keyboardType:
                        const TextInputType.numberWithOptions(
                            decimal: true),
                        autofocus: true,
                        cursorColor: _Zal.limeDark,
                        style: GoogleFonts.manrope(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.2,
                            color: _Zal.ink,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ]),
                        decoration: InputDecoration(
                            hintText: '0.0',
                            hintStyle: GoogleFonts.manrope(
                                color: _Zal.muted,
                                fontSize: 32,
                                fontWeight: FontWeight.w800),
                            suffixText: target.unit,
                            suffixStyle: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 14,
                                fontWeight: FontWeight.w600),
                            filled: true,
                            fillColor: _Zal.paper,
                            border: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.circular(12),
                                borderSide: BorderSide.none),
                            enabledBorder: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: _Zal.line)),
                            focusedBorder: OutlineInputBorder(
                                borderRadius:
                                BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: _Zal.limeDark, width: 1.5)),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 16))),
                    const SizedBox(height: 24),
                    Row(children: [
                      Expanded(
                          child: SizedBox(
                              height: 52,
                              child: OutlinedButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  style: OutlinedButton.styleFrom(
                                      foregroundColor: _Zal.muted,
                                      side: const BorderSide(
                                          color: _Zal.line),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(
                                              14))),
                                  child: Text('Отмена',
                                      style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                          color: _Zal.muted))))),
                      const SizedBox(width: 10),
                      Expanded(
                          flex: 2,
                          child: SizedBox(
                              height: 52,
                              child: FilledButton(
                                  onPressed: () {
                                    final value = double.tryParse(
                                        controller.text) ??
                                        target.currentValue;
                                    HapticFeedback.mediumImpact();
                                    Navigator.pop(ctx);
                                    provider.addTargetEntry(target.id,
                                        value,
                                        note: 'Ручная корректировка');
                                  },
                                  style: FilledButton.styleFrom(
                                      backgroundColor: _Zal.lime,
                                      foregroundColor: _Zal.forest,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(
                                              14))),
                                  child: Text('СОХРАНИТЬ',
                                      style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1.0)))))
                    ])
                  ])),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  DIALOGS & PAINTERS
// ═══════════════════════════════════════════════════════════════════
class _IosDialog extends StatelessWidget {
  const _IosDialog({
    required this.title,
    required this.message,
    required this.onDestructive,
    this.cancelLabel = 'Отмена',
    this.destructiveLabel = 'Удалить',
  });
  final String title;
  final String message;
  final VoidCallback onDestructive;
  final String cancelLabel;
  final String destructiveLabel;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40),
      child: Container(
        decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _Zal.line)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  Text(title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: _Zal.ink)),
                  const SizedBox(height: 6),
                  Text(message,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                          fontSize: 13,
                          color: _Zal.muted,
                          height: 1.4))
                ])),
            Container(height: 1, color: _Zal.line),
            Row(
              children: [
                Expanded(
                    child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                            padding:
                            const EdgeInsets.symmetric(vertical: 14),
                            alignment: Alignment.center,
                            child: Text(cancelLabel,
                                style: GoogleFonts.inter(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: _Zal.muted))))),
                Container(width: 1, height: 50, color: _Zal.line),
                Expanded(
                    child: GestureDetector(
                        onTap: onDestructive,
                        child: Container(
                            padding:
                            const EdgeInsets.symmetric(vertical: 14),
                            alignment: Alignment.center,
                            child: Text(destructiveLabel,
                                style: GoogleFonts.inter(
                                    fontSize: 15,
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

class _TargetChartPainter extends CustomPainter {
  final List<({double value, DateTime date})> points;
  final double targetValue;
  final double startValue;
  final Color accentColor;
  final double chartMin;
  final double chartRange;
  final Color gridColor;
  final Color textColor;

  _TargetChartPainter({
    required this.points,
    required this.targetValue,
    required this.startValue,
    required this.accentColor,
    required this.chartMin,
    required this.chartRange,
    required this.gridColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final linePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fillPaint = Paint()
      ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accentColor.withOpacity(0.25),
            accentColor.withOpacity(0.0)
          ])
          .createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;
    final targetPaint = Paint()
      ..color = _Zal.limeDark.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    _drawDashedLine(canvas, size, targetValue, targetPaint);

    final coords = <Offset>[];
    for (int i = 0; i < points.length; i++) {
      final px = points.length == 1
          ? size.width / 2
          : (i / (points.length - 1)) * size.width;
      final normalized =
      ((points[i].value - chartMin) / chartRange).clamp(0.0, 1.0);
      final py = size.height - normalized * size.height;
      coords.add(Offset(px, py));
    }

    if (coords.isEmpty) return;
    final path = _smoothPath(coords);
    final fillPath = Path.from(path)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();
    canvas.drawPath(fillPath, fillPaint);
    if (coords.length > 1) canvas.drawPath(path, linePaint);
    for (final c in coords) {
      canvas.drawCircle(
          c,
          6,
          Paint()
            ..color = _Zal.paper
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      canvas.drawCircle(c, 4, Paint()..color = accentColor);
    }
  }

  Path _smoothPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length < 2) return path;
    for (int i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[i] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : pts[i + 1];
      final cp1x = p1.dx + (p2.dx - p0.dx) / 6;
      final cp1y = p1.dy + (p2.dy - p0.dy) / 6;
      final cp2x = p2.dx - (p3.dx - p1.dx) / 6;
      final cp2y = p2.dy - (p3.dy - p1.dy) / 6;
      path.cubicTo(cp1x, cp1y, cp2x, cp2y, p2.dx, p2.dy);
    }
    return path;
  }

  void _drawDashedLine(
      Canvas canvas, Size size, double value, Paint paint) {
    final y = size.height -
        ((value - chartMin) / chartRange).clamp(0.0, 1.0) * size.height;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
          Offset(x, y.clamp(0.0, size.height)),
          Offset((x + 6).clamp(0.0, size.width),
              y.clamp(0.0, size.height)),
          paint);
      x += 10;
    }
  }

  @override
  bool shouldRepaint(covariant _TargetChartPainter oldDelegate) => true;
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
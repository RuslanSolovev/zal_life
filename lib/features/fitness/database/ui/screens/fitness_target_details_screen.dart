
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

// ================================================================
// ZAL DESIGN SYSTEM
// ================================================================

class _Zal {
  static const canvas = Color(0xFF090C0B);
  static const paper = Color(0xFF141A17);
  static const paper2 = Color(0xFF1A221D);
  static const ink = Color(0xFFF2F5EF);
  static const muted = Color(0xFF89938D);
  static const subtle = Color(0xFF59645D);
  static const line = Color(0xFF27312B);
  static const forest = Color(0xFF17211A);
  static const lime = Color(0xFFD4FF83);
  static const limeDark = Color(0xFFB8E968);
  static const rose = Color(0xFFFF8F9B);
  static const roseSoft = Color(0xFF24191D);
  static const sage = Color(0xFF8CD9B4);
  static const peach = Color(0xFFFFB17A);
  static const peachSoft = Color(0xFF251D17);
  static const blue = Color(0xFF8EB8FF);
}

class _R {
  final double scale;

  _R(BuildContext context)
      : scale = (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2);

  double s(double value) => value * scale;
  double fs(double value) => value * scale;
}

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

    if (source == null || source.isEmpty) return placeholder;

    if (source.startsWith('assets/')) {
      return Image.asset(
        source,
        fit: fit,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (source.startsWith('http://') || source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return Image.file(
      File(source),
      fit: fit,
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
    this.isDark = true,
  });

  @override
  State<FitnessTargetDetailsScreen> createState() =>
      _FitnessTargetDetailsScreenState();
}

class _FitnessTargetDetailsScreenState
    extends State<FitnessTargetDetailsScreen> {
  Exercise? _resolveExercise(
      FitnessProvider provider,
      String? exerciseId,
      ) {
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

  String _formatShortDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}';
  }

  String _fmt(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  String _daysWord(int n) {
    if (n % 10 == 1 && n % 100 != 11) return 'день';

    if ([2, 3, 4].contains(n % 10) &&
        ![12, 13, 14].contains(n % 100)) {
      return 'дня';
    }

    return 'дней';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final r = _R(context);

    final target = provider.targets.firstWhere(
          (t) => t.id == widget.target.id,
      orElse: () => widget.target,
    );

    final entries = provider.getTargetEntries(target.id);
    final forecast = provider.calculateForecast(target);
    final exercise = _resolveExercise(provider, target.exerciseId);

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(r, target, provider),

          SliverToBoxAdapter(
            child: _buildHero(r, target, exercise),
          ),

          SliverToBoxAdapter(
            child: _buildQuickFacts(r, target, entries.length),
          ),

          SliverToBoxAdapter(
            child: _buildForecast(r, target, forecast),
          ),

          if (entries.isNotEmpty)
            SliverToBoxAdapter(
              child: _buildChart(r, target, entries),
            ),

          SliverToBoxAdapter(
            child: _buildHistoryHeader(r, entries.length),
          ),

          if (entries.isEmpty)
            SliverToBoxAdapter(
              child: _buildEmptyHistory(r),
            )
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

          SliverToBoxAdapter(
            child: SizedBox(height: r.s(120)),
          ),
        ],
      ),
      floatingActionButton:
      target.status == FitnessTargetStatus.active
          ? _buildAddButton(r, target, provider)
          : null,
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
      backgroundColor: _Zal.canvas.withOpacity(0.96),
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
          onTap: () => Navigator.pop(context),
        ),
      ),
      title: Text(
        'ЦЕЛЬ',
        style: GoogleFonts.inter(
          fontSize: r.fs(10),
          color: _Zal.muted,
          fontWeight: FontWeight.w800,
          letterSpacing: 2.2,
        ),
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
                border: Border.all(color: _Zal.line),
              ),
              child: Icon(
                Icons.more_horiz_rounded,
                color: _Zal.ink,
                size: r.s(21),
              ),
            ),
            color: _Zal.paper,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.s(16)),
              side: const BorderSide(color: _Zal.line),
            ),
            onSelected: (value) {
              _handleMenuAction(value, target, provider);
            },
            itemBuilder: (ctx) => [
              if (target.status == FitnessTargetStatus.active)
                _menuItem(
                  Icons.edit_rounded,
                  _Zal.lime,
                  'Изменить значение',
                  'edit_value',
                ),
              if (target.status == FitnessTargetStatus.active)
                _menuItem(
                  Icons.emoji_events_rounded,
                  _Zal.lime,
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
                  _Zal.lime,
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
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 12),
          Text(
            label,
            style: GoogleFonts.inter(
              color: destructive ? _Zal.rose : _Zal.ink,
              fontSize: 13,
              fontWeight: FontWeight.w600,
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

  Widget _buildHero(
      _R r,
      FitnessTarget target,
      Exercise? exercise,
      ) {
    final hasImage =
        exercise?.imageUrl != null && exercise!.imageUrl!.isNotEmpty;

    final progress = target.progressPercent.clamp(0.0, 1.0);
    final improvement = target.lastImprovement;

    final isImprovement =
    target.isAscending ? improvement > 0 : improvement < 0;

    final statusColor = _statusColor(target.status);

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), r.s(8), r.s(20), r.s(20)),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(r.s(28)),
        border: Border.all(color: _Zal.line),
      ),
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
                    fallback: _heroBackground(target),
                  )
                else
                  _heroBackground(target),

                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.12),
                        Colors.black.withOpacity(0.25),
                        Colors.black.withOpacity(0.88),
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
                      _GlassTag(
                        icon: null,
                        label: '${target.type.emoji}  '
                            '${target.type.displayName.toUpperCase()}',
                      ),
                      const Spacer(),
                      if (target.deadline != null)
                        _GlassTag(
                          icon: Icons.calendar_today_rounded,
                          label: _formatDeadline(target.deadline!),
                          color: target.isOverdue
                              ? _Zal.rose
                              : Colors.white,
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
                          Text(
                            _statusLabel(target.status).toUpperCase(),
                            style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: r.fs(9),
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6,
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
                          color: Colors.white,
                          fontSize: r.fs(27),
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.1,
                          height: 1.08,
                        ),
                      ),
                      if (target.description != null &&
                          target.description!.trim().isNotEmpty) ...[
                        SizedBox(height: r.s(7)),
                        Text(
                          target.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.7),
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
            padding: EdgeInsets.fromLTRB(
              r.s(20),
              r.s(22),
              r.s(20),
              r.s(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                              color: _Zal.muted,
                              fontSize: r.fs(9),
                              fontWeight: FontWeight.w800,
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
                                  child: Text(
                                    target.formattedCurrent,
                                    style: GoogleFonts.manrope(
                                      color: _Zal.ink,
                                      fontSize: r.fs(48),
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -2.8,
                                      height: 0.95,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: r.s(8)),
                              Padding(
                                padding: EdgeInsets.only(
                                  bottom: r.s(5),
                                ),
                                child: Text(
                                  target.unit,
                                  style: GoogleFonts.inter(
                                    color: _Zal.muted,
                                    fontSize: r.fs(14),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    if (improvement != 0 &&
                        target.entries.length >= 2)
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
                        color: target.accentColor,
                        fontSize: r.fs(18),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                        fontFeatures: const [
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    SizedBox(width: r.s(8)),
                    Text(
                      'ПУТЬ К ЦЕЛИ',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: r.fs(9),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'ОСТАЛОСЬ ${target.formattedRemaining}',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: r.fs(10),
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: r.s(11)),

                _ProgressTrack(
                  value: progress,
                  color: target.accentColor,
                  trackColor: _Zal.line,
                  height: r.s(9),
                ),

                SizedBox(height: r.s(18)),

                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        label: 'СТАРТ',
                        value: _fmt(target.startValue),
                        color: _Zal.muted,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: r.s(32),
                      color: _Zal.line,
                    ),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(left: r.s(18)),
                        child: _HeroMetric(
                          label: 'ЦЕЛЬ',
                          value: _fmt(target.targetValue),
                          color: target.accentColor,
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

  Widget _heroBackground(FitnessTarget target) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            target.accentColor.withOpacity(0.42),
            _Zal.forest,
            _Zal.canvas,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -24,
            top: -34,
            child: Text(
              target.type.emoji,
              style: TextStyle(
                fontSize: 170,
                color: Colors.white.withOpacity(0.055),
                height: 1,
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
                  color: target.accentColor.withOpacity(0.12),
                  width: 1,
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

  Color _statusColor(FitnessTargetStatus status) {
    switch (status) {
      case FitnessTargetStatus.active:
        return _Zal.lime;
      case FitnessTargetStatus.completed:
        return _Zal.sage;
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

  Widget _buildQuickFacts(
      _R r,
      FitnessTarget target,
      int entriesCount,
      ) {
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
              accent: target.accentColor,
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
  // FORECAST
  // ==============================================================

  Widget _buildForecast(
      _R r,
      FitnessTarget target,
      Map<String, dynamic> forecast,
      ) {
    final isRealistic = forecast['isRealistic'] as bool? ?? false;
    final days = forecast['days'] as int?;

    Color accent = _Zal.muted;
    IconData icon = Icons.query_stats_rounded;
    String title = 'Пока рано прогнозировать';
    String subtitle = 'Добавьте ещё несколько измерений';

    if (isRealistic && days != null) {
      if (days <= 7) {
        accent = _Zal.lime;
        icon = Icons.bolt_rounded;
        title = 'Цель уже близко';
        subtitle = 'Ориентировочно $days ${_daysWord(days)}';
      } else if (days <= 30) {
        accent = _Zal.sage;
        icon = Icons.trending_up_rounded;
        title = 'Хороший темп';
        subtitle = 'Примерно через $days ${_daysWord(days)}';
      } else {
        accent = _Zal.peach;
        icon = Icons.schedule_rounded;
        title = 'Долгосрочный прогресс';
        subtitle = 'Около ${(days / 30).ceil()} мес.';
      }
    }

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(28)),
      padding: EdgeInsets.all(r.s(17)),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(r.s(20)),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        children: [
          Container(
            width: r.s(48),
            height: r.s(48),
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(r.s(15)),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              color: accent,
              size: r.s(23),
            ),
          ),
          SizedBox(width: r.s(14)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ПРОГНОЗ ДОСТИЖЕНИЯ',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: r.fs(9),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
                SizedBox(height: r.s(5)),
                Text(
                  title,
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: r.fs(15),
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                SizedBox(height: r.s(2)),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: r.fs(11),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios_rounded,
            color: _Zal.subtle,
            size: r.s(13),
          ),
        ],
      ),
    );
  }

  String _targetDaysWord(int n) {
    if (n % 10 == 1 && n % 100 != 11) return 'день';

    if ([2, 3, 4].contains(n % 10) &&
        ![12, 13, 14].contains(n % 100)) {
      return 'дня';
    }

    return 'дней';
  }

  // ==============================================================
  // CHART
  // ==============================================================

  Widget _buildChart(
      _R r,
      FitnessTarget target,
      List<FitnessTargetEntry> entries,
      ) {
    if (entries.isEmpty) return const SizedBox.shrink();

    final sorted = List<FitnessTargetEntry>.from(entries)
      ..sort((a, b) => a.date.compareTo(b.date));

    final values = sorted.map((e) => e.value).toList();
    final maxValue = values.reduce(math.max);
    final minValue = values.reduce(math.min);
    final rawRange = (maxValue - minValue).abs();

    // Небольшой запас вокруг значений, чтобы линия не упиралась
    // в верхнюю и нижнюю границы графика.
    final chartMin = minValue - (rawRange == 0 ? 1 : rawRange * 0.16);
    final chartRange = rawRange == 0 ? 2.0 : rawRange * 1.32;

    return Container(
      margin: EdgeInsets.fromLTRB(r.s(20), 0, r.s(20), r.s(30)),
      padding: EdgeInsets.fromLTRB(
        r.s(18),
        r.s(18),
        r.s(18),
        r.s(16),
      ),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(r.s(24)),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'АНАЛИТИКА',
                      style: GoogleFonts.inter(
                        color: target.accentColor,
                        fontSize: r.fs(9),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.8,
                      ),
                    ),
                    SizedBox(height: r.s(4)),
                    Text(
                      'Динамика результата',
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: r.fs(18),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.s(10),
                  vertical: r.s(7),
                ),
                decoration: BoxDecoration(
                  color: _Zal.canvas,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _Zal.line),
                ),
                child: Text(
                  '${entries.length} ТОЧЕК',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: r.fs(9),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: r.s(22)),

          SizedBox(
            height: r.s(160),
            width: double.infinity,
            child: CustomPaint(
              painter: _TargetChartPainter(
                points: sorted
                    .map((e) => (value: e.value, date: e.date))
                    .toList(),
                targetValue: target.targetValue,
                accentColor: target.accentColor,
                chartMin: chartMin,
                chartRange: chartRange,
                gridColor: _Zal.line,
              ),
            ),
          ),

          SizedBox(height: r.s(13)),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatShortDate(sorted.first.date),
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: r.fs(10),
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              Text(
                _formatShortDate(sorted.last.date),
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: r.fs(10),
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),

          SizedBox(height: r.s(18)),
          Container(height: 1, color: _Zal.line),
          SizedBox(height: r.s(17)),

          Row(
            children: [
              Expanded(
                child: _ChartMetric(
                  label: 'МИНИМУМ',
                  value: _fmt(minValue),
                  color: _Zal.muted,
                ),
              ),
              Expanded(
                child: _ChartMetric(
                  label: 'МАКСИМУМ',
                  value: _fmt(maxValue),
                  color: target.accentColor,
                ),
              ),
              Expanded(
                child: _ChartMetric(
                  label: 'ОРИЕНТИР',
                  value: _fmt(target.targetValue),
                  color: _Zal.lime,
                ),
              ),
            ],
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
      padding: EdgeInsets.fromLTRB(
        r.s(20),
        r.s(2),
        r.s(20),
        r.s(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: r.s(4),
            height: r.s(35),
            decoration: BoxDecoration(
              color: _Zal.peach,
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
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.8,
                  ),
                ),
                SizedBox(height: r.s(3)),
                Text(
                  'Хронология прогресса',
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
          Text(
            count.toString().padLeft(2, '0'),
            style: GoogleFonts.manrope(
              color: _Zal.subtle,
              fontSize: r.fs(23),
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              fontFeatures: const [
                FontFeature.tabularFigures(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==============================================================
  // HISTORY ENTRY
  // ==============================================================

  Widget _buildHistoryEntry(
      _R r,
      FitnessTargetEntry entry,
      FitnessTargetEntry? previous,
      FitnessTarget target,
      int index,
      bool isLast,
      ) {
    final diff = previous != null
        ? entry.value - previous.value
        : 0.0;

    final hasChange = previous != null && diff != 0;

    final isImprovement =
    target.isAscending ? diff > 0 : diff < 0;

    final changeColor = isImprovement ? _Zal.lime : _Zal.rose;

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
                    color: index == 0
                        ? _Zal.peach
                        : _Zal.paper2,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: index == 0
                          ? _Zal.peach
                          : _Zal.line,
                      width: 2,
                    ),
                    boxShadow: index == 0
                        ? [
                      BoxShadow(
                        color: _Zal.peach.withOpacity(0.25),
                        blurRadius: 9,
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
                      color: _Zal.line,
                    ),
                  ),
              ],
            ),
          ),

          Expanded(
            child: Container(
              margin: EdgeInsets.only(bottom: r.s(10)),
              padding: EdgeInsets.all(r.s(14)),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(r.s(17)),
                border: Border.all(
                  color: index == 0
                      ? _Zal.peach.withOpacity(0.25)
                      : _Zal.line,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              _formatDate(entry.date),
                              style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: r.fs(12),
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (index == 0) ...[
                              SizedBox(width: r.s(7)),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: r.s(6),
                                  vertical: r.s(3),
                                ),
                                decoration: BoxDecoration(
                                  color: _Zal.peach.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(5),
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
                            Text(
                              _fmt(entry.value),
                              style: GoogleFonts.manrope(
                                color: _Zal.ink,
                                fontSize: r.fs(25),
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.1,
                                height: 1,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            SizedBox(width: r.s(6)),
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: r.s(3),
                              ),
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
                    color: _Zal.rose,
                    background: _Zal.roseSoft,
                    size: r.s(34),
                    onTap: () {
                      _confirmDeleteEntry(entry, target);
                    },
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
      padding: EdgeInsets.symmetric(
        horizontal: r.s(24),
        vertical: r.s(30),
      ),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(r.s(22)),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        children: [
          Container(
            width: r.s(62),
            height: r.s(62),
            decoration: BoxDecoration(
              color: _Zal.peachSoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.timeline_rounded,
              color: _Zal.peach,
              size: r.s(27),
            ),
          ),
          SizedBox(height: r.s(17)),
          Text(
            'ПЕРВАЯ ТОЧКА ОТСЧЁТА',
            style: GoogleFonts.inter(
              color: _Zal.peach,
              fontSize: r.fs(9),
              fontWeight: FontWeight.w800,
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
          SizedBox(height: r.s(7)),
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
              color: _Zal.lime.withOpacity(0.23),
              blurRadius: 20,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          heroTag: 'fitness_target_add_entry',
          backgroundColor: _Zal.lime,
          foregroundColor: _Zal.canvas,
          elevation: 0,
          onPressed: () {
            _showAddEntrySheet(context, target, provider, r);
          },
          icon: Icon(
            Icons.add_rounded,
            size: r.s(21),
          ),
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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

              if (value == null || !value.isFinite) return;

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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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

              if (value == null || !value.isFinite) return;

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

  void _confirmDeleteTarget(
      FitnessTarget target,
      FitnessProvider provider,
      ) {
    showDialog(
      context: context,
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
// ==============================================================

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
              _SheetIcon(
                emoji: emoji,
                color: accent,
              ),
              SizedBox(width: r.s(12)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'НОВОЕ ИЗМЕРЕНИЕ',
                      style: GoogleFonts.inter(
                        color: _Zal.lime,
                        fontSize: r.fs(9),
                        fontWeight: FontWeight.w800,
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

          SizedBox(height: r.s(26)),

          const _FieldLabel(label: 'ТЕКУЩИЙ РЕЗУЛЬТАТ'),
          SizedBox(height: r.s(8)),

          _ValueInput(
            controller: controller,
            unit: unit,
          ),

          SizedBox(height: r.s(19)),

          const _FieldLabel(label: 'ЗАМЕТКА'),
          SizedBox(height: r.s(8)),

          TextField(
            controller: noteController,
            maxLines: 2,
            cursorColor: _Zal.lime,
            style: GoogleFonts.inter(
              color: _Zal.ink,
              fontSize: r.fs(13),
              fontWeight: FontWeight.w500,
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
// ==============================================================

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
              color: _Zal.lime,
              fontSize: r.fs(9),
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
          SizedBox(height: r.s(6)),
          Text(
            'Изменить результат',
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: r.fs(22),
              fontWeight: FontWeight.w800,
              letterSpacing: -0.8,
            ),
          ),
          SizedBox(height: r.s(20)),
          _ValueInput(
            controller: controller,
            unit: unit,
          ),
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
                      side: const BorderSide(color: _Zal.line),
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
                child: _PrimarySheetButton(
                  label: 'СОХРАНИТЬ',
                  onPressed: onSave,
                ),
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
// ==============================================================

class _SheetSurface extends StatelessWidget {
  final Widget child;

  const _SheetSurface({required this.child});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.s(20),
        r.s(12),
        r.s(20),
        r.s(24),
      ),
      decoration: BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(r.s(29)),
        ),
        border: Border.all(color: _Zal.line),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: r.s(37),
              height: r.s(4),
              decoration: BoxDecoration(
                color: _Zal.line,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            SizedBox(height: r.s(23)),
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

  const _SheetIcon({
    required this.emoji,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Container(
      width: r.s(46),
      height: r.s(46),
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(r.s(14)),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      alignment: Alignment.center,
      child: Text(
        emoji,
        style: TextStyle(fontSize: r.fs(21)),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String label;

  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Text(
      label,
      style: GoogleFonts.inter(
        color: _Zal.muted,
        fontSize: r.fs(9),
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
      ),
    );
  }
}

class _ValueInput extends StatelessWidget {
  final TextEditingController controller;
  final String unit;

  const _ValueInput({
    required this.controller,
    required this.unit,
  });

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
      cursorColor: _Zal.lime,
      style: GoogleFonts.manrope(
        color: _Zal.ink,
        fontSize: r.fs(33),
        fontWeight: FontWeight.w800,
        letterSpacing: -1.3,
        fontFeatures: const [
          FontFeature.tabularFigures(),
        ],
      ),
      decoration: InputDecoration(
        hintText: '0.0',
        hintStyle: GoogleFonts.manrope(
          color: _Zal.subtle,
          fontSize: r.fs(33),
          fontWeight: FontWeight.w800,
        ),
        suffixText: unit,
        suffixStyle: GoogleFonts.inter(
          color: _Zal.muted,
          fontSize: r.fs(14),
          fontWeight: FontWeight.w600,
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
          borderSide: const BorderSide(
            color: _Zal.lime,
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

class _PrimarySheetButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _PrimarySheetButton({
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return SizedBox(
      width: double.infinity,
      height: r.s(53),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: _Zal.lime,
          foregroundColor: _Zal.canvas,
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
    hintStyle: GoogleFonts.inter(
      color: _Zal.subtle,
      fontSize: 12,
    ),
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
      borderSide: const BorderSide(
        color: _Zal.lime,
        width: 1.2,
      ),
    ),
  );
}

// ================================================================
// REUSABLE UI
// ==============================================================

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  final Color background;
  final double size;

  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.color = _Zal.ink,
    this.background = _Zal.paper,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background,
            shape: BoxShape.circle,
            border: Border.all(color: _Zal.line),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            color: color,
            size: r.s(18),
          ),
        ),
      ),
    );
  }
}

class _GlassTag extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color color;

  const _GlassTag({
    required this.icon,
    required this.label,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final r = _R(context);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.s(10),
        vertical: r.s(7),
      ),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.38),
        borderRadius: BorderRadius.circular(r.s(9)),
        border: Border.all(
          color: Colors.white.withOpacity(0.15),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: r.s(11)),
            SizedBox(width: r.s(5)),
          ],
          Text(
            label,
            style: GoogleFonts.inter(
              color: color,
              fontSize: r.fs(8),
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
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
            fontWeight: FontWeight.w800,
            letterSpacing: 1.3,
          ),
        ),
        SizedBox(height: r.s(5)),
        Text(
          value,
          style: GoogleFonts.manrope(
            color: color,
            fontSize: r.fs(17),
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            fontFeatures: const [
              FontFeature.tabularFigures(),
            ],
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
    final color = isImprovement ? _Zal.lime : _Zal.rose;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.s(10),
        vertical: r.s(8),
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(r.s(11)),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            value > 0
                ? Icons.trending_up_rounded
                : Icons.trending_down_rounded,
            color: color,
            size: r.s(15),
          ),
          SizedBox(width: r.s(5)),
          Text(
            '${value > 0 ? '+' : ''}${value.toStringAsFixed(1)}',
            style: GoogleFonts.inter(
              color: color,
              fontSize: r.fs(12),
              fontWeight: FontWeight.w800,
              fontFeatures: const [
                FontFeature.tabularFigures(),
              ],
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
      padding: EdgeInsets.symmetric(
        horizontal: r.s(10),
        vertical: r.s(12),
      ),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(r.s(15)),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: r.s(16)),
          SizedBox(height: r.s(10)),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: r.fs(7),
              fontWeight: FontWeight.w800,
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

class _ChartMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ChartMetric({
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
          value,
          style: GoogleFonts.manrope(
            color: color,
            fontSize: r.fs(17),
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            fontFeatures: const [
              FontFeature.tabularFigures(),
            ],
          ),
        ),
        SizedBox(height: r.s(4)),
        Text(
          label,
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: r.fs(8),
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
      ],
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
      padding: EdgeInsets.symmetric(
        horizontal: r.s(7),
        vertical: r.s(5),
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPositive
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            size: r.s(10),
            color: color,
          ),
          SizedBox(width: r.s(3)),
          Text(
            '${value > 0 ? '+' : ''}${value.toStringAsFixed(1)}',
            style: GoogleFonts.inter(
              color: color,
              fontSize: r.fs(10),
              fontWeight: FontWeight.w800,
              fontFeatures: const [
                FontFeature.tabularFigures(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ================================================================
// PROGRESS TRACK
// ==============================================================

class _ProgressTrack extends StatelessWidget {
  final double value;
  final Color color;
  final Color trackColor;
  final double height;

  const _ProgressTrack({
    required this.value,
    required this.color,
    required this.trackColor,
    this.height = 7,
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
                Positioned.fill(
                  child: ColoredBox(color: trackColor),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 850),
                  curve: Curves.easeOutCubic,
                  width: constraints.maxWidth * progress,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99),
                  ),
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
// ==============================================================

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
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 23, 22, 20),
              child: Column(
                children: [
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
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 1,
                  height: 49,
                  color: _Zal.line,
                ),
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
                            fontWeight: FontWeight.w800,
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
// CHART PAINTER
// ==============================================================

class _TargetChartPainter extends CustomPainter {
  final List<({double value, DateTime date})> points;
  final double targetValue;
  final Color accentColor;
  final double chartMin;
  final double chartRange;
  final Color gridColor;

  _TargetChartPainter({
    required this.points,
    required this.targetValue,
    required this.accentColor,
    required this.chartMin,
    required this.chartRange,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.width <= 0 || size.height <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor.withOpacity(0.75)
      ..strokeWidth = 1;

    // Горизонтальная сетка.
    for (int i = 0; i < 4; i++) {
      final y = size.height * i / 3;

      double x = 0;
      while (x < size.width) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 3, size.width), y),
          gridPaint,
        );
        x += 7;
      }
    }

    // Линия целевого значения.
    final targetY = size.height -
        ((targetValue - chartMin) / chartRange)
            .clamp(0.0, 1.0) *
            size.height;

    final targetPaint = Paint()
      ..color = _Zal.lime.withOpacity(0.6)
      ..strokeWidth = 1.3;

    double dashX = 0;
    while (dashX < size.width) {
      canvas.drawLine(
        Offset(dashX, targetY),
        Offset(math.min(dashX + 5, size.width), targetY),
        targetPaint,
      );
      dashX += 9;
    }

    // Точки измерений.
    final coords = <Offset>[];

    for (int i = 0; i < points.length; i++) {
      final x = points.length == 1
          ? size.width / 2
          : (i / (points.length - 1)) * size.width;

      final normalized = ((points[i].value - chartMin) / chartRange)
          .clamp(0.0, 1.0);

      final y = size.height - normalized * size.height;

      coords.add(Offset(x, y));
    }

    if (coords.isEmpty) return;

    final path = _smoothPath(coords);

    // Заливка под линией.
    final fillPath = Path.from(path)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          accentColor.withOpacity(0.24),
          accentColor.withOpacity(0.015),
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      )
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    // Основная линия.
    final linePaint = Paint()
      ..color = accentColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (coords.length > 1) {
      canvas.drawPath(path, linePaint);
    }

    // Точки.
    for (int i = 0; i < coords.length; i++) {
      final point = coords[i];

      canvas.drawCircle(
        point,
        i == coords.length - 1 ? 7 : 5,
        Paint()..color = _Zal.paper,
      );

      canvas.drawCircle(
        point,
        i == coords.length - 1 ? 5 : 3,
        Paint()..color = accentColor,
      );

      if (i == coords.length - 1) {
        canvas.drawCircle(
          point,
          9,
          Paint()
            ..color = accentColor.withOpacity(0.17)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
    }
  }

  Path _smoothPath(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);

    if (points.length < 2) return path;

    for (int i = 0; i < points.length - 1; i++) {
      final p0 = i == 0 ? points[i] : points[i - 1];
      final p1 = points[i];
      final p2 = points[i + 1];
      final p3 = i + 2 < points.length
          ? points[i + 2]
          : points[i + 1];

      final cp1x = p1.dx + (p2.dx - p0.dx) / 6;
      final cp1y = p1.dy + (p2.dy - p0.dy) / 6;
      final cp2x = p2.dx - (p3.dx - p1.dx) / 6;
      final cp2y = p2.dy - (p3.dy - p1.dy) / 6;

      path.cubicTo(
        cp1x,
        cp1y,
        cp2x,
        cp2y,
        p2.dx,
        p2.dy,
      );
    }

    return path;
  }

  @override
  bool shouldRepaint(covariant _TargetChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.targetValue != targetValue ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.chartMin != chartMin ||
        oldDelegate.chartRange != chartRange;
  }
}

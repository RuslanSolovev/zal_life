// ZAL LIFE — ВЫБОР ПО ТАПУ + ШТОРКА «ПОДРОБНОСТИ»
// Обложка во всю ширину и до верхушки, без рамок и без дублей.
// Тап по обложке тренировки → активная программа.
// Тап по упражнению → подробности упражнения.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../../fitness/providers/fitness_provider.dart';
import '../../../nutrition/providers/nutrition_provider.dart';
import '../../../nutrition/ui/screens/plan_tracker_screen.dart';
import '../../models/day_feed_models.dart';
import '../../providers/day_feed_provider.dart';
import '../../services/day_segment_meta.dart';
import 'fitness_links.dart';
import 'segment_sheet.dart';

void openPlanTracker(BuildContext host) {
  if (!host.mounted) return;
  HapticFeedback.selectionClick();
  NutritionProvider? n;
  try {
    n = host.read<NutritionProvider>();
  } catch (_) {
    n = null;
  }
  Navigator.of(host).push(
    MaterialPageRoute(
      builder: (_) => n == null
          ? const PlanTrackerScreen()
          : ChangeNotifierProvider<NutritionProvider>.value(
        value: n,
        child: const PlanTrackerScreen(),
      ),
    ),
  );
}

// ═══════════════ ВЫБОР ДЕЙСТВИЯ ПО ТАПУ ═══════════════
Future<void> showSegmentChooser(
    BuildContext context,
    DayFeedProvider feed,
    DaySegment segment,
    ) async {
  HapticFeedback.selectionClick();
  final st = segment.effectiveStartMin;
  final en = segment.effectiveEndMin;
  final timeStr = st != null
      ? '${formatDayMinutes(st)}${en != null ? ' – ${formatDayMinutes(en)}' : ''}'
      : 'Без времени';
  final title = (segment.title?.trim().isNotEmpty ?? false)
      ? segment.title!
      : segment.type.displayName;

  final action = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: DayMetaPalette.ink.withOpacity(.28),
    builder: (ctx) => Container(
      decoration: const BoxDecoration(
        color: DayMetaPalette.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: DayMetaPalette.line,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: segmentTypeColor(segment.type).withOpacity(.14),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(segment.type.emoji,
                          style: const TextStyle(fontSize: 19)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            color: DayMetaPalette.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(timeStr,
                            style: GoogleFonts.inter(
                                color: DayMetaPalette.muted, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _ChoiceTile(
                icon: Icons.insights_rounded,
                accent: DayMetaPalette.sage,
                title: 'Подробности',
                hint: 'Упражнения, метрики, состав и обложка',
                onTap: () => Navigator.pop(ctx, 'details'),
              ),
              const SizedBox(height: 9),
              _ChoiceTile(
                icon: Icons.edit_rounded,
                accent: DayMetaPalette.blue,
                title: 'Редактировать',
                hint: 'Время, название, статус — как обычно',
                onTap: () => Navigator.pop(ctx, 'edit'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (action == null || !context.mounted) return;
  if (action == 'details') {
    await showSegmentDetailsSheet(context, feed, segment);
  } else {
    await showSegmentSheet(context, feed, segment: segment);
  }
}

class _ChoiceTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String hint;
  final VoidCallback onTap;
  const _ChoiceTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.hint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DayMetaPalette.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withOpacity(.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.inter(
                            color: DayMetaPalette.ink,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: DayMetaPalette.muted, fontSize: 10)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 20, color: DayMetaPalette.muted),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════ ШТОРКА «ПОДРОБНОСТИ» ═══════════════
Future<void> showSegmentDetailsSheet(
    BuildContext context,
    DayFeedProvider feed,
    DaySegment segment,
    ) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: DayMetaPalette.ink.withOpacity(.32),
    builder: (_) => _SegmentDetailsSheet(
      feed: feed,
      segment: segment,
      hostContext: context,
    ),
  );
}

class _SegmentDetailsSheet extends StatefulWidget {
  final DayFeedProvider feed;
  final DaySegment segment;
  final BuildContext hostContext;
  const _SegmentDetailsSheet({
    required this.feed,
    required this.segment,
    required this.hostContext,
  });

  @override
  State<_SegmentDetailsSheet> createState() => _SegmentDetailsSheetState();
}

class _SegmentDetailsSheetState extends State<_SegmentDetailsSheet> {
  Map<String, Set<String>> _exclusions = {};
  bool _loaded = false;
  bool _busy = false;
  int _dishIndex = 0;
  final PageController _dishPage = PageController();

  NutritionProvider? _nutrition;
  FitnessProvider? _fitness;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      _nutrition = context.read<NutritionProvider>();
    } catch (_) {
      _nutrition = null;
    }
    try {
      _fitness = context.read<FitnessProvider>();
    } catch (_) {
      _fitness = null;
    }
  }

  @override
  void dispose() {
    _dishPage.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final ex = await loadTrackerExclusions();
    if (!mounted) return;
    setState(() {
      _exclusions = ex;
      _loaded = true;
    });
  }

  SegmentMeta? _meta() => resolveSegmentMeta(
    feed: widget.feed,
    segment: widget.segment,
    nutrition: _nutrition,
    fitness: _fitness,
    exclusions: _exclusions,
  );

  void _openEdit() {
    final host = widget.hostContext;
    Navigator.pop(context);
    if (!host.mounted) return;
    showSegmentSheet(host, widget.feed, segment: widget.segment);
  }

  void _openChild(DaySegment child) {
    final host = widget.hostContext;
    Navigator.pop(context);
    if (!host.mounted) return;
    showSegmentDetailsSheet(host, widget.feed, child);
  }

  void _openTracker() {
    final host = widget.hostContext;
    Navigator.pop(context);
    openPlanTracker(host);
  }

  void _openProgram(String? programId) {
    final host = widget.hostContext;
    Navigator.pop(context);
    openActiveProgram(host, programId: programId);
  }

  void _openExercise(String exerciseId) {
    final host = widget.hostContext;
    Navigator.pop(context);
    openExerciseDetail(host, exerciseId);
  }

  Future<void> _toggleMealGroup(MealMeta meal) async {
    final n = _nutrition;
    if (_busy || n == null) return;
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    try {
      await setMealGroupEaten(
        nutrition: n,
        meal: meal,
        date: widget.feed.selectedDate,
        eaten: !meal.allEaten,
        exclusions: _exclusions,
      );
      await widget.feed.syncNow();
      final ex = await loadTrackerExclusions();
      if (!mounted) return;
      setState(() => _exclusions = ex);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.segment;
    final meta = _meta();
    final color = segmentTypeColor(s.type);
    final meal = meta?.meal;
    final workout = meta?.workout;

    final String overline;
    final String title;
    if (workout != null) {
      overline = workout.isPlanned
          ? 'ТРЕНИРОВКА · ПЛАН'
          : workout.isSkipped
          ? 'ТРЕНИРОВКА · ПРОПУЩЕНА'
          : 'ТРЕНИРОВКА · ФАКТ';
      title = workout.programName;
    } else if (meal != null) {
      overline = meal.hasMultiple
          ? 'ПРИЁМ ПИЩИ · ${meal.dishes.length} БЛЮДА'
          : meal.mealType.displayName.toUpperCase();
      title =
      meal.hasMultiple ? meal.mealType.displayName : meal.dishes.first.name;
    } else {
      overline = s.type.displayName.toUpperCase();
      title = (s.title?.trim().isNotEmpty ?? false)
          ? s.title!
          : s.type.displayName;
    }

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.9,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: DayMetaPalette.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: !_loaded
                ? const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: DayMetaPalette.sage),
              ),
            )
                : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 104),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cover(meta, color, overline, title),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (workout != null)
                          _workoutBody(workout)
                        else if (meal != null)
                          _mealBody(meal)
                        else
                          _genericBody(color),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    const SizedBox(width: 40),
                    Expanded(
                      child: Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: DayMetaPalette.ink.withOpacity(.28),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                    Material(
                      color: DayMetaPalette.paper.withOpacity(.92),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.pop(context),
                        child: const SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(Icons.close_rounded,
                              size: 19, color: DayMetaPalette.ink),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: _footer(meal)),
        ],
      ),
    );
  }

  // ─── Обложка: во всю ширину, до самого верха, тапается ───
  Widget _cover(
      SegmentMeta? meta, Color color, String overline, String title) {
    final s = widget.segment;
    final workout = meta?.workout;
    final meal = meta?.meal;
    final cover = workout?.coverOrFirstImage ?? meta?.coverPath;
    final st = s.effectiveStartMin;
    final en = s.effectiveEndMin;

    String statusLabel;
    Color statusColor;
    if (workout != null) {
      if (workout.isPlanned) {
        statusLabel = 'ПО ПЛАНУ';
        statusColor = DayMetaPalette.blue;
      } else if (workout.isSkipped) {
        statusLabel = 'ПРОПУЩЕНО';
        statusColor = DayMetaPalette.rose;
      } else if (workout.isDone) {
        statusLabel = 'ВЫПОЛНЕНО';
        statusColor = DayMetaPalette.sage;
      } else {
        statusLabel = 'В ПРОЦЕССЕ';
        statusColor = DayMetaPalette.yellow;
      }
    } else if (meal != null && meal.allEaten) {
      statusLabel = 'СЪЕДЕНО';
      statusColor = DayMetaPalette.sage;
    } else if (s.status == SegmentStatus.skipped) {
      statusLabel = 'ПРОПУЩЕНО';
      statusColor = DayMetaPalette.rose;
    } else if (s.isDone) {
      statusLabel = 'СДЕЛАНО';
      statusColor = DayMetaPalette.sage;
    } else {
      statusLabel = 'ЗАПЛАНИРОВАНО';
      statusColor = DayMetaPalette.muted;
    }

    final timeStr = st != null
        ? '${formatDayMinutes(st)}${en != null ? ' – ${formatDayMinutes(en)}' : ''}'
        : 'Без времени';

    final linkLabel = workout != null
        ? 'ПРОГРАММА'
        : meal != null
        ? 'ТРЕКЕР'
        : null;
    final onCoverTap = workout != null
        ? () => _openProgram(workout.programId)
        : meal != null
        ? _openTracker
        : null;

    return SizedBox(
      height: cover != null ? 252 : 176,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (cover != null)
            DayMetaImage(
              path: cover,
              memCacheWidth: 1080,
              fallback: Container(color: DayMetaPalette.sageSoft),
            )
          else
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    (workout?.accent ?? color).withOpacity(.24),
                    DayMetaPalette.sageSoft,
                    DayMetaPalette.canvas,
                  ],
                ),
              ),
            ),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    DayMetaPalette.canvas.withOpacity(cover != null ? .16 : 0),
                    DayMetaPalette.canvas.withOpacity(.08),
                    DayMetaPalette.canvas.withOpacity(.74),
                    DayMetaPalette.canvas,
                  ],
                  stops: const [0.0, 0.32, 0.76, 1.0],
                ),
              ),
            ),
          ),
          if (onCoverTap != null)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: cover != null ? 150 : 96,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onCoverTap,
                child: const SizedBox.expand(),
              ),
            ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                          color: workout?.accent ?? color,
                          shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        overline,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: workout?.accent ?? color,
                          fontSize: 8.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    if (linkLabel != null) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: DayMetaPalette.forest,
                        borderRadius: BorderRadius.circular(9),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(9),
                          onTap: onCoverTap,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(linkLabel,
                                    style: GoogleFonts.inter(
                                        color: DayMetaPalette.lime,
                                        fontSize: 8,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: .9)),
                                const SizedBox(width: 4),
                                const Icon(Icons.arrow_outward_rounded,
                                    size: 11, color: DayMetaPalette.lime),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(
                    color: DayMetaPalette.ink,
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    height: 1.06,
                  ),
                ),
                const SizedBox(height: 11),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    _pill(timeStr, DayMetaPalette.ink,
                        DayMetaPalette.paperAlt),
                    _pill(statusLabel, statusColor,
                        statusColor.withOpacity(.14)),
                    if (workout != null && workout.durationMin > 0)
                      _pill('${workout.durationMin} мин',
                          DayMetaPalette.forest, DayMetaPalette.lime),
                    if (meal != null && meal.hasMultiple)
                      _pill('${meal.totalKcal.round()} ккал всего',
                          DayMetaPalette.forest, DayMetaPalette.lime),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration:
      BoxDecoration(color: bg, borderRadius: BorderRadius.circular(9)),
      child: Text(
        label,
        style: GoogleFonts.inter(
          color: color,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
          letterSpacing: .7,
        ),
      ),
    );
  }

  // ─── Тренировка ───
  Widget _workoutBody(WorkoutMeta w) {
    final primary = primaryMetricEntry(w.metrics);
    final bigValue = primary != null
        ? fmtMetric(primary.key, primary.value)
        : (w.durationMin > 0 ? '${w.durationMin} мин' : '—');
    final bigLabel =
    primary != null ? metricTitleRu(primary.key) : 'ДЛИТЕЛЬНОСТЬ';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _linkRow(
          icon: Icons.fitness_center_rounded,
          title: 'Открыть активную программу',
          hint: w.programName,
          accent: w.accent,
          onTap: () => _openProgram(w.programId),
        ),
        const SizedBox(height: 22),
        Text(
          '${w.isPlanned ? 'ПЛАН' : 'РЕЗУЛЬТАТ'} · $bigLabel',
          style: GoogleFonts.inter(
            color: DayMetaPalette.muted,
            fontSize: 8.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            bigValue,
            maxLines: 1,
            style: GoogleFonts.manrope(
              color: DayMetaPalette.ink,
              fontSize: 48,
              fontWeight: FontWeight.w900,
              height: .95,
              letterSpacing: -2.4,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(height: 1, color: DayMetaPalette.line),
        const SizedBox(height: 14),
        Row(
          children: [
            _statCell('${w.exerciseCount}', 'УПРАЖНЕНИЙ'),
            _statDivider(),
            _statCell('${w.totalSets}', 'ПОДХОДОВ'),
            _statDivider(),
            _statCell(
                w.durationMin > 0 ? '${w.durationMin}' : '—', 'МИНУТ'),
            if (w.avgRpe != null) ...[
              _statDivider(),
              _statCell(fmtDecimal(w.avgRpe!, 1), 'RPE'),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Container(height: 1, color: DayMetaPalette.line),
        if (w.metrics.length > 1) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in w.metrics.entries)
                if (e.value > 0)
                  _pill(fmtMetric(e.key, e.value), DayMetaPalette.ink,
                      w.accent.withOpacity(.14)),
            ],
          ),
        ],
        const SizedBox(height: 24),
        _sectionLabel(
          w.isPlanned ? 'УПРАЖНЕНИЯ ПО ПЛАНУ' : 'УПРАЖНЕНИЯ',
          '${w.exercises.length}',
        ),
        const SizedBox(height: 6),
        Text(
          'Нажми на упражнение — техника, прогресс и история.',
          style: GoogleFonts.inter(
              color: DayMetaPalette.muted, fontSize: 10.5, height: 1.4),
        ),
        const SizedBox(height: 6),
        if (w.exercises.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text('В этой записи нет упражнений.',
                style: GoogleFonts.inter(
                    color: DayMetaPalette.muted, fontSize: 11.5)),
          )
        else
          for (var i = 0; i < w.exercises.length; i++) ...[
            if (i > 0) Container(height: 1, color: DayMetaPalette.line),
            _exerciseRow(w.exercises[i], i + 1, w.accent),
          ],
        if (w.isPlanned) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DayMetaPalette.blue.withOpacity(.10),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                const Icon(Icons.schedule_rounded,
                    size: 16, color: DayMetaPalette.blue),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Тренировка ещё не записана — это план активной программы на сегодня.',
                    style: GoogleFonts.inter(
                        color: DayMetaPalette.ink,
                        fontSize: 10.5,
                        height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _statCell(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.manrope(
                  color: DayMetaPalette.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  letterSpacing: -.9)),
          const SizedBox(height: 5),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  color: DayMetaPalette.muted,
                  fontSize: 7,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .9)),
        ],
      ),
    );
  }

  Widget _statDivider() =>
      Container(width: 1, height: 30, color: DayMetaPalette.line);

  Widget _exerciseRow(ExercisePreview e, int index, Color accent) {
    return InkWell(
      onTap: () => _openExercise(e.exerciseId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            SizedBox(
              width: 20,
              child: Text('$index',
                  style: GoogleFonts.manrope(
                      color: DayMetaPalette.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 6),
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: DayMetaPalette.paperAlt,
                border: Border.all(color: accent.withOpacity(.35), width: 1.3),
              ),
              child: ClipOval(
                child: DayMetaImage(
                  path: e.imageUrl,
                  memCacheWidth: 220,
                  fallback: Center(
                    child:
                    Text(e.emoji, style: const TextStyle(fontSize: 23)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      color: DayMetaPalette.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      letterSpacing: -.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    e.muscleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        color: DayMetaPalette.muted,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      _pill(e.setsLabel, DayMetaPalette.forest,
                          DayMetaPalette.lime),
                      if (e.metricLabel != null)
                        _pill(e.metricLabel!, DayMetaPalette.ink,
                            accent.withOpacity(.14)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded,
                size: 20, color: DayMetaPalette.muted),
          ],
        ),
      ),
    );
  }

  Widget _linkRow({
    required IconData icon,
    required String title,
    required String hint,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Material(
      color: DayMetaPalette.sageSoft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Icon(icon, size: 18, color: accent),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.inter(
                            color: DayMetaPalette.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: DayMetaPalette.muted, fontSize: 10)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded,
                  size: 18, color: DayMetaPalette.sage),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Приём пищи ───
  Widget _mealBody(MealMeta meal) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _linkRow(
          icon: Icons.menu_book_rounded,
          title: 'Открыть в трекере питания',
          hint: 'Состав, порции и дневник за этот день',
          accent: DayMetaPalette.sage,
          onTap: _openTracker,
        ),
        const SizedBox(height: 20),
        if (!meal.hasMultiple)
          _dishDetail(meal.dishes.first, showThumb: false)
        else ...[
          Row(
            children: [
              Text('БЛЮДА ПРИЁМА',
                  style: GoogleFonts.inter(
                      color: DayMetaPalette.muted,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4)),
              const SizedBox(width: 10),
              Expanded(
                  child: Container(height: 1, color: DayMetaPalette.line)),
              const SizedBox(width: 10),
              const Icon(Icons.swipe_rounded,
                  size: 14, color: DayMetaPalette.sage),
              const SizedBox(width: 5),
              Text('${_dishIndex + 1} / ${meal.dishes.length}',
                  style: GoogleFonts.manrope(
                      color: DayMetaPalette.sage,
                      fontSize: 11,
                      fontWeight: FontWeight.w900)),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 268,
            child: PageView.builder(
              controller: _dishPage,
              itemCount: meal.dishes.length,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _dishIndex = i);
              },
              itemBuilder: (_, i) => SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(right: 4),
                child: _dishDetail(meal.dishes[i], showThumb: true),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(child: _dots(meal.dishes.length, _dishIndex)),
          const SizedBox(height: 20),
          _totalStrip(meal),
        ],
        if (meal.programName != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.restaurant_menu_rounded,
                  size: 14, color: DayMetaPalette.muted),
              const SizedBox(width: 7),
              Expanded(
                child: Text('Программа «${meal.programName}»',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        color: DayMetaPalette.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _dots(int n, int active) {
    final count = n > 7 ? 7 : n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (i) {
        final on = i == (active >= count ? count - 1 : active);
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          width: on ? 16 : 5,
          height: 5,
          decoration: BoxDecoration(
            color: on
                ? DayMetaPalette.sage
                : DayMetaPalette.sage.withOpacity(.26),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }

  Widget _dishDetail(MealDishMeta d, {required bool showThumb}) {
    final faded = d.isSkipped;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _openTracker,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showThumb) ...[
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: DayMetaPalette.paperAlt,
                  ),
                  child: ClipOval(
                    child: DayMetaImage(
                      path: d.imageUrl ?? _meta()?.coverPath,
                      memCacheWidth: 220,
                      fallback: Center(
                        child: Text(d.emoji,
                            style: const TextStyle(fontSize: 24)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                          color: faded
                              ? DayMetaPalette.muted
                              : DayMetaPalette.ink,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          height: 1.12,
                          letterSpacing: -.5,
                          decoration:
                          faded ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(d.isProduct ? 'ПРОДУКТ' : 'РЕЦЕПТ',
                          style: GoogleFonts.inter(
                              color: DayMetaPalette.muted,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _pill(d.portionLabel, DayMetaPalette.ink,
                  DayMetaPalette.paperAlt),
              if (d.isEaten)
                _pill('В ДНЕВНИКЕ', DayMetaPalette.sage,
                    DayMetaPalette.sageSoft)
              else if (d.isSkipped)
                _pill('ПРОПУЩЕНО', DayMetaPalette.rose,
                    DayMetaPalette.rose.withOpacity(.12))
              else
                _pill('ПО ПЛАНУ', DayMetaPalette.blue,
                    DayMetaPalette.blue.withOpacity(.12)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${d.kcal.round()}',
                  style: GoogleFonts.manrope(
                      color:
                      faded ? DayMetaPalette.muted : DayMetaPalette.ink,
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      height: .92,
                      letterSpacing: -2)),
              const SizedBox(width: 7),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('ккал',
                    style: GoogleFonts.inter(
                        color: DayMetaPalette.muted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _macroBar(d.protein, d.fat, d.carbs, height: 9),
          const SizedBox(height: 12),
          _macroLine(d.protein, d.fat, d.carbs),
          if (d.excludedCount > 0) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.remove_circle_outline_rounded,
                    size: 14, color: DayMetaPalette.rose),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                      'Исключено ингредиентов: ${d.excludedCount}',
                      style: GoogleFonts.inter(
                          color: DayMetaPalette.rose,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Нажми, чтобы открыть в трекере',
                  style: GoogleFonts.inter(
                      color: DayMetaPalette.muted, fontSize: 10)),
              const SizedBox(width: 5),
              const Icon(Icons.arrow_outward_rounded,
                  size: 12, color: DayMetaPalette.sage),
            ],
          ),
        ],
      ),
    );
  }

  Widget _totalStrip(MealMeta meal) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
      decoration: BoxDecoration(
        color: DayMetaPalette.sageSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ИТОГО ПО ПРИЁМУ',
              style: GoogleFonts.inter(
                  color: DayMetaPalette.sage,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4)),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${meal.totalKcal.round()}',
                  style: GoogleFonts.manrope(
                      color: DayMetaPalette.ink,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: -1.4)),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('ккал',
                    style: GoogleFonts.inter(
                        color: DayMetaPalette.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
              const Spacer(),
              Flexible(
                child: _macroLine(
                    meal.totalProtein, meal.totalFat, meal.totalCarbs),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _macroBar(meal.totalProtein, meal.totalFat, meal.totalCarbs,
              height: 8),
        ],
      ),
    );
  }

  Widget _macroLine(double p, double f, double c) {
    Widget part(String label, double v, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                color: color, fontSize: 10, fontWeight: FontWeight.w900)),
        const SizedBox(width: 4),
        Text('${v.round()} г',
            style: GoogleFonts.manrope(
                color: DayMetaPalette.ink,
                fontSize: 12,
                fontWeight: FontWeight.w800)),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        part('Б', p, DayMetaPalette.sage),
        part('Ж', f, DayMetaPalette.peach),
        part('У', c, DayMetaPalette.blue),
      ],
    );
  }

  Widget _macroBar(double p, double f, double c, {double height = 6}) {
    final total = p + f + c;
    final ps = total > 0 ? p / total : 1 / 3;
    final fs = total > 0 ? f / total : 1 / 3;
    final cs = total > 0 ? c / total : 1 / 3;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            Expanded(
                flex: (ps * 1000).round().clamp(1, 1000),
                child: Container(color: DayMetaPalette.sage)),
            Expanded(
                flex: (fs * 1000).round().clamp(1, 1000),
                child: Container(color: DayMetaPalette.peach)),
            Expanded(
                flex: (cs * 1000).round().clamp(1, 1000),
                child: Container(color: DayMetaPalette.blue)),
          ],
        ),
      ),
    );
  }

  // ─── Прочие дела ───
  Widget _genericBody(Color color) {
    final s = widget.segment;
    final feed = widget.feed;
    final st = s.effectiveStartMin;
    final en = s.effectiveEndMin;
    final dur = (st != null && en != null && en > st) ? en - st : null;

    final children = feed.segments.where((o) {
      if (o.id == s.id) return false;
      final os = o.effectiveStartMin;
      final oe = o.effectiveEndMin;
      if (st == null || en == null || os == null || oe == null) return false;
      return os >= st && oe <= en && (oe - os) < (en - st);
    }).toList()
      ..sort((a, b) =>
          (a.effectiveStartMin ?? 0).compareTo(b.effectiveStartMin ?? 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (dur != null)
              Expanded(
                child: _infoTile(
                  Icons.schedule_rounded,
                  'ДЛИТЕЛЬНОСТЬ',
                  dur < 60
                      ? '$dur мин'
                      : '${dur ~/ 60} ч${dur % 60 == 0 ? '' : ' ${dur % 60} мин'}',
                  color,
                ),
              ),
            if (dur != null) const SizedBox(width: 10),
            Expanded(
              child: _infoTile(
                Icons.bolt_rounded,
                'ЭНЕРГИЯ ДНЯ',
                '${feed.battery.percent}%',
                DayMetaPalette.yellow,
              ),
            ),
          ],
        ),
        if (s.comment != null && s.comment!.trim().isNotEmpty) ...[
          const SizedBox(height: 18),
          _sectionLabel('ЗАМЕТКА', ''),
          const SizedBox(height: 10),
          Text(s.comment!,
              style: GoogleFonts.inter(
                  color: DayMetaPalette.ink, fontSize: 13, height: 1.55)),
        ],
        if (children.isNotEmpty) ...[
          const SizedBox(height: 20),
          _sectionLabel('ВНУТРИ ОТРЕЗКА', '${children.length}'),
          const SizedBox(height: 6),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Container(height: 1, color: DayMetaPalette.line),
            _childRow(children[i]),
          ],
        ],
        if (children.isEmpty &&
            (s.comment == null || s.comment!.trim().isEmpty)) ...[
          const SizedBox(height: 16),
          Text(
            'У этого отрезка пока нет дополнительных деталей. Добавь заметку или вложенные события через редактирование.',
            style: GoogleFonts.inter(
                color: DayMetaPalette.muted, fontSize: 11, height: 1.5),
          ),
        ],
      ],
    );
  }

  Widget _infoTile(
      IconData icon, String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DayMetaPalette.paper,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(height: 9),
          Text(label,
              style: GoogleFonts.inter(
                  color: DayMetaPalette.muted,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1)),
          const SizedBox(height: 4),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.manrope(
                  color: DayMetaPalette.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.5)),
        ],
      ),
    );
  }

  Widget _childRow(DaySegment c) {
    final st = c.effectiveStartMin;
    return InkWell(
      onTap: () => _openChild(c),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Text(c.type.emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                (c.title?.trim().isNotEmpty ?? false)
                    ? c.title!
                    : c.type.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                    color: DayMetaPalette.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700),
              ),
            ),
            if (st != null)
              Text(formatDayMinutes(st),
                  style: GoogleFonts.manrope(
                      color: DayMetaPalette.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800)),
            if (c.isDone) ...[
              const SizedBox(width: 8),
              const Icon(Icons.check_circle_rounded,
                  size: 16, color: DayMetaPalette.sage),
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String title, String trailing) {
    return Row(
      children: [
        Text(title,
            style: GoogleFonts.inter(
                color: DayMetaPalette.muted,
                fontSize: 8.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.4)),
        const SizedBox(width: 10),
        Expanded(child: Container(height: 1, color: DayMetaPalette.line)),
        if (trailing.isNotEmpty) ...[
          const SizedBox(width: 10),
          Text(trailing,
              style: GoogleFonts.inter(
                  color: DayMetaPalette.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }

  // ─── Футер ───
  Widget _footer(MealMeta? meal) {
    final canToggle = meal != null && _nutrition != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      decoration: BoxDecoration(
        color: DayMetaPalette.paper,
        border: Border(top: BorderSide(color: DayMetaPalette.line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _openEdit,
                  style: FilledButton.styleFrom(
                    backgroundColor: DayMetaPalette.paperAlt,
                    foregroundColor: DayMetaPalette.ink,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                  child: Text('Редактировать',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                          fontSize: 12.5, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: canToggle ? 2 : 1,
              child: SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _busy
                      ? null
                      : () {
                    if (canToggle) {
                      _toggleMealGroup(meal);
                    } else {
                      Navigator.pop(context);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: canToggle && meal.allEaten
                        ? DayMetaPalette.paperAlt
                        : DayMetaPalette.forest,
                    foregroundColor: canToggle && meal.allEaten
                        ? DayMetaPalette.ink
                        : Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15)),
                  ),
                  child: _busy
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: DayMetaPalette.sage),
                  )
                      : Text(
                    !canToggle
                        ? 'Готово'
                        : meal.allEaten
                        ? 'Снять отметку'
                        : 'Съедено · ${meal.totalKcal.round()} ккал',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
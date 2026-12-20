
// features/ladder/ui/screens/ladder_stats_screen.dart
//
// ZAL LIFE — LADDER / PERFORMANCE ANALYTICS
// Светлый editorial redesign:
// — выразительная сводка с крупными показателями;
// — рекорды в компактном вертикальном списке;
// — чистый график прогресса;
// — история в формате спортивного журнала;
// — отдельная визуальная иерархия рейтинга.
//
// Бизнес-логика, расчёты, навигация и действия сохранены.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/ladder_models.dart';
import '../../providers/ladder_provider.dart';
import '../ladder_ui.dart';
import 'ladder_result_screen.dart';
import 'ladder_setup_screen.dart';

class LadderStatsScreen extends StatefulWidget {
  const LadderStatsScreen({super.key});

  @override
  State<LadderStatsScreen> createState() => _LadderStatsScreenState();
}

class _LadderStatsScreenState extends State<LadderStatsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  LadderExercise _chartExercise = LadderExercise.pullups;

  static const _bg = Color(0xFFF5F5F0);
  static const _paper = Color(0xFFFFFFFF);
  static const _ink = Color(0xFF202C25);
  static const _muted = Color(0xFF899187);
  static const _line = Color(0xFFE7EAE2);
  static const _forest = Color(0xFF45654D);
  static const _sage = Color(0xFF77977A);
  static const _sageSoft = Color(0xFFEAF0E8);
  static const _gold = Color(0xFFB88A42);
  static const _peach = Color(0xFFC47B5D);

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(LadderProvider p, LadderSession s) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: _ink.withValues(alpha: .32),
      builder: (ctx) => AlertDialog(
        backgroundColor: _paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: Text(
          'Удалить сессию?',
          style: LT.headline.copyWith(color: _ink),
        ),
        content: Text(
          '${s.exercise.title} · ${lDate(s.createdAt)} · пик ${s.peakRung}. '
              'Рекорды и рейтинг пересчитаются.',
          style: LT.body.copyWith(
            color: _muted,
            fontSize: 12.5,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Отмена',
              style: LT.caption.copyWith(color: _muted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Удалить',
              style: LT.caption.copyWith(
                color: const Color(0xFFBD5D58),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );

    if (ok == true) {
      await p.deleteSession(s.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<LadderProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: _bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Column(
            children: [
              _header(),
              _tabsBar(),
              Expanded(
                child: TabBarView(
                  controller: _tabs,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _overview(p),
                    _history(p),
                    _ranking(p),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // HEADER
  // ─────────────────────────────────────────────────────────

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 15),
      child: Row(
        children: [
          _roundButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.pop(context),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _eyebrow('ZAL / TRAINING LAB'),
                const SizedBox(height: 4),
                Text(
                  'Статистика',
                  style: LT.title1.copyWith(
                    color: _ink,
                    fontSize: 26,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ),
          _roundButton(
            icon: Icons.add_rounded,
            filled: true,
            onTap: () {
              HapticFeedback.selectionClick();
              ladderReplace(context, const LadderSetupScreen());
            },
          ),
        ],
      ),
    );
  }

  Widget _tabsBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      child: Container(
        height: 47,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFECEFE8),
          borderRadius: BorderRadius.circular(15),
        ),
        child: TabBar(
          controller: _tabs,
          dividerColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.all(Colors.transparent),
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: _paper,
            borderRadius: BorderRadius.circular(11),
            boxShadow: [
              BoxShadow(
                color: _ink.withValues(alpha: .06),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          labelColor: _forest,
          unselectedLabelColor: _muted,
          labelStyle: lLabel(
            color: _forest,
            size: 9,
            spacing: .7,
          ),
          unselectedLabelStyle: lLabel(
            color: _muted,
            size: 9,
            spacing: .5,
          ),
          tabs: const [
            Tab(height: 39, text: 'ОБЗОР'),
            Tab(height: 39, text: 'ИСТОРИЯ'),
            Tab(height: 39, text: 'РЕЙТИНГ'),
          ],
        ),
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return Material(
      color: filled ? _forest : _paper,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 43,
          height: 43,
          child: Icon(
            icon,
            size: 20,
            color: filled ? Colors.white : _ink,
          ),
        ),
      ),
    );
  }

  Widget _eyebrow(String text) {
    return Text(
      text,
      style: lLabel(
        size: 8,
        spacing: 1.3,
        color: _muted,
      ),
    );
  }

  BoxDecoration _surface({
    double radius = 20,
    Color color = _paper,
    Color? border,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border ?? _line),
    );
  }

  // ─────────────────────────────────────────────────────────
  // OVERVIEW
  // ─────────────────────────────────────────────────────────

  Widget _overview(LadderProvider p) {
    final all = p.history();

    if (all.isEmpty) {
      return LadderEmptyState(
        icon: Icons.stairs_rounded,
        title: 'Лесенок пока не было',
        subtitle: 'Проведи первую — и здесь появятся рекорды, '
            'график роста и серия дней.',
        action: LadderGhostButton(
          label: 'НАЧАТЬ ЛЕСЕНКУ',
          icon: Icons.play_arrow_rounded,
          onTap: () => ladderReplace(
            context,
            const LadderSetupScreen(),
          ),
        ),
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 28),
      children: [
        _summary(p),
        const SizedBox(height: 27),
        _sectionHeading(
          '01',
          'Рекорды',
          'Личный максимум по каждому движению',
        ),
        const SizedBox(height: 13),
        _recordsList(p),
        const SizedBox(height: 29),
        _sectionHeading(
          '02',
          'Динамика',
          'Как меняется твой максимальный результат',
        ),
        const SizedBox(height: 15),
        _exerciseSelector(),
        const SizedBox(height: 12),
        _chart(p),
      ],
    );
  }

  Widget _summary(LadderProvider p) {
    final count = p.history().length;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _forest,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -36,
            top: -56,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .08),
                  width: 1,
                ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 35,
            child: Container(
              width: 115,
              height: 115,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .08),
                  width: 1,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 19, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _eyebrow('ТВОЯ РАБОТА'),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .11),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$count ${lPlural(count, "сессия", "сессии", "сессий")}',
                        style: lLabel(
                          size: 8,
                          color: Colors.white.withValues(alpha: .85),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(
                  '${p.totalRepsAll}',
                  style: lNum(
                    size: 55,
                    color: Colors.white,
                    spacing: -2,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'ПОВТОРЕНИЙ ЗА ВСЁ ВРЕМЯ',
                  style: lLabel(
                    size: 8,
                    spacing: 1.1,
                    color: Colors.white.withValues(alpha: .65),
                  ),
                ),
                const SizedBox(height: 23),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: .17),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    _summaryMetric(
                      '${p.repsInLastDays(7)}',
                      'ЗА 7 ДНЕЙ',
                    ),
                    _summaryDivider(),
                    _summaryMetric(
                      '${p.streakDays}',
                      'СЕРИЯ ДНЕЙ',
                    ),
                    _summaryDivider(),
                    _summaryMetric(
                      '$count',
                      'ТРЕНИРОВОК',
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

  Widget _summaryMetric(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: lNum(
              size: 22,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: lLabel(
              size: 7,
              spacing: .6,
              color: Colors.white.withValues(alpha: .6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryDivider() {
    return Container(
      width: 1,
      height: 32,
      margin: const EdgeInsets.only(right: 15),
      color: Colors.white.withValues(alpha: .18),
    );
  }

  Widget _sectionHeading(
      String number,
      String title,
      String subtitle,
      ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Text(
            number,
            style: lNum(
              size: 11,
              color: _sage,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: LT.title2.copyWith(
                  color: _ink,
                  fontSize: 19,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: LT.caption.copyWith(
                  color: _muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recordsList(LadderProvider p) {
    return Column(
      children: [
        for (var i = 0; i < LadderExercise.values.length; i++)
          _recordRow(p, LadderExercise.values[i], i),
      ],
    );
  }

  Widget _recordRow(
      LadderProvider p,
      LadderExercise ex,
      int index,
      ) {
    final st = p.statsFor(ex);
    final accent = lInkAccent(ex.accent);

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 13,
      ),
      decoration: _surface(radius: 17),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: ex.accent.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              ex.emoji,
              style: const TextStyle(fontSize: 21),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ex.title,
                  style: LT.headline.copyWith(
                    color: _ink,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  st.isEmpty
                      ? 'Пока нет результатов'
                      : '${st.sessions} сесс.  ·  '
                      '${st.totalReps} повт.  ·  '
                      'средний пик ${st.avgPeak}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LT.caption.copyWith(
                    color: _muted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                st.isEmpty ? '—' : '${st.bestRung}',
                style: lNum(
                  size: 25,
                  color: st.isEmpty ? _muted : accent,
                ),
              ),
              Text(
                'ЛУЧШИЙ ПИК',
                style: lLabel(
                  size: 6.5,
                  color: _muted,
                  spacing: .5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // CHART
  // ─────────────────────────────────────────────────────────

  Widget _exerciseSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: LadderExercise.values.map((ex) {
          final selected = ex == _chartExercise;

          return Padding(
            padding: const EdgeInsets.only(right: 7),
            child: Material(
              color: selected ? _forest : _paper,
              borderRadius: BorderRadius.circular(30),
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _chartExercise = ex);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: selected ? _forest : _line,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ex.emoji,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        ex.title,
                        style: LT.caption.copyWith(
                          color: selected ? Colors.white : _ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _chart(LadderProvider p) {
    final list = p
        .history(exercise: _chartExercise, limit: 12)
        .reversed
        .toList();

    final accent = lInkAccent(_chartExercise.accent);

    if (list.length < 2) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: 22,
          vertical: 30,
        ),
        decoration: _surface(radius: 22),
        child: Column(
          children: [
            Icon(
              Icons.show_chart_rounded,
              size: 30,
              color: _sage.withValues(alpha: .8),
            ),
            const SizedBox(height: 10),
            Text(
              'Пока недостаточно данных',
              style: LT.headline.copyWith(
                color: _ink,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Нужно минимум две сессии по этому упражнению, '
                  'чтобы увидеть динамику.',
              textAlign: TextAlign.center,
              style: LT.caption.copyWith(
                color: _muted,
                height: 1.45,
                fontSize: 10,
              ),
            ),
          ],
        ),
      );
    }

    final peaks = list.map((s) => s.peakRung.toDouble()).toList();
    final maxV = peaks.reduce((a, b) => a > b ? a : b);
    final minV = peaks.reduce((a, b) => a < b ? a : b);
    final pad = ((maxV - minV).abs() / 2).clamp(1.0, 10.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(15, 17, 15, 13),
      decoration: _surface(radius: 22),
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
                    _eyebrow('ЛУЧШИЙ РЕЗУЛЬТАТ'),
                    const SizedBox(height: 5),
                    Text(
                      '${list.last.peakRung}',
                      style: lNum(
                        size: 31,
                        color: accent,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${minV.round()} → ${maxV.round()}',
                    style: lNum(
                      size: 13,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${list.length} последних сессий',
                    style: LT.caption.copyWith(
                      color: _muted,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 1,
            color: _line,
          ),
          const SizedBox(height: 13),
          SizedBox(
            height: 174,
            child: LineChart(
              LineChartData(
                minY: (minV - pad)
                    .clamp(0, double.infinity)
                    .toDouble(),
                maxY: maxV + pad,
                minX: 0,
                maxX: (list.length - 1).toDouble(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: _line,
                    strokeWidth: 1,
                    dashArray: [4, 5],
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 27,
                      getTitlesWidget: (v, m) => Text(
                        v.toStringAsFixed(0),
                        style: lNum(
                          size: 8,
                          color: _muted,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 25,
                      interval: (list.length / 4).ceilToDouble(),
                      getTitlesWidget: (v, m) {
                        final i = v.toInt();
                        if (i < 0 || i >= list.length) {
                          return const SizedBox.shrink();
                        }

                        return Padding(
                          padding: const EdgeInsets.only(top: 7),
                          child: Text(
                            lDate(list[i].createdAt),
                            style: LT.caption.copyWith(
                              fontSize: 8,
                              color: _muted,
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
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => _forest,
                    tooltipRoundedRadius: 10,
                    getTooltipItems: (spots) => spots
                        .map(
                          (spot) => LineTooltipItem(
                        'пик ${spot.y.toInt()}',
                        lLabel(
                          color: Colors.white,
                          size: 10,
                        ),
                      ),
                    )
                        .toList(),
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (var i = 0; i < peaks.length; i++)
                        FlSpot(i.toDouble(), peaks[i]),
                    ],
                    isCurved: true,
                    curveSmoothness: .28,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    color: accent,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, __, ___, ____) =>
                          FlDotCirclePainter(
                            radius: 3.5,
                            color: _paper,
                            strokeWidth: 2,
                            strokeColor: accent,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _chartExercise.accent.withValues(alpha: .19),
                          _chartExercise.accent.withValues(alpha: 0),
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
    );
  }

  // ─────────────────────────────────────────────────────────
  // HISTORY
  // ─────────────────────────────────────────────────────────

  Widget _history(LadderProvider p) {
    final list = p.history();

    if (list.isEmpty) {
      return const LadderEmptyState(
        icon: Icons.history_rounded,
        title: 'История пуста',
        subtitle: 'Завершённые лесенки появятся здесь — последние сверху.',
      );
    }

    final best = list.fold<int>(
      0,
          (m, s) => s.peakRung > m ? s.peakRung : m,
    );

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 28),
      itemCount: list.length,
      itemBuilder: (_, i) {
        final s = list[i];
        final accent = lInkAccent(s.exercise.accent);
        final isBest = s.peakRung == best && best > 0;

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: LadderPressable(
            scale: .99,
            haptic: false,
            onTap: () => ladderPush(
              context,
              LadderResultScreen(sessionId: s.id),
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(13, 14, 12, 14),
              decoration: _surface(
                radius: 19,
                border: isBest
                    ? _gold.withValues(alpha: .45)
                    : _line,
              ),
              child: Row(
                children: [
                  _historyIcon(s),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                s.exercise.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LT.headline.copyWith(
                                  color: _ink,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            if (isBest) ...[
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.emoji_events_rounded,
                                size: 14,
                                color: _gold,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${lDateTime(s.createdAt)} · ${s.mode.title}'
                              '${s.isVersus ? " · ${s.players.length} игр." : ""}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LT.caption.copyWith(
                            color: _muted,
                            fontSize: 9,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          children: [
                            _miniTag(
                              '${s.ownerReps} повт',
                              _sage,
                            ),
                            _miniTag(
                              lDurShort(s.durationSec),
                              _muted,
                            ),
                            if (s.fitnessLogId != null)
                              _miniTag(
                                'в дневнике',
                                const Color(0xFF668DB2),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${s.peakRung}',
                        style: lNum(
                          size: 25,
                          color: accent,
                        ),
                      ),
                      Text(
                        'ПИК',
                        style: lLabel(
                          size: 7,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 5),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _confirmDelete(p, s),
                    child: const Padding(
                      padding: EdgeInsets.all(7),
                      child: Icon(
                        Icons.more_horiz_rounded,
                        size: 19,
                        color: _muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _historyIcon(LadderSession s) {
    return Container(
      width: 46,
      height: 52,
      decoration: BoxDecoration(
        color: s.exercise.accent.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(14),
      ),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            s.exercise.emoji,
            style: const TextStyle(fontSize: 19),
          ),
          const SizedBox(height: 1),
          Container(
            width: 13,
            height: 2,
            decoration: BoxDecoration(
              color: s.exercise.accent.withValues(alpha: .6),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniTag(String text, Color color) {
    final foreground = color == _muted ? _muted : lInkAccent(color);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: lLabel(
          size: 7,
          spacing: .2,
          color: foreground,
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  // RANKING
  // ─────────────────────────────────────────────────────────

  Widget _ranking(LadderProvider p) {
    final ranks = p.leaderboard();

    if (ranks.isEmpty) {
      return const LadderEmptyState(
        icon: Icons.groups_rounded,
        title: 'Компании ещё не было',
        subtitle: 'Собери минимум двух участников — и здесь появится '
            'рейтинг с победами и повторами.',
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 28),
      children: [
        _rankingIntro(ranks.length),
        const SizedBox(height: 20),
        if (ranks.isNotEmpty) _leaderCard(ranks.first),
        const SizedBox(height: 25),
        _sectionHeading(
          '01',
          'Таблица участников',
          'Результаты всех сыгранных компаний',
        ),
        const SizedBox(height: 13),
        for (var i = 0; i < ranks.length; i++)
          if (i != 0) _rankRow(ranks[i], i),
      ],
    );
  }

  Widget _rankingIntro(int count) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _eyebrow('HEAD TO HEAD'),
              const SizedBox(height: 5),
              Text(
                'Кто впереди?',
                style: LT.title2.copyWith(
                  color: _ink,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$count ${lPlural(count, "участник", "участника", "участников")} в рейтинге',
                style: LT.caption.copyWith(
                  color: _muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.leaderboard_rounded,
          size: 27,
          color: _sage.withValues(alpha: .8),
        ),
      ],
    );
  }

  Widget _leaderCard(dynamic leader) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _forest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -30,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .09),
                  width: 1,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.emoji_events_rounded,
                      color: Color(0xFFE4C17B),
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'ЛИДЕР РЕЙТИНГА',
                      style: lLabel(
                        size: 8,
                        spacing: 1,
                        color: Colors.white.withValues(alpha: .72),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '№ 01',
                      style: lNum(
                        size: 11,
                        color: const Color(0xFFE4C17B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .22),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        leader.emoji,
                        style: const TextStyle(fontSize: 27),
                      ),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        leader.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LT.title2.copyWith(
                          color: Colors.white,
                          fontSize: 21,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${leader.wins}',
                          style: lNum(
                            size: 30,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'ПОБЕД',
                          style: lLabel(
                            size: 7,
                            color: Colors.white.withValues(alpha: .65),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 19),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: .17),
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    _leaderMetric('${leader.games}', 'ИГР'),
                    _leaderMetric('${leader.totalReps}', 'ПОВТОРОВ'),
                    _leaderMetric('${leader.bestRung}', 'ЛУЧШИЙ ПИК'),
                    _leaderMetric(
                      '${(leader.winRate * 100).round()}%',
                      'WIN RATE',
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

  Widget _leaderMetric(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: lNum(
              size: 17,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: lLabel(
              size: 6.5,
              spacing: .3,
              color: Colors.white.withValues(alpha: .58),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rankRow(dynamic player, int index) {
    final rate = (player.winRate * 100).round();

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 14,
      ),
      decoration: _surface(radius: 17),
      child: Row(
        children: [
          SizedBox(
            width: 25,
            child: Text(
              '${index + 1}'.padLeft(2, '0'),
              style: lNum(
                size: 12,
                color: _muted,
              ),
            ),
          ),
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: _sageSoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              player.emoji,
              style: const TextStyle(fontSize: 19),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  player.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LT.headline.copyWith(
                    color: _ink,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${player.games} игр · ${player.totalReps} повт. · пик ${player.bestRung}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LT.caption.copyWith(
                    color: _muted,
                    fontSize: 8.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${player.wins}',
                style: lNum(
                  size: 21,
                  color: _forest,
                ),
              ),
              Text(
                '$rate% WIN',
                style: lLabel(
                  size: 7,
                  color: _muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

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
  late final TabController _tabController;

  LadderExercise _chartExercise = LadderExercise.pullups;

  static const Color _bg = Color(0xFFF1EFE8);
  static const Color _paper = Color(0xFFFAF9F5);
  static const Color _ink = Color(0xFF191B1D);
  static const Color _muted = Color(0xFF858783);
  static const Color _line = Color(0xFFE0DED6);

  static const Color _red = Color(0xFFFF594D);
  static const Color _redSoft = Color(0xFFF8E5E1);

  static const Color _dark = Color(0xFF191D20);
  static const Color _darkLine = Color(0xFF383E42);

  static const Color _gold = Color(0xFFB88A42);
  static const Color _white = Color(0xFFF7F5EF);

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

  // ROOT

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LadderProvider>();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: _bg,
        systemNavigationBarColor: _bg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              _tabsBar(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _overview(provider),
                    _history(provider),
                    _ranking(provider),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // HEADER

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
      child: Row(
        children: [
          _roundButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.of(context).maybePop(),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _eyebrow('ZAL LIFE  /  PERFORMANCE DATA'),
                const SizedBox(height: 5),
                const Text(
                  'Твоя статистика',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 23,
                    height: 1.05,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                    color: _ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _roundButton(
            icon: Icons.add_rounded,
            dark: true,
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
    return Container(
      margin: const EdgeInsets.fromLTRB(22, 0, 22, 15),
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFE8E6DE),
        borderRadius: BorderRadius.circular(15),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: _dark,
          borderRadius: BorderRadius.circular(13),
        ),
        dividerColor: Colors.transparent,
        labelColor: _white,
        unselectedLabelColor: _muted,
        labelStyle: const TextStyle(
          fontFamily: 'Manrope',
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: .5,
        ),
        unselectedLabelStyle: const TextStyle(
          fontFamily: 'Manrope',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: .4,
        ),
        tabs: const [
          Tab(text: 'ОБЗОР'),
          Tab(text: 'ИСТОРИЯ'),
          Tab(text: 'РЕЙТИНГ'),
        ],
      ),
    );
  }

  Widget _roundButton({
    required IconData icon,
    required VoidCallback onTap,
    bool dark = false,
  }) {
    return Material(
      color: dark ? _dark : _paper,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 46,
          child: Icon(
            icon,
            size: 21,
            color: dark ? _white : _ink,
          ),
        ),
      ),
    );
  }

  // OVERVIEW

  Widget _overview(LadderProvider provider) {
    final sessions = provider.history();

    if (sessions.isEmpty) {
      return _emptyState(
        icon: Icons.stairs_rounded,
        title: 'Пока нет результатов',
        subtitle:
        'Первая лесенка станет отправной точкой твоей статистики. '
            'Начни тренировку и следи за своим прогрессом.',
        action: LadderGhostButton(
          label: 'Начать лесенку',
          icon: Icons.arrow_upward_rounded,
          onTap: () {
            ladderReplace(context, const LadderSetupScreen());
          },
          color: _red,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 5, 22, 38),
      physics: const BouncingScrollPhysics(),
      children: [
        _heroStats(provider),
        const SizedBox(height: 38),
        _sectionTitle(
          number: '01',
          title: 'Личные рекорды',
          subtitle: 'ТВОИ ЛУЧШИЕ ПОКАЗАТЕЛИ',
        ),
        const SizedBox(height: 20),
        _recordsList(provider),
        const SizedBox(height: 42),
        _sectionTitle(
          number: '02',
          title: 'Траектория роста',
          subtitle: 'ДИНАМИКА РЕЗУЛЬТАТОВ',
        ),
        const SizedBox(height: 20),
        _exerciseSelector(),
        const SizedBox(height: 18),
        _chart(provider),
        const SizedBox(height: 34),
        _bottomNote(),
      ],
    );
  }

  Widget _heroStats(LadderProvider provider) {
    final totalReps = provider.totalRepsAll;
    final weeklyReps = provider.repsInLastDays(7);
    final streak = provider.streakDays;
    final sessions = provider.history().length;

    return Container(
      decoration: BoxDecoration(
        color: _dark,
        borderRadius: BorderRadius.circular(25),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -44,
            top: -54,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .055),
                ),
              ),
            ),
          ),
          Positioned(
            right: -15,
            top: -25,
            child: Container(
              width: 125,
              height: 125,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .045),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 23, 22, 23),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _eyebrow(
                      'YOUR PERFORMANCE',
                      color: Colors.white.withValues(alpha: .52),
                    ),
                    const Spacer(),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: _red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'ALL TIME',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: Colors.white.withValues(alpha: .55),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 23),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _number(totalReps),
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 49,
                              height: .98,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -2.7,
                              color: _white,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'ПОВТОРЕНИЙ ВЫПОЛНЕНО',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: Colors.white.withValues(alpha: .48),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    _heroAccentMark(),
                  ],
                ),
                const SizedBox(height: 23),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: .12),
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(
                      child: _heroMetric(
                        value: _number(weeklyReps),
                        label: 'ЗА 7 ДНЕЙ',
                        icon: Icons.bolt_rounded,
                      ),
                    ),
                    _verticalDarkDivider(),
                    Expanded(
                      child: _heroMetric(
                        value: '$streak',
                        label: 'ДНЕЙ СЕРИИ',
                        icon: Icons.local_fire_department_rounded,
                      ),
                    ),
                    _verticalDarkDivider(),
                    Expanded(
                      child: _heroMetric(
                        value: '$sessions',
                        label: 'ТРЕНИРОВОК',
                        icon: Icons.stairs_rounded,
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

  Widget _heroAccentMark() {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        color: _red,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Icon(
        Icons.trending_up_rounded,
        size: 29,
        color: Colors.white,
      ),
    );
  }

  Widget _heroMetric({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: _red),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .65,
                  color: Colors.white.withValues(alpha: .48),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 23,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: _white,
          ),
        ),
      ],
    );
  }

  Widget _verticalDarkDivider() {
    return Container(
      width: 1,
      height: 39,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: Colors.white.withValues(alpha: .13),
    );
  }

  // PERSONAL RECORDS

  Widget _recordsList(LadderProvider provider) {
    return Column(
      children: LadderExercise.values.map((exercise) {
        return _recordRow(provider, exercise);
      }).toList(),
    );
  }

  Widget _recordRow(
      LadderProvider provider,
      LadderExercise exercise,
      ) {
    final stats = provider.statsFor(exercise);
    final color = exercise.accent;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 42,
                child: Text(
                  exercise.emoji,
                  style: const TextStyle(fontSize: 25),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.title,
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                        letterSpacing: -.3,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      stats.isEmpty
                          ? 'Пока нет тренировок'
                          : '${stats.sessions} тренировок  ·  '
                          '${_number(stats.totalReps)} повторений',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (stats.isEmpty)
                const Text(
                  '—',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: _muted,
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${stats.bestRung}',
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 29,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.3,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'РЕКОРД',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8,
                        color: _red,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        _recordRay(color: color),
      ],
    );
  }

  Widget _recordRay({required Color color}) {
    return SizedBox(
      height: 9,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _line.withValues(alpha: .65),
                  color.withValues(alpha: .65),
                  _line.withValues(alpha: .65),
                  Colors.transparent,
                ],
                stops: const [0, .28, .5, .72, 1],
              ),
            ),
          ),
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: _red,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _red.withValues(alpha: .25),
                  blurRadius: 5,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // EXERCISE SELECTOR

  Widget _exerciseSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: LadderExercise.values.map((exercise) {
          final selected = exercise == _chartExercise;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                if (_chartExercise == exercise) return;
                HapticFeedback.selectionClick();
                setState(() => _chartExercise = exercise);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: selected ? _dark : Colors.transparent,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: selected ? _dark : _line,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      exercise.emoji,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      exercise.title,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: selected ? _white : _muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // PROGRESS CHART
  //
  // Важное отличие от старой версии:
  // здесь нет AnimatedSwitcher, который убирал старый график
  // и показывал новый.
  //
  // Один и тот же экземпляр графика получает новые данные.
  // Внутренний AnimationController плавно перемещает точки
  // старой кривой в точки новой кривой.

  Widget _chart(LadderProvider provider) {
    final sessions = provider
        .history(exercise: _chartExercise, limit: 12)
        .reversed
        .toList();

    return _LadderMorphingChart(
      key: const ValueKey('ladder_morphing_chart'),
      sessions: sessions,
    );
  }

  Widget _bottomNote() {
    return Container(
      padding: const EdgeInsets.fromLTRB(17, 16, 17, 16),
      decoration: BoxDecoration(
        border: Border.all(color: _line),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.insights_rounded,
            size: 18,
            color: _red,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              'Каждая завершённая лесенка — часть твоей траектории. '
                  'Сравнивай результаты и отслеживай собственный рост.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                height: 1.55,
                fontWeight: FontWeight.w500,
                color: _ink.withValues(alpha: .65),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // HISTORY — TRAINING ARCHIVE

  Widget _history(LadderProvider provider) {
    final sessions = provider.history();

    if (sessions.isEmpty) {
      return _emptyState(
        icon: Icons.history_rounded,
        title: 'История пока пуста',
        subtitle: 'Здесь будут собраны все твои завершённые лесенки.',
        action: LadderGhostButton(
          label: 'Начать тренировку',
          icon: Icons.add_rounded,
          onTap: () {
            ladderReplace(context, const LadderSetupScreen());
          },
          color: _red,
        ),
      );
    }

    final best = sessions.fold<int>(
      0,
          (previous, session) =>
      session.peakRung > previous ? session.peakRung : previous,
    );

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.only(bottom: 25),
        child: _historyIntro(
          count: sessions.length,
          best: best,
        ),
      ),
    ];

    String? previousDay;

    for (final session in sessions) {
      final dayKey =
          '${session.createdAt.year}-${session.createdAt.month}-${session.createdAt.day}';

      if (dayKey != previousDay) {
        children.add(_historyDayMarker(session.createdAt));
        previousDay = dayKey;
      }

      children.add(_historySessionTile(provider, session));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 7, 22, 38),
      physics: const BouncingScrollPhysics(),
      children: children,
    );
  }

  Widget _historyIntro({
    required int count,
    required int best,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _eyebrow('TRAINING LOG  /  ARCHIVE'),
        const SizedBox(height: 8),
        const Text(
          'Все сессии',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 30,
            height: 1.05,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.3,
            color: _ink,
          ),
        ),
        const SizedBox(height: 19),
        Row(
          children: [
            _historySummary(
              value: '$count',
              label: 'ТРЕНИРОВОК',
            ),
            const SizedBox(width: 26),
            _historySummary(
              value: '$best',
              label: 'ЛУЧШАЯ СТУПЕНЬ',
            ),
          ],
        ),
      ],
    );
  }

  Widget _historySummary({
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 29,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.1,
              color: _ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: .75,
              color: _muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyDayMarker(DateTime date) {
    return Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 13),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: _red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            _historyDate(date),
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: .15,
              color: _ink,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 1,
              color: _line,
            ),
          ),
        ],
      ),
    );
  }

  Widget _historySessionTile(
      LadderProvider provider,
      LadderSession session,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 19),
      child: LadderPressable(
        onTap: () {
          ladderPush(
            context,
            LadderResultScreen(sessionId: session.id),
          );
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 25,
              child: Column(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(top: 7),
                    decoration: BoxDecoration(
                      color: _red.withValues(alpha: .9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _red.withValues(alpha: .18),
                          blurRadius: 7,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 93,
                    margin: const EdgeInsets.only(top: 7),
                    color: _line,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  session.exercise.emoji,
                                  style: const TextStyle(fontSize: 17),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    session.exercise.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Manrope',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: _ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _time(session.createdAt),
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 10,
                                color: _muted,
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
                            '${session.peakRung}',
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 29,
                              height: .95,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.2,
                              color: _red,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'СТУПЕНЬ',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .7,
                              color: _muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 5),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _confirmDelete(provider, session),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: Icon(
                            Icons.more_horiz_rounded,
                            color: _muted.withValues(alpha: .8),
                            size: 21,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Wrap(
                    spacing: 15,
                    runSpacing: 8,
                    children: [
                      _miniTag(
                        icon: Icons.repeat_rounded,
                        label: '${session.ownerReps} повт.',
                      ),
                      _miniTag(
                        icon: Icons.timer_outlined,
                        label: _duration(session.durationSec),
                      ),
                      _miniTag(
                        icon: session.isVersus
                            ? Icons.people_alt_outlined
                            : Icons.person_outline_rounded,
                        label: session.mode.title,
                      ),
                      if (session.fitnessLogId != null)
                        _miniTag(
                          icon: Icons.check_circle_outline_rounded,
                          label: 'В журнале',
                          color: const Color(0xFF6D9A77),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    height: 1,
                    color: _line.withValues(alpha: .8),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniTag({
    required IconData icon,
    required String label,
    Color color = _muted,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(
      LadderProvider provider,
      LadderSession session,
      ) async {
    HapticFeedback.selectionClick();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _paper,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Удалить тренировку?',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          content: Text(
            'Результат «${session.exercise.title}» будет удалён из истории.',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.5,
              color: _muted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'Отмена',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w700,
                  color: _muted,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text(
                'Удалить',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w800,
                  color: _red,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await provider.deleteSession(session.id);

      if (!mounted) return;
      HapticFeedback.mediumImpact();
    }
  }

  // RANKING — ATHLETE INDEX

  Widget _ranking(LadderProvider provider) {
    final ranks = provider.leaderboard();

    if (ranks.isEmpty) {
      return _emptyState(
        icon: Icons.emoji_events_outlined,
        title: 'Рейтинг пуст',
        subtitle:
        'Проведи несколько тренировок в режиме соревнования, '
            'чтобы здесь появились результаты игроков.',
        action: LadderGhostButton(
          label: 'Создать соревнование',
          icon: Icons.sports_martial_arts_rounded,
          onTap: () {
            ladderReplace(context, const LadderSetupScreen());
          },
          color: _red,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 7, 22, 38),
      physics: const BouncingScrollPhysics(),
      children: [
        _rankingIntro(ranks.length),
        const SizedBox(height: 25),
        _leaderCard(ranks.first),
        const SizedBox(height: 37),
        _sectionTitle(
          number: '01',
          title: 'Таблица лидеров',
          subtitle: 'ALL TIME PERFORMANCE',
        ),
        const SizedBox(height: 18),
        _rankingTableHeader(),
        ...ranks.asMap().entries.skip(1).map((entry) {
          return _rankRow(entry.key + 1, entry.value);
        }),
        const SizedBox(height: 22),
        _rankingFooter(),
      ],
    );
  }

  Widget _rankingIntro(int count) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _eyebrow('ZAL LIFE  /  COMPETITION'),
        const SizedBox(height: 8),
        const Text(
          'Рейтинг',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 31,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
            color: _ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '$count ${_plural(count, 'участник', 'участника', 'участников')} '
              'в таблице результатов',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: _muted,
          ),
        ),
      ],
    );
  }

  Widget _leaderCard(LadderRank leader) {
    return Container(
      decoration: BoxDecoration(
        color: _dark,
        borderRadius: BorderRadius.circular(25),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -44,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .06),
                ),
              ),
            ),
          ),
          Positioned(
            right: 18,
            bottom: -72,
            child: Container(
              width: 145,
              height: 145,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _red.withValues(alpha: .13),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 21, 21, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _gold.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.emoji_events_rounded,
                            size: 13,
                            color: Color(0xFFE3B866),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'TOP PERFORMER',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .9,
                              color: Color(0xFFE3B866),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      '#01',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _red,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Container(
                      width: 65,
                      height: 65,
                      decoration: BoxDecoration(
                        color: leader.color.withValues(alpha: .2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: leader.color.withValues(alpha: .55),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        leader.emoji,
                        style: const TextStyle(fontSize: 33),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            leader.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.8,
                              color: _white,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${leader.wins} побед  /  ${leader.games} игр',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: .5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 25),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: .13),
                ),
                const SizedBox(height: 19),
                Row(
                  children: [
                    Expanded(
                      child: _leaderMetric(
                        value: _number(leader.totalReps),
                        label: 'ПОВТОРЕНИЙ',
                      ),
                    ),
                    Expanded(
                      child: _leaderMetric(
                        value: '${leader.bestRung}',
                        label: 'РЕКОРД',
                      ),
                    ),
                    Expanded(
                      child: _leaderMetric(
                        value: '${(leader.winRate * 100).round()}%',
                        label: 'ПОБЕД',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                _leaderWinRate(leader.winRate),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _leaderMetric({
    required String value,
    required String label,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 22,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: _white,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 8,
            fontWeight: FontWeight.w800,
            letterSpacing: .65,
            color: Colors.white.withValues(alpha: .45),
          ),
        ),
      ],
    );
  }

  Widget _leaderWinRate(double rate) {
    final normalized = rate.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'ПОБЕДЫ',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: .8,
                color: Colors.white.withValues(alpha: .43),
              ),
            ),
            const Spacer(),
            Text(
              '${(normalized * 100).round()}%',
              style: const TextStyle(
                fontFamily: 'Manrope',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: _white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: normalized,
            minHeight: 4,
            backgroundColor: Colors.white.withValues(alpha: .12),
            valueColor: const AlwaysStoppedAnimation<Color>(_red),
          ),
        ),
      ],
    );
  }

  Widget _rankingTableHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 2, 11),
      child: Row(
        children: [
          const SizedBox(width: 36),
          const Expanded(
            child: Text(
              'УЧАСТНИК',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: .8,
                color: _muted,
              ),
            ),
          ),
          SizedBox(
            width: 54,
            child: Text(
              'ПОБЕДЫ',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: .5,
                color: _muted,
              ),
            ),
          ),
          SizedBox(
            width: 65,
            child: Text(
              'ПОВТОРЫ',
              textAlign: TextAlign.end,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: .5,
                color: _muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rankRow(int position, LadderRank player) {
    final isTopThree = position <= 3;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              SizedBox(
                width: 36,
                child: Text(
                  position.toString().padLeft(2, '0'),
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isTopThree ? _red : _muted,
                  ),
                ),
              ),
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: player.color.withValues(alpha: .13),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  player.emoji,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${player.games} игр  ·  рекорд ${player.bestRung}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 54,
                child: Text(
                  '${player.wins}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ),
              SizedBox(
                width: 65,
                child: Text(
                  _number(player.totalReps),
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          height: 1,
          color: _line.withValues(alpha: .8),
        ),
      ],
    );
  }

  Widget _rankingFooter() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: _muted.withValues(alpha: .8),
          ),
          const SizedBox(width: 7),
          const Flexible(
            child: Text(
              'Рейтинг основан на результатах сохранённых соревнований.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 9,
                height: 1.4,
                color: _muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // SHARED EDITORIAL COMPONENTS

  Widget _sectionTitle({
    required String number,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _red,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                subtitle,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: _muted,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 20,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.7,
                  color: _ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _eyebrow(
      String value, {
        Color color = _muted,
      }) {
    return Text(
      value,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 8,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.15,
        color: color,
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? action,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 20, 28, 40),
        child: LadderEmptyState(
          icon: icon,
          title: title,
          subtitle: subtitle,
          action: action,
        ),
      ),
    );
  }

  // FORMATTERS

  String _number(int value) {
    final source = value.toString();
    final buffer = StringBuffer();

    for (var i = 0; i < source.length; i++) {
      if (i > 0 && (source.length - i) % 3 == 0) {
        buffer.write(' ');
      }
      buffer.write(source[i]);
    }

    return buffer.toString();
  }

  String _shortDate(DateTime date) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'май', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
    ];

    return '${date.day} ${months[date.month - 1]}';
  }

  String _historyDate(DateTime date) {
    const months = [
      'ЯНВАРЯ', 'ФЕВРАЛЯ', 'МАРТА', 'АПРЕЛЯ',
      'МАЯ', 'ИЮНЯ', 'ИЮЛЯ', 'АВГУСТА',
      'СЕНТЯБРЯ', 'ОКТЯБРЯ', 'НОЯБРЯ', 'ДЕКАБРЯ',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _time(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  String _duration(int seconds) {
    if (seconds <= 0) return '—';

    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;

    if (minutes == 0) return '${remainingSeconds}с';
    if (remainingSeconds == 0) return '${minutes}м';

    return '${minutes}м ${remainingSeconds}с';
  }

  String _plural(
      int value,
      String one,
      String few,
      String many,
      ) {
    final mod100 = value % 100;
    final mod10 = value % 10;

    if (mod100 >= 11 && mod100 <= 14) return many;
    if (mod10 == 1) return one;
    if (mod10 >= 2 && mod10 <= 4) return few;

    return many;
  }
}

// ═══════════════════════════════════════════════════════════════════
// LADDER MORPHING CHART
//
// Отдельный StatefulWidget нужен, чтобы контроллер анимации жил
// независимо от перестройки родительского экрана.
//
// Все кривые приводятся к одинаковому количеству точек.
// Поэтому при смене упражнения fl_chart получает одинаковую
// структуру данных и не пересоздаёт линию с нуля.
// ═══════════════════════════════════════════════════════════════════

class _LadderMorphingChart extends StatefulWidget {
  const _LadderMorphingChart({
    super.key,
    required this.sessions,
  });

  final List<LadderSession> sessions;

  @override
  State<_LadderMorphingChart> createState() =>
      _LadderMorphingChartState();
}

class _LadderMorphingChartState extends State<_LadderMorphingChart>
    with SingleTickerProviderStateMixin {
  static const int _pointCount = 12;

  static const Color _paper = Color(0xFFFAF9F5);
  static const Color _ink = Color(0xFF191B1D);
  static const Color _muted = Color(0xFF858783);
  static const Color _line = Color(0xFFE0DED6);
  static const Color _red = Color(0xFFFF594D);
  static const Color _redSoft = Color(0xFFF8E5E1);

  late final AnimationController _controller;

  late List<FlSpot> _fromSpots;
  late List<FlSpot> _toSpots;

  late List<FlSpot> _currentSpots;

  double _chartMinY = 0;
  double _chartMaxY = 10;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );

    _toSpots = _createSpots(widget.sessions);
    _fromSpots = List<FlSpot>.from(_toSpots);
    _currentSpots = List<FlSpot>.from(_toSpots);

    _updateBounds(
      _fromSpots,
      _toSpots,
    );
  }

  @override
  void didUpdateWidget(covariant _LadderMorphingChart oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_sameSessions(oldWidget.sessions, widget.sessions)) {
      return;
    }

    // Сохраняем именно текущую визуальную форму.
    // Это важно, если пользователь быстро переключает упражнения
    // несколько раз подряд, пока предыдущая анимация ещё идёт.
    final current = _interpolatedSpots(_controller.value);

    final next = _createSpots(widget.sessions);

    _fromSpots = current;
    _toSpots = next;
    _currentSpots = List<FlSpot>.from(current);

    // Масштаб рассчитываем сразу по обеим кривым.
    // Поэтому при переходе не прыгает вертикальная ось.
    _updateBounds(
      _fromSpots,
      _toSpots,
    );

    _controller
      ..stop()
      ..value = 0
      ..forward();
  }

  bool _sameSessions(
      List<LadderSession> a,
      List<LadderSession> b,
      ) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;

    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].peakRung != b[i].peakRung ||
          a[i].createdAt != b[i].createdAt) {
        return false;
      }
    }

    return true;
  }

  // RESAMPLING

  // Приводит любое количество тренировок к 12 точкам.
  //
  // Например:
  // 3 тренировки  -> 12 точек
  // 7 тренировок  -> 12 точек
  // 12 тренировок -> 12 точек
  //
  // Это позволяет перемещать точки между упражнениями
  // без изменения структуры LineChartBarData.

  List<FlSpot> _createSpots(List<LadderSession> sessions) {
    if (sessions.isEmpty) {
      return List<FlSpot>.generate(
        _pointCount,
            (index) => FlSpot(index.toDouble(), 0),
      );
    }

    final values = sessions
        .map((session) => session.peakRung.toDouble())
        .toList();

    if (values.length == 1) {
      return List<FlSpot>.generate(
        _pointCount,
            (index) => FlSpot(
          index.toDouble(),
          values.first,
        ),
      );
    }

    final result = <FlSpot>[];

    for (var i = 0; i < _pointCount; i++) {
      final normalized = i / (_pointCount - 1);
      final sourcePosition = normalized * (values.length - 1);

      final leftIndex = sourcePosition.floor();
      final rightIndex = (leftIndex + 1).clamp(
        0,
        values.length - 1,
      );

      final localProgress = sourcePosition - leftIndex;

      final value = values[leftIndex] +
          (values[rightIndex] - values[leftIndex]) * localProgress;

      result.add(
        FlSpot(
          i.toDouble(),
          value,
        ),
      );
    }

    return result;
  }

  // INTERPOLATION

  List<FlSpot> _interpolatedSpots(double progress) {
    final t = Curves.easeInOutCubic.transform(
      progress.clamp(0.0, 1.0),
    );

    return List<FlSpot>.generate(
      _pointCount,
          (index) {
        final from = _fromSpots[index];
        final to = _toSpots[index];

        return FlSpot(
          from.x + (to.x - from.x) * t,
          from.y + (to.y - from.y) * t,
        );
      },
    );
  }

  void _updateBounds(
      List<FlSpot> from,
      List<FlSpot> to,
      ) {
    final values = <double>[
      ...from.map((spot) => spot.y),
      ...to.map((spot) => spot.y),
    ];

    final maxValue = values.reduce(
          (a, b) => a > b ? a : b,
    );

    final minValue = values.reduce(
          (a, b) => a < b ? a : b,
    );

    _chartMinY = (minValue - 1).clamp(0.0, double.infinity);
    _chartMaxY = maxValue + 2;

    if (_chartMaxY <= _chartMinY) {
      _chartMaxY = _chartMinY + 3;
    }

    // Не даём графику выглядеть слишком плоским,
    // когда значения почти не отличаются.
    if (_chartMaxY - _chartMinY < 4) {
      _chartMaxY = _chartMinY + 4;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // BUILD

  @override
  Widget build(BuildContext context) {
    final sessions = widget.sessions;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        _currentSpots = _interpolatedSpots(_controller.value);

        return _buildChartContent(
          sessions: sessions,
          spots: _currentSpots,
        );
      },
    );
  }

  Widget _buildChartContent({
    required List<LadderSession> sessions,
    required List<FlSpot> spots,
  }) {
    if (sessions.length < 2) {
      return _buildInsufficientState(
        spots: spots,
      );
    }

    final maxRung = sessions
        .map((session) => session.peakRung)
        .reduce((a, b) => a > b ? a : b);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _chartHeading(
          sessions: sessions,
          maxRung: maxRung,
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 225,
          width: double.infinity,
          child: _lineChart(
            sessions: sessions,
            spots: spots,
            maxRung: maxRung,
          ),
        ),
        const SizedBox(height: 7),
        _chartLegend(sessions.length),
      ],
    );
  }

  Widget _chartHeading({
    required List<LadderSession> sessions,
    required int maxRung,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Пиковая ступень',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${sessions.length} последних тренировок',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  color: _muted,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, .18),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: Text(
                '$maxRung',
                key: ValueKey(maxRung),
                style: const TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 36,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.7,
                  color: _red,
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'ЛИЧНЫЙ МАКСИМУМ',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: .7,
                color: _muted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _lineChart({
    required List<LadderSession> sessions,
    required List<FlSpot> spots,
    required int maxRung,
  }) {
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (_pointCount - 1).toDouble(),
        minY: _chartMinY,
        maxY: _chartMaxY,
        clipData: const FlClipData.all(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: _line.withValues(alpha: .85),
              strokeWidth: 1,
              dashArray: [3, 6],
            );
          },
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 25,
              interval: 1,
              getTitlesWidget: (value, meta) {
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  space: 7,
                  child: Text(
                    value.toInt().toString(),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: _muted,
                    ),
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: 2,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();

                if (index < 0 || index >= _pointCount) {
                  return const SizedBox.shrink();
                }

                final sessionIndex = _sessionIndexForPoint(
                  index,
                  sessions.length,
                );

                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  space: 9,
                  child: Text(
                    _shortDate(sessions[sessionIndex].createdAt),
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: _muted,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => const Color(0xFF191D20),
            tooltipRoundedRadius: 10,
            tooltipPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final pointIndex = spot.x.round().clamp(
                  0,
                  _pointCount - 1,
                );

                final sessionIndex = _sessionIndexForPoint(
                  pointIndex,
                  sessions.length,
                );

                return LineTooltipItem(
                  'Ступень ${sessions[sessionIndex].peakRung}',
                  const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                );
              }).toList();
            },
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            curveSmoothness: .34,
            preventCurveOverShooting: true,
            barWidth: 3.2,
            color: _red,
            isStrokeCapRound: true,
            isStrokeJoinRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, bar, index) {
                final isBest = spot.y >=
                    spots.map((item) => item.y).reduce(
                          (a, b) => a > b ? a : b,
                    ) -
                        .01;

                return FlDotCirclePainter(
                  radius: isBest ? 5 : 3.5,
                  color: _red,
                  strokeWidth: isBest ? 3 : 2,
                  strokeColor: _paper,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _red.withValues(alpha: .20),
                  _red.withValues(alpha: .075),
                  _red.withValues(alpha: .005),
                ],
                stops: const [0, .45, 1],
              ),
            ),
          ),
        ],
      ),

      // Анимацией управляем самостоятельно.
      // Встроенную анимацию fl_chart отключаем, чтобы она
      // не конфликтовала с перемещением наших точек.
      duration: Duration.zero,
    );
  }

  int _sessionIndexForPoint(
      int pointIndex,
      int sessionCount,
      ) {
    if (sessionCount <= 1) return 0;

    final normalized = pointIndex / (_pointCount - 1);
    final index = (normalized * (sessionCount - 1)).round();

    return index.clamp(0, sessionCount - 1);
  }

  Widget _chartLegend(int sessionCount) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 3,
          decoration: BoxDecoration(
            color: _red,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'Пиковая ступень',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: _muted,
          ),
        ),
        const Spacer(),
        Text(
          'ПОСЛЕДНИЕ $sessionCount',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 8,
            fontWeight: FontWeight.w800,
            letterSpacing: .7,
            color: _muted,
          ),
        ),
      ],
    );
  }

  Widget _buildInsufficientState({
    required List<FlSpot> spots,
  }) {
    return Column(
      children: [
        SizedBox(
          height: 100,
          width: double.infinity,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (_pointCount - 1).toDouble(),
              minY: _chartMinY,
              maxY: _chartMaxY,
              clipData: const FlClipData.all(),
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(
                show: false,
              ),
              borderData: FlBorderData(show: false),
              lineTouchData: const LineTouchData(
                enabled: false,
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: .34,
                  preventCurveOverShooting: true,
                  barWidth: 3,
                  color: _red.withValues(alpha: .65),
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _red.withValues(alpha: .12),
                        _red.withValues(alpha: .005),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            duration: Duration.zero,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: _redSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.show_chart_rounded,
            color: _red,
            size: 23,
          ),
        ),
        const SizedBox(height: 13),
        const Text(
          'Нужна дистанция',
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Проведи ещё одну тренировку, чтобы увидеть динамику.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            height: 1.5,
            color: _muted,
          ),
        ),
      ],
    );
  }

  String _shortDate(DateTime date) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'май', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
    ];

    return '${date.day} ${months[date.month - 1]}';
  }
}
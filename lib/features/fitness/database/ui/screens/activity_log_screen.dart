// features/fitness/database/ui/screens/activity_log_screen.dart
//
// ZAL LIFE — ACTIVITY LOG (EDITORIAL)
// Светлая и тёмная редакционная подача: свободная композиция, крупная
// типографика, мягкие поверхности и сдержанные акценты. Вся логика журнала
// сохранена. Палитра берётся из глобального ZalThemeProvider через фасад Zal.

import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'package:zal_life/theme/zal_theme.dart';
import 'package:zal_life/features/fitness/providers/pedometer_provider.dart'
    show StepDay, Achievement;

// ─────────────────────────────────────────────────────────────────────────────
// DESIGN SYSTEM — Activity Log (Proxy to Global Theme)
// ─────────────────────────────────────────────────────────────────────────────

class _Zal {
  static Color get canvas   => Zal.canvas;
  static Color get paper    => Zal.paper;
  static Color get paperAlt => Zal.paperAlt;
  static Color get ink      => Zal.ink;
  static Color get muted    => Zal.muted;
  static Color get line     => Zal.line;
  static Color get track    => Zal.track;
  static Color get forest   => Zal.forest;
  static Color get lime     => Zal.lime;
  static Color get sage     => Zal.sage;
  static Color get sageSoft => Zal.sageSoft;
  static Color get rose     => Zal.rose;
  static Color get peach    => Zal.peach;
  static Color get blue     => Zal.blue;
  static Color get yellow   => Zal.yellow;
  static Color get yellowSoft => Zal.yellowSoft;
}

// ─────────────────────────────────────────────────────────────────────────────
// TYPOGRAPHY — Dynamic getters for theme reactivity
// ─────────────────────────────────────────────────────────────────────────────

class _T {
  static TextStyle get title => GoogleFonts.manrope(
    fontSize: 27,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.1,
    height: 1.05,
    color: _Zal.ink,
  );
  static TextStyle get title2 => GoogleFonts.manrope(
    fontSize: 21,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.7,
    color: _Zal.ink,
  );
  static TextStyle get title3 => GoogleFonts.manrope(
    fontSize: 18,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.45,
    color: _Zal.ink,
  );
  static TextStyle get headline => GoogleFonts.manrope(
    fontSize: 15,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.25,
    color: _Zal.ink,
  );
  static TextStyle get body => GoogleFonts.inter(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: _Zal.ink,
  );
  static TextStyle get caption => GoogleFonts.inter(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: _Zal.ink,
  );
  static TextStyle get caption2 => GoogleFonts.inter(
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    color: _Zal.muted,
  );
  static TextStyle get overline => GoogleFonts.inter(
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 1.35,
    color: _Zal.muted,
  );
  static TextStyle get number => GoogleFonts.manrope(
    fontWeight: FontWeight.w800,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class ActivityLogScreen extends StatefulWidget {
  final List<StepDay> history;
  final List<Achievement> achievements;
  final int goal;
  final int currentStreak;
  final int level;
  final int achievementPoints;
  final double levelProgress;
  final double heightCm;
  final double weightKg;
  final Color accentColor;
  final int initialTab;

  const ActivityLogScreen({
    super.key,
    required this.history,
    required this.achievements,
    required this.goal,
    this.currentStreak = 0,
    this.level = 1,
    this.achievementPoints = 0,
    this.levelProgress = 0,
    this.heightCm = 175,
    this.weightKg = 70,
    this.accentColor = const Color(0xFFE57154),
    this.initialTab = 0,
  });

  @override
  State<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends State<ActivityLogScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    final index = widget.initialTab.clamp(0, 2);
    _tabController = TabController(length: 3, vsync: this, initialIndex: index);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ── Calculations ──────────────────────────────────────────────────────────

  double _km(int steps) => steps * widget.heightCm * 0.415 / 100000;
  double _kcal(int steps) => steps * widget.weightKg * 0.0005;

  List<StepDay> get _sortedHistory {
    final list = List<StepDay>.from(widget.history);
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  int get _totalSteps =>
      widget.history.fold<int>(0, (sum, day) => sum + day.steps);
  double get _totalKm => _km(_totalSteps);
  double get _totalKcal => _kcal(_totalSteps);
  int get _activeDays => widget.history.where((day) => day.steps > 0).length;

  StepDay? get _bestDay {
    StepDay? best;
    for (final day in widget.history) {
      if (day.steps > 0 && (best == null || day.steps > best.steps)) {
        best = day;
      }
    }
    return best;
  }

  int get _longestStreak {
    final list = List<StepDay>.from(widget.history)
      ..sort((a, b) => a.date.compareTo(b.date));
    var best = 0;
    var current = 0;
    for (final day in list) {
      if (day.steps >= widget.goal) {
        current++;
        if (current > best) best = current;
      } else {
        current = 0;
      }
    }
    return best;
  }

  int get _bestWeek {
    final list = List<StepDay>.from(widget.history)
      ..sort((a, b) => a.date.compareTo(b.date));
    if (list.isEmpty) return 0;
    if (list.length <= 7) {
      return list.fold<int>(0, (sum, day) => sum + day.steps);
    }
    var best = 0;
    for (var i = 0; i + 7 <= list.length; i++) {
      var sum = 0;
      for (var j = i; j < i + 7; j++) {
        sum += list[j].steps;
      }
      if (sum > best) best = sum;
    }
    return best;
  }

  int get _averagePerActiveDay =>
      _activeDays > 0 ? (_totalSteps / _activeDays).round() : 0;

  // ── Achievement groups ───────────────────────────────────────────────────

  List<Achievement> get _dailyAch => widget.achievements
      .where((a) =>
  !a.id.startsWith('streak_') &&
      !a.id.startsWith('dist_') &&
      a.id != 'marathon' &&
      !a.id.startsWith('steps_') &&
      !a.id.startsWith('cal_'))
      .toList();

  List<Achievement> get _streakAch =>
      widget.achievements.where((a) => a.id.startsWith('streak_')).toList();

  List<Achievement> get _distanceAch => widget.achievements
      .where((a) => a.id.startsWith('dist_') || a.id == 'marathon')
      .toList();

  List<Achievement> get _totalAch => widget.achievements
      .where((a) => a.id.startsWith('steps_') || a.id.startsWith('cal_'))
      .toList();

  // ── Main layout ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // 🆕 Подписка на глобальную тему — пересборка при переключении.
    context.watch<ZalThemeProvider>();

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _appBar(),
            _tabBar(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildHistoryTab(),
                  _buildAchievementsTab(),
                  _buildRecordsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          _circleBtn(
            Icons.arrow_back_rounded,
                () => Navigator.pop(context),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Журнал', style: _T.title),
                const SizedBox(height: 4),
                Text(
                  'ИСТОРИЯ  ·  ДОСТИЖЕНИЯ  ·  РЕКОРДЫ',
                  style: _T.overline.copyWith(fontSize: 8.5, letterSpacing: 1.05),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: _Zal.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.directions_walk_rounded, size: 14, color: _Zal.sage),
                const SizedBox(width: 6),
                Text(
                  _fmtSteps(_totalSteps),
                  style: _T.number.copyWith(
                    fontSize: 12,
                    color: _Zal.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _circleBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: _Zal.paper,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _Zal.line),
          ),
          child: Icon(icon, color: _Zal.ink, size: 18),
        ),
      ),
    );
  }

  Widget _tabBar() {
    return Container(
      height: 48,
      margin: const EdgeInsets.fromLTRB(20, 2, 20, 14),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _Zal.track,
        borderRadius: BorderRadius.circular(30),
      ),
      child: TabBar(
        controller: _tabController,
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          color: _Zal.forest,
          borderRadius: BorderRadius.circular(25),
        ),
        labelColor: Zal.isDark ? _Zal.lime : Colors.white,
        unselectedLabelColor: _Zal.muted,
        labelStyle: _T.caption2.copyWith(
          color: Zal.isDark ? _Zal.lime : Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
        unselectedLabelStyle: _T.caption2.copyWith(fontSize: 11),
        tabs: const [
          Tab(height: 40, text: 'История'),
          Tab(height: 40, text: 'Награды'),
          Tab(height: 40, text: 'Рекорды'),
        ],
      ),
    );
  }

  // ── Tab 1: history ───────────────────────────────────────────────────────

  Widget _buildHistoryTab() {
    final sorted = _sortedHistory;
    if (sorted.isEmpty) {
      return _emptyState(
        icon: Icons.directions_walk_rounded,
        title: 'История пуста',
        subtitle: 'Начните ходить — дни появятся здесь',
      );
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 30),
      children: [
        _historySummary(),
        const SizedBox(height: 25),
        _sectionHeading('ВАШИ ДНИ', '${sorted.length} записей'),
        const SizedBox(height: 12),
        ...sorted.map(_dayCard),
      ],
    );
  }

  Widget _historySummary() {
    return Container(
      padding: const EdgeInsets.fromLTRB(17, 18, 17, 17),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: _Zal.line.withOpacity(0.75)),
        boxShadow: [
          BoxShadow(
            color: Zal.cardShadow,
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ЗА ВСЁ ВРЕМЯ', style: _T.overline),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  Icons.directions_walk_rounded,
                  _fmtSteps(_totalSteps),
                  'шагов',
                  _Zal.blue,
                ),
              ),
              _summaryDivider(),
              Expanded(
                child: _summaryItem(
                  Icons.route_rounded,
                  _totalKm.toStringAsFixed(1),
                  'километров',
                  _Zal.sage,
                ),
              ),
              _summaryDivider(),
              Expanded(
                child: _summaryItem(
                  Icons.calendar_today_rounded,
                  '$_activeDays',
                  'активных дней',
                  _Zal.peach,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryDivider() => Container(width: 1, height: 52, color: _Zal.line);

  Widget _summaryItem(
      IconData icon, String value, String label, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(height: 9),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: _T.number.copyWith(
              fontSize: 19,
              letterSpacing: -0.7,
              color: _Zal.ink,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _T.caption2.copyWith(fontSize: 9),
        ),
      ],
    );
  }

  Widget _sectionHeading(String title, String trailing) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(title, style: _T.overline.copyWith(color: _Zal.forest)),
        const Spacer(),
        Text(trailing, style: _T.caption2),
      ],
    );
  }

  Widget _dayCard(StepDay day) {
    final isToday = _isToday(day.date);
    final reached = day.steps >= widget.goal;
    final progress =
    widget.goal > 0 ? (day.steps / widget.goal).clamp(0.0, 1.0) : 0.0;
    final km = _km(day.steps);
    final kcal = _kcal(day.steps);

    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isToday ? _Zal.sage.withOpacity(0.55) : _Zal.line,
          ),
        ),
        child: Row(
          children: [
            _dateTile(day.date, isToday),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _fmtSteps(day.steps),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _T.number.copyWith(
                            color: _Zal.ink,
                            fontSize: 18,
                            letterSpacing: -0.45,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text('шагов', style: _T.caption2),
                      const Spacer(),
                      if (isToday)
                        _smallPill('СЕГОДНЯ', _Zal.sageSoft, _Zal.sage)
                      else if (reached)
                        Icon(Icons.check_circle_rounded,
                            color: _Zal.sage, size: 17),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${km.toStringAsFixed(2)} км  ·  ${kcal.round()} ккал',
                    style: _T.caption2.copyWith(fontSize: 10),
                  ),
                  const SizedBox(height: 11),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: _Zal.track,
                      valueColor: AlwaysStoppedAnimation(
                        reached ? _Zal.sage : _Zal.forest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateTile(DateTime date, bool isToday) {
    return Container(
      width: 54,
      height: 58,
      decoration: BoxDecoration(
        color: isToday ? _Zal.sageSoft : _Zal.canvas,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _weekdayShort(date),
            style: _T.overline.copyWith(
              color: isToday ? _Zal.sage : _Zal.muted,
              fontSize: 8,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            '${date.day}',
            style: _T.number.copyWith(
              color: _Zal.ink,
              fontSize: 21,
              height: 1.05,
            ),
          ),
          Text(
            _monthShort(date.month),
            style: _T.caption2.copyWith(fontSize: 8),
          ),
        ],
      ),
    );
  }

  Widget _smallPill(String text, Color background, Color foreground) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: _T.overline.copyWith(
          color: foreground,
          fontSize: 8,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  // ── Tab 2: achievements ───────────────────────────────────────────────────

  Widget _buildAchievementsTab() {
    final unlocked = widget.achievements.where((a) => a.unlocked).length;
    final total = widget.achievements.length;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 30),
      children: [
        _achievementsSummary(unlocked, total),
        const SizedBox(height: 25),
        if (_dailyAch.isNotEmpty) ...[
          _categoryLabel('ДНЕВНЫЕ', Icons.today_rounded),
          const SizedBox(height: 11),
          ..._dailyAch.map(_achievementCard),
          const SizedBox(height: 19),
        ],
        if (_streakAch.isNotEmpty) ...[
          _categoryLabel('СЕРИИ', Icons.repeat_rounded),
          const SizedBox(height: 11),
          ..._streakAch.map(_achievementCard),
          const SizedBox(height: 19),
        ],
        if (_distanceAch.isNotEmpty) ...[
          _categoryLabel('ДИСТАНЦИЯ', Icons.route_rounded),
          const SizedBox(height: 11),
          ..._distanceAch.map(_achievementCard),
          const SizedBox(height: 19),
        ],
        if (_totalAch.isNotEmpty) ...[
          _categoryLabel('ВСЕГО', Icons.trending_up_rounded),
          const SizedBox(height: 11),
          ..._totalAch.map(_achievementCard),
        ],
        if (widget.achievements.isEmpty)
          _emptyState(
            icon: Icons.workspace_premium_outlined,
            title: 'Наград пока нет',
            subtitle: 'Продолжайте двигаться — первые достижения уже впереди',
          ),
      ],
    );
  }

  Widget _achievementsSummary(int unlocked, int total) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: _Zal.forest,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 49,
                height: 49,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${widget.level}',
                  style: _T.number.copyWith(
                    color: _Zal.lime,
                    fontSize: 25,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ВАШ УРОВЕНЬ',
                      style: _T.overline.copyWith(
                        color: _Zal.lime,
                        fontSize: 9,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$unlocked из $total наград открыто',
                      style: _T.headline.copyWith(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${widget.achievementPoints} AP',
                  style: _T.caption2.copyWith(
                    color: _Zal.lime,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: widget.levelProgress.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: Colors.white.withOpacity(0.14),
                    valueColor: AlwaysStoppedAnimation(_Zal.lime),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '${(widget.levelProgress.clamp(0.0, 1.0) * 100).round()}%',
                style: _T.number.copyWith(
                  color: Colors.white,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _categoryLabel(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _Zal.sage, size: 16),
        const SizedBox(width: 8),
        Text(
          text,
          style: _T.overline.copyWith(
            color: _Zal.forest,
            fontSize: 10,
          ),
        ),
      ],
    );
  }

  Widget _achievementCard(Achievement achievement) {
    final unlocked = achievement.unlocked;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          children: [
            Container(
              width: 47,
              height: 47,
              decoration: BoxDecoration(
                color: unlocked ? _Zal.yellowSoft : _Zal.canvas,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Opacity(
                opacity: unlocked ? 1 : 0.38,
                child: Text(
                  achievement.emoji,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    achievement.title,
                    style: _T.body.copyWith(
                      fontWeight: FontWeight.w700,
                      color: unlocked ? _Zal.ink : _Zal.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    achievement.description,
                    style: _T.caption2.copyWith(height: 1.35),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              unlocked
                  ? Icons.check_circle_rounded
                  : Icons.lock_outline_rounded,
              color: unlocked ? _Zal.sage : _Zal.muted.withOpacity(0.55),
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  // ── Tab 3: records ────────────────────────────────────────────────────────

  Widget _buildRecordsTab() {
    if (_totalSteps == 0) {
      return _emptyState(
        icon: Icons.stars_rounded,
        title: 'Рекордов пока нет',
        subtitle: 'Первые достижения появятся\nпосле прогулок',
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 30),
      children: [
        _recordsHero(),
        const SizedBox(height: 24),
        _sectionHeading('ВАША СТАТИСТИКА', 'ЛИЧНЫЕ ПОКАЗАТЕЛИ'),
        const SizedBox(height: 12),
        if (_bestDay != null)
          _recordCard(
            title: 'Лучший день',
            value: '${_fmtSteps(_bestDay!.steps)} шагов',
            subtitle:
            '${_fmtDate(_bestDay!.date)} · ${_km(_bestDay!.steps).toStringAsFixed(1)} км',
            icon: Icons.emoji_events_rounded,
            color: _Zal.yellow,
            isTop: true,
          ),
        if (_longestStreak > 0)
          _recordCard(
            title: 'Самая длинная серия',
            value: '$_longestStreak ${_daysWord(_longestStreak)}',
            subtitle: 'Подряд с целью ${_fmtSteps(widget.goal)}',
            icon: Icons.local_fire_department_rounded,
            color: _Zal.rose,
          ),
        if (widget.currentStreak > 0)
          _recordCard(
            title: 'Текущая серия',
            value: '${widget.currentStreak} ${_daysWord(widget.currentStreak)}',
            subtitle: 'Прямо сейчас',
            icon: Icons.bolt_rounded,
            color: _Zal.peach,
          ),
        if (_bestWeek > 0)
          _recordCard(
            title: 'Лучшая неделя',
            value: '${_fmtSteps(_bestWeek)} шагов',
            subtitle: '${_km(_bestWeek).toStringAsFixed(1)} км за 7 дней',
            icon: Icons.date_range_rounded,
            color: _Zal.blue,
          ),
        _recordCard(
          title: 'Всего пройдено',
          value: '${_fmtSteps(_totalSteps)} шагов',
          subtitle:
          '${_totalKm.toStringAsFixed(1)} км · ${_totalKcal.round()} ккал',
          icon: Icons.stars_rounded,
          color: _Zal.sage,
        ),
        _recordCard(
          title: 'Средний день',
          value: '${_fmtSteps(_averagePerActiveDay)} шагов',
          subtitle: 'Среди $_activeDays ${_daysWord(_activeDays)} активности',
          icon: Icons.analytics_rounded,
          color: _Zal.sage,
        ),
        _recordCard(
          title: 'Активных дней',
          value: '$_activeDays',
          subtitle: 'С хотя бы одним шагом',
          icon: Icons.calendar_month_rounded,
          color: _Zal.blue,
        ),
      ],
    );
  }

  Widget _recordsHero() {
    final best = _bestDay;
    if (best == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 21),
      decoration: BoxDecoration(
        color: _Zal.forest,
        borderRadius: BorderRadius.circular(27),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  color: _Zal.lime,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ЛИЧНЫЙ РЕКОРД',
                      style: _T.overline.copyWith(
                        color: _Zal.lime,
                        fontSize: 9,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _fmtDate(best.date),
                      style: _T.caption2.copyWith(
                        color: Colors.white.withOpacity(0.65),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.north_east_rounded,
                  color: Colors.white54, size: 18),
            ],
          ),
          const SizedBox(height: 23),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _fmtSteps(best.steps),
                    style: _T.number.copyWith(
                      color: Colors.white,
                      fontSize: 43,
                      letterSpacing: -2,
                      height: 0.95,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'шагов',
                  style: _T.caption.copyWith(
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            '${_km(best.steps).toStringAsFixed(2)} км   ·   ${_kcal(best.steps).round()} ккал',
            style: _T.caption2.copyWith(
              color: Colors.white.withOpacity(0.68),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    bool isTop = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: _Zal.line),
        ),
        child: Row(
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          style: _T.caption.copyWith(
                            color: _Zal.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      if (isTop) ...[
                        const SizedBox(width: 5),
                        const Text('👑', style: TextStyle(fontSize: 11)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: _T.headline.copyWith(
                      color: _Zal.ink,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: _T.caption2.copyWith(fontSize: 9.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_outward_rounded,
                size: 15, color: _Zal.muted.withOpacity(0.55)),
          ],
        ),
      ),
    );
  }

  // ── Empty state ───────────────────────────────────────────────────────────

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.line),
              ),
              child: Icon(icon, size: 35, color: _Zal.sage),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: _T.title3.copyWith(fontSize: 19),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: _T.caption.copyWith(height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  String _weekdayShort(DateTime date) {
    const weekdays = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
    return weekdays[date.weekday - 1];
  }

  String _monthShort(int month) {
    const months = [
      'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек',
    ];
    return months[month - 1];
  }

  String _monthFull(int month) {
    const months = [
      'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
      'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
    ];
    return months[month - 1];
  }

  String _fmtDate(DateTime date) => '${date.day} ${_monthFull(date.month)}';

  String _daysWord(int value) {
    final mod100 = value % 100;
    if (mod100 >= 11 && mod100 <= 14) return 'дней';
    final mod10 = value % 10;
    if (mod10 == 1) return 'день';
    if (mod10 >= 2 && mod10 <= 4) return 'дня';
    return 'дней';
  }

  String _fmtSteps(int value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(2)}M';
    }
    if (value >= 100000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    if (value < 1000) return '$value';

    final string = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < string.length; i++) {
      if (i > 0 && (string.length - i) % 3 == 0) buffer.write(' ');
      buffer.write(string[i]);
    }
    return buffer.toString();
  }
}
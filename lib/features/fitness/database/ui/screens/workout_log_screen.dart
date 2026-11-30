// features/fitness/database/ui/screens/workout_log_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного экрана сохранена полностью.
// — Визуальный язык приведён к эталону HomeScreen / FitnessDashboard:
//   палитра _Zal, Manrope + Inter, тёмные карточки, editorial-заголовки.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../nutrition/providers/nutrition_provider.dart';
import '../../../../nutrition/models/nutrition_models.dart';
import '../../../../nutrition/ui/screens/fuel_dashboard_screen.dart';
import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/helpers.dart';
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

class _T {
  static TextStyle title1 = GoogleFonts.manrope(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      color: _Zal.ink);
  static TextStyle title2 = GoogleFonts.manrope(
      fontSize: 20,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.6,
      color: _Zal.ink);
  static TextStyle headline = GoogleFonts.manrope(
      fontSize: 16, fontWeight: FontWeight.w800, color: _Zal.ink);
  static TextStyle body = GoogleFonts.inter(
      fontSize: 14, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle caption = GoogleFonts.inter(
      fontSize: 12, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle overline = GoogleFonts.inter(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.4,
      color: _Zal.muted);
  static TextStyle number = GoogleFonts.manrope(
      fontWeight: FontWeight.w800,
      fontFeatures: const [FontFeature.tabularFigures()]);
}

class _AppImg extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? fallback;
  const _AppImg({this.path, this.fit = BoxFit.cover, this.fallback});

  @override
  Widget build(BuildContext context) {
    final p = path;
    final fb = fallback ?? const SizedBox.shrink();
    if (p == null || p.isEmpty) return fb;
    if (p.startsWith('assets/')) {
      return Image.asset(p, fit: fit, errorBuilder: (_, __, ___) => fb);
    }
    if (p.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: p,
        fit: fit,
        placeholder: (_, __) => fb,
        errorWidget: (_, __, ___) => fb,
      );
    }
    return Image.file(File(p), fit: fit, errorBuilder: (_, __, ___) => fb);
  }
}

// ═══════════════════════════════════════════════════════════════════
//  SCREEN
// ═══════════════════════════════════════════════════════════════════
class WorkoutLogScreen extends StatefulWidget {
  final bool isDark;
  const WorkoutLogScreen({super.key, this.isDark = true});

  @override
  State<WorkoutLogScreen> createState() => _WorkoutLogScreenState();
}

class _WorkoutLogScreenState extends State<WorkoutLogScreen>
    with TickerProviderStateMixin {
  DateTime _selectedMonth = DateTime.now();
  DateTime? _selectedDate;

  NutritionProvider? _nutritionProvider;
  Future<NutritionProvider>? _nutritionFuture;

  final List<String> _moodEmojis = [
    '😫', '😩', '😐', '🙂', '😊', '😁', '🤩', '🔥', '💪', '🚀'
  ];
  final List<String> _emptyStateQuotes = [
    'Каждый день — новая возможность',
    'Сегодня ты можешь всё',
    'Начни с малого',
    'Прогресс начинается с шага',
    'Верь в себя',
  ];

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  final Map<String, bool> _expandedCards = {};

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<NutritionProvider> _getNutritionProvider() {
    _nutritionFuture ??= _initNutritionProvider();
    return _nutritionFuture!;
  }

  Future<NutritionProvider> _initNutritionProvider() async {
    if (_nutritionProvider != null) return _nutritionProvider!;
    _nutritionProvider = NutritionProvider();
    await _nutritionProvider!.init();
    return _nutritionProvider!;
  }

  // ============================================================
  //  EXERCISE THUMBNAIL
  // ============================================================
  Widget _buildExThumb(String? url,
      {required double size,
        required double radius,
        required Color accent,
        required String fallbackEmoji}) {
    final hasImage = url != null && url.isNotEmpty;
    final Widget fallback =
    Text(fallbackEmoji, style: TextStyle(fontSize: size * 0.46));

    Widget imageWidget() {
      if (!hasImage) return fallback;
      if (url!.startsWith('assets/')) {
        return Image.asset(url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => fallback);
      }
      if (url.startsWith('http')) {
        return CachedNetworkImage(
            imageUrl: url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(color: _Zal.forest2),
            errorWidget: (_, __, ___) => fallback);
      }
      return Image.file(File(url),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallback);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _Zal.forest2,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: _Zal.line),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: imageWidget(),
    );
  }

  // ============================================================
  //  METRIC HELPERS
  // ============================================================
  ({String label, String value, IconData icon, Color color}) _metricPrimaryBadge(
      WorkoutLog log) {
    final kg = log.metricValue('kg');
    final km = log.metricValue('km');
    final rounds = log.metricValue('rounds');
    final sec = log.metricValue('sec');

    if (km > 0)
      return (
      label: 'км',
      value: km.toStringAsFixed(km >= 10 ? 0 : 2),
      icon: Icons.directions_run_rounded,
      color: _Zal.blue
      );
    if (rounds > 0)
      return (
      label: 'раунд',
      value: rounds.toStringAsFixed(0),
      icon: Icons.sports_mma_rounded,
      color: _Zal.peach
      );
    if (kg > 0)
      return (
      label: 'кг',
      value: kg.toStringAsFixed(0),
      icon: Icons.fitness_center_rounded,
      color: _Zal.rose
      );
    if (sec > 0)
      return (
      label: 'сек',
      value: sec.toStringAsFixed(0),
      icon: Icons.timer_rounded,
      color: _Zal.limeDark
      );
    return (
    label: '—',
    value: '0',
    icon: Icons.remove_rounded,
    color: _Zal.muted
    );
  }

  List<({String label, String value, IconData icon, Color color})>
  _metricBadges(WorkoutLog log) {
    final result = <({String label, String value, IconData icon, Color color})>[];
    final kg = log.metricValue('kg');
    final km = log.metricValue('km');
    final sec = log.metricValue('sec');
    final rounds = log.metricValue('rounds');
    final punches = log.metricValue('punches');
    final kcal = log.metricValue('kcal');
    final reps = log.metricValue('reps');

    if (kg > 0)
      result.add((
      label: 'кг',
      value: kg.toStringAsFixed(0),
      icon: Icons.fitness_center_rounded,
      color: _Zal.rose
      ));
    if (km > 0)
      result.add((
      label: 'км',
      value: km.toStringAsFixed(km >= 10 ? 1 : 2),
      icon: Icons.directions_run_rounded,
      color: _Zal.blue
      ));
    if (rounds > 0)
      result.add((
      label: 'раунд',
      value: rounds.toStringAsFixed(0),
      icon: Icons.sports_mma_rounded,
      color: _Zal.peach
      ));
    if (sec > 0)
      result.add((
      label: 'сек',
      value: sec.toStringAsFixed(0),
      icon: Icons.timer_rounded,
      color: _Zal.limeDark
      ));
    if (punches > 0)
      result.add((
      label: 'удар',
      value: punches.toStringAsFixed(0),
      icon: Icons.sports_mma_rounded,
      color: _Zal.rose
      ));
    if (kcal > 0)
      result.add((
      label: 'ккал',
      value: kcal.toStringAsFixed(0),
      icon: Icons.local_fire_department_rounded,
      color: _Zal.peach
      ));
    if (reps > 0 && kg == 0)
      result.add((
      label: 'повт',
      value: reps.toStringAsFixed(0),
      icon: Icons.repeat_rounded,
      color: _Zal.yellow
      ));
    return result;
  }

  ExerciseFormat _resolveFormat(WorkoutExercise we, FitnessProvider provider) {
    final ex = provider.exercises.firstWhere((e) => e.id == we.exerciseId,
        orElse: () => Exercise(id: '', name: ''));
    return FitnessHelpers.resolveFormat(we, ex.id.isEmpty ? null : ex);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FitnessProvider>();
    final logs = _getLogsForMonth(provider);

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildHeader(provider),
              _buildMonthNavigator(),
              Expanded(child: _buildCalendarGrid(logs)),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================================
  // HEADER
  // =====================================================================
  Widget _buildHeader(FitnessProvider provider) {
    final monthLogs = _getLogsForMonth(provider);
    final completedCount =
        monthLogs.where((l) => l.status == WorkoutDayStatus.completed).length;
    final totalWorkouts = monthLogs.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: _Zal.paper,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.line)),
              child: const Icon(Icons.chevron_left_rounded,
                  color: _Zal.ink, size: 22),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ЖУРНАЛ',
                    style: _T.overline.copyWith(color: _Zal.limeDark)),
                const SizedBox(height: 2),
                Text('Тренировки', style: _T.title2),
              ],
            ),
          ),
          if (totalWorkouts > 0)
            Container(
              padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                  color: _Zal.limeDark.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _Zal.limeDark.withOpacity(0.3))),
              child: Text('$completedCount/$totalWorkouts',
                  style: _T.number.copyWith(
                      fontSize: 12, color: _Zal.limeDark)),
            ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () async {
              final nutrition = await _getNutritionProvider();
              if (!mounted) return;
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider.value(
                          value: nutrition,
                          child: const FuelDashboardScreen(isDark: true))));
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: _Zal.paper,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.line)),
              child: const Icon(Icons.restaurant_rounded,
                  color: _Zal.sage, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // MONTH NAVIGATOR
  // =====================================================================
  Widget _buildMonthNavigator() {
    const monthNames = [
      'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
      'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь'
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(() => _selectedMonth =
                DateTime(_selectedMonth.year, _selectedMonth.month - 1)),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _Zal.line)),
              child: const Icon(Icons.chevron_left_rounded,
                  color: _Zal.muted, size: 22),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => _showMonthPicker(context),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                    color: _Zal.paper,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _Zal.line)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                        '${monthNames[_selectedMonth.month - 1]} ${_selectedMonth.year}',
                        style: _T.headline.copyWith(fontSize: 14)),
                    const SizedBox(width: 6),
                    const Icon(Icons.keyboard_arrow_down_rounded,
                        color: _Zal.muted, size: 20),
                  ],
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() => _selectedMonth =
                DateTime(_selectedMonth.year, _selectedMonth.month + 1)),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _Zal.line)),
              child: const Icon(Icons.chevron_right_rounded,
                  color: _Zal.muted, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // CALENDAR GRID
  // =====================================================================
  Widget _buildCalendarGrid(List<WorkoutLog> monthLogs) {
    final daysInMonth =
        DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    final firstWeekday =
        DateTime(_selectedMonth.year, _selectedMonth.month, 1).weekday;

    final Map<int, List<WorkoutLog>> logsByDay = {};
    for (final log in monthLogs) {
      logsByDay[log.date.day] = [...logsByDay[log.date.day] ?? [], log];
    }

    const dayNames = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final today = DateTime.now();
    final isCurrentMonth = _selectedMonth.year == today.year &&
        _selectedMonth.month == today.month;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      child: Column(
        children: [
          Row(
            children: dayNames
                .map((day) => Expanded(
                child: Center(
                    child: Text(day,
                        style: _T.overline.copyWith(
                            fontSize: 10, color: _Zal.muted)))))
                .toList(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 320,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  childAspectRatio: 1.0),
              itemCount: firstWeekday - 1 + daysInMonth,
              itemBuilder: (context, index) {
                if (index < firstWeekday - 1) return const SizedBox();
                final day = index - (firstWeekday - 2);
                final dayLogs = logsByDay[day] ?? [];
                final isToday = isCurrentMonth && day == today.day;
                final isSelected = _selectedDate != null &&
                    _selectedDate!.year == _selectedMonth.year &&
                    _selectedDate!.month == _selectedMonth.month &&
                    _selectedDate!.day == day;

                final hasCompleted =
                dayLogs.any((l) => l.status == WorkoutDayStatus.completed);
                final hasSkipped =
                dayLogs.any((l) => l.status == WorkoutDayStatus.skipped);
                final hasLogs = dayLogs.isNotEmpty;

                Color statusColor;
                if (hasCompleted && hasSkipped)
                  statusColor = _Zal.peach;
                else if (hasCompleted)
                  statusColor = _Zal.limeDark;
                else if (hasSkipped)
                  statusColor = _Zal.rose;
                else
                  statusColor = _Zal.muted;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedDate =
                          DateTime(_selectedMonth.year, _selectedMonth.month, day);
                      _openSheet();
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _Zal.peachSoft
                          : (hasLogs
                          ? statusColor.withOpacity(0.08)
                          : _Zal.paper),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: isSelected
                              ? _Zal.peach
                              : (isToday
                              ? _Zal.peach.withOpacity(0.55)
                              : (hasLogs
                              ? statusColor.withOpacity(0.25)
                              : _Zal.line)),
                          width: isToday && !isSelected ? 1.2 : 1),
                    ),
                    child: Stack(
                      children: [
                        Center(
                            child: Text('$day',
                                style: _T.number.copyWith(
                                    fontSize: 14,
                                    color: isSelected
                                        ? _Zal.peach
                                        : (hasLogs ? statusColor : _Zal.ink)))),
                        if (hasLogs)
                          Positioned(
                            bottom: 6,
                            left: 0,
                            right: 0,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _dot(isSelected
                                    ? _Zal.peach
                                    : (hasCompleted
                                    ? _Zal.limeDark
                                    : (hasSkipped ? _Zal.rose : _Zal.muted))),
                                if (dayLogs.length > 1) ...[
                                  const SizedBox(width: 3),
                                  _dot(isSelected
                                      ? _Zal.peach.withOpacity(0.6)
                                      : _Zal.muted)
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendItem(_Zal.limeDark, 'Выполнено'),
              const SizedBox(width: 16),
              _buildLegendItem(_Zal.rose, 'Пропущено'),
              const SizedBox(width: 16),
              _buildLegendItem(_Zal.peach, 'Смешанный'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dot(Color color) => Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle));

  Widget _buildLegendItem(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: _T.caption.copyWith(color: _Zal.muted)),
    ],
  );

  // =====================================================================
  // 🚀 ULTRA-RESPONSIVE BOTTOM SHEET
  // =====================================================================
  void _openSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.50,
        minChildSize: 0.50,
        maxChildSize: 0.85,
        snap: true,
        snapSizes: const [0.50, 0.85],
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: _Zal.canvas,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: _Zal.line, width: 1),
            ),
            child: Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    width: double.infinity,
                    child: Column(
                      children: [
                        Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                                color: _Zal.line,
                                borderRadius: BorderRadius.circular(2))),
                        const SizedBox(height: 6),
                        Text('Потяните вверх',
                            style: _T.caption.copyWith(color: _Zal.muted)),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                            color: _Zal.peachSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _Zal.peach.withOpacity(0.3))),
                        alignment: Alignment.center,
                        child: const Icon(Icons.calendar_today_rounded,
                            color: _Zal.peach, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _selectedDate != null
                              ? _formatDateFull(_selectedDate!)
                              : 'Выберите день',
                          style: _T.headline.copyWith(fontSize: 16),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                              color: _Zal.paper,
                              shape: BoxShape.circle,
                              border: Border.all(color: _Zal.line)),
                          child: const Icon(Icons.close_rounded,
                              color: _Zal.ink, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: _Zal.line),
                Expanded(child: _buildSheetContent(scrollController)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSheetContent(ScrollController scrollController) {
    if (_selectedDate == null) {
      return Center(
          child: Text('Нажмите на день',
              style: _T.body.copyWith(color: _Zal.muted)));
    }

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        _getDaySteps(
            'stats_${_selectedDate!.year}_${_selectedDate!.month}_${_selectedDate!.day}'),
        _getNutritionProvider()
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
              child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(_Zal.limeDark)));
        }
        final stepsData = snapshot.data![0] as Map<String, int>;
        final nutrition = snapshot.data![1] as NutritionProvider;
        final provider = context.read<FitnessProvider>();

        final steps = stepsData['steps'] ?? 0;
        final distanceKm = (steps * 0.75) / 1000.0;
        final stepsCalories = (steps * 0.04).round();
        final nutritionSummary = nutrition.getSummaryForDate(_selectedDate!);
        final nutritionGoals = nutrition.getGoalsForDate(_selectedDate!);
        final logs = provider.getLogsForDate(_selectedDate!);

        final dayWellbeing = provider.wellbeingNotes
            .where((n) =>
        n.date.year == _selectedDate!.year &&
            n.date.month == _selectedDate!.month &&
            n.date.day == _selectedDate!.day)
            .toList();
        final dayPhotos = provider.photos
            .where((p) =>
        p.date.year == _selectedDate!.year &&
            p.date.month == _selectedDate!.month &&
            p.date.day == _selectedDate!.day)
            .toList();

        final hasAnyData = logs.isNotEmpty ||
            steps > 0 ||
            nutritionSummary.entriesCount > 0 ||
            dayWellbeing.isNotEmpty ||
            dayPhotos.isNotEmpty;
        if (!hasAnyData) return _buildEmptyDayState(_selectedDate!);

        final totalExercises =
        logs.fold(0, (sum, l) => sum + l.exercisesLog.length);
        final completedCount =
            logs.where((l) => l.status == WorkoutDayStatus.completed).length;

        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          physics: const BouncingScrollPhysics(),
          children: [
            _buildDaySummary(logs, completedCount, totalExercises, steps,
                distanceKm, stepsCalories, nutritionSummary, nutritionGoals, nutrition),
            if (dayWellbeing.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildDayWellbeingCard(dayWellbeing.first)
            ],
            if (dayPhotos.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildDayPhotosGrid(dayPhotos)
            ],
            if (logs.isNotEmpty) ...[
              const SizedBox(height: 20),
              _buildSectionLabel('Тренировки', logs.length),
              const SizedBox(height: 8),
              ...logs.map((log) => _buildLogCard(log, provider)),
            ],
            const SizedBox(height: 40),
          ],
        );
      },
    );
  }

  // =====================================================================
  // DAY CONTENT WIDGETS
  // =====================================================================
  Widget _buildSectionLabel(String label, int count) {
    return Row(
      children: [
        Text(label, style: _T.headline.copyWith(fontSize: 16)),
        const SizedBox(width: 8),
        Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
                color: _Zal.forest2,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: _Zal.line)),
            child: Text('$count',
                style: _T.number.copyWith(
                    fontSize: 11, color: _Zal.muted))),
      ],
    );
  }

  Widget _buildEmptyDayState(DateTime date) {
    final quote = _emptyStateQuotes[date.day % _emptyStateQuotes.length];
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                    color: _Zal.paper,
                    shape: BoxShape.circle,
                    border: Border.all(color: _Zal.line)),
                child: const Icon(Icons.self_improvement_rounded,
                    size: 28, color: _Zal.muted)),
            const SizedBox(height: 16),
            Text('Пустой день', style: _T.title2.copyWith(fontSize: 18)),
            const SizedBox(height: 6),
            Text(quote,
                textAlign: TextAlign.center,
                style: _T.body.copyWith(color: _Zal.muted, height: 1.4)),
          ],
        ),
      ),
    );
  }

  Widget _buildDayWellbeingCard(WellbeingNote note) {
    final energyEmoji = note.energyLevel >= 1 && note.energyLevel <= 10
        ? _moodEmojis[note.energyLevel - 1]
        : '🙂';
    final sleepEmoji = note.sleepQuality >= 1 && note.sleepQuality <= 10
        ? _moodEmojis[note.sleepQuality - 1]
        : '🙂';
    final motivationEmoji =
    note.motivationLevel >= 1 && note.motivationLevel <= 10
        ? _moodEmojis[note.motivationLevel - 1]
        : '🙂';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                      color: _Zal.sageSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _Zal.sage.withOpacity(0.3))),
                  alignment: Alignment.center,
                  child: const Icon(Icons.favorite_rounded,
                      color: _Zal.sage, size: 14)),
              const SizedBox(width: 10),
              Text('Самочувствие', style: _T.headline.copyWith(fontSize: 14)),
              const Spacer(),
              Text(
                  '${note.date.hour}:${note.date.minute.toString().padLeft(2, '0')}',
                  style: _T.caption.copyWith(color: _Zal.muted)),
            ],
          ),
          const SizedBox(height: 14),
          Row(children: [
            _buildMoodStat(energyEmoji, 'Энергия', note.energyLevel),
            _buildMoodStat(sleepEmoji, 'Сон', note.sleepQuality),
            _buildMoodStat(motivationEmoji, 'Мотив', note.motivationLevel)
          ]),
          if (note.painAreas.isNotEmpty &&
              !note.painAreas.contains('Нет болей')) ...[
            const SizedBox(height: 14),
            Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                    color: _Zal.peachSoft,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _Zal.peach.withOpacity(0.3))),
                child: Row(children: [
                  const Icon(Icons.healing_rounded,
                      color: _Zal.peach, size: 14),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text('Боли: ${note.painAreas.join(" · ")}',
                          style: _T.caption.copyWith(
                              color: _Zal.peach,
                              fontWeight: FontWeight.w600))),
                ])),
          ],
          if (note.notes != null && note.notes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(note.notes!,
                style: _T.body.copyWith(
                    fontStyle: FontStyle.italic, color: _Zal.muted, height: 1.4),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ],
        ],
      ),
    );
  }

  Widget _buildMoodStat(String emoji, String label, int value) {
    final color = value <= 3
        ? _Zal.rose
        : (value <= 5
        ? _Zal.peach
        : (value <= 7 ? _Zal.sage : _Zal.limeDark));
    return Expanded(
      child: Column(
        children: [
          Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withOpacity(0.25))),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 20))),
          const SizedBox(height: 6),
          Text('$value/10',
              style: _T.number.copyWith(fontSize: 13, color: color)),
          const SizedBox(height: 2),
          Text(label, style: _T.caption.copyWith(color: _Zal.muted)),
        ],
      ),
    );
  }

  Widget _buildDayPhotosGrid(List<FitnessPhoto> photos) {
    final display = photos.take(4).toList();
    final remaining = photos.length - display.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                      color: _Zal.roseSoft,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _Zal.rose.withOpacity(0.3))),
                  alignment: Alignment.center,
                  child: const Icon(Icons.photo_camera_rounded,
                      color: _Zal.rose, size: 14)),
              const SizedBox(width: 10),
              Text('Фото дня', style: _T.headline.copyWith(fontSize: 14)),
              const Spacer(),
              Text('${photos.length}',
                  style: _T.number.copyWith(
                      fontSize: 12, color: _Zal.muted)),
            ],
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: display.length == 1 ? 1 : 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: display.length == 1 ? 1.8 : 1.0),
            itemCount: display.length,
            itemBuilder: (context, index) =>
                _buildSmallPhotoTile(display[index]),
          ),
          if (remaining > 0)
            Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Center(
                    child: Text('+ ещё $remaining',
                        style: _T.caption.copyWith(color: _Zal.muted)))),
        ],
      ),
    );
  }

  Widget _buildSmallPhotoTile(FitnessPhoto photo) {
    final file = File(photo.imageUrl);
    final hasFile = file.existsSync();
    return GestureDetector(
      onTap: () {
        if (hasFile) _showFullScreenPhoto(context, file);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            hasFile
                ? Image.file(file, fit: BoxFit.cover)
                : Container(
                color: _Zal.forest2,
                child: const Icon(Icons.broken_image_rounded,
                    color: _Zal.muted, size: 24)),
            if (photo.label != null && photo.label!.isNotEmpty)
              Positioned(
                bottom: 6,
                left: 6,
                right: 6,
                child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(6)),
                    child: Text(photo.label!,
                        style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDaySummary(
      List<WorkoutLog> logs,
      int completed,
      int totalExercises,
      int steps,
      double distanceKm,
      int calories,
      DailyNutritionSummary nutrition,
      NutritionGoals goals,
      NutritionProvider nutritionProvider) {
    final hasNutrition = nutrition.entriesCount > 0;
    final hasWorkouts = logs.isNotEmpty;
    final totalKg = logs.fold<double>(0, (s, l) => s + l.metricValue('kg'));
    final totalKm = logs.fold<double>(0, (s, l) => s + l.metricValue('km'));
    final totalSec = logs.fold<double>(0, (s, l) => s + l.metricValue('sec'));
    final totalRounds =
    logs.fold<double>(0, (s, l) => s + l.metricValue('rounds'));
    final dominant = _dominantDayMetric(
        kg: totalKg, km: totalKm, sec: totalSec, rounds: totalRounds);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                    color: _Zal.peachSoft,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _Zal.peach.withOpacity(0.3))),
                alignment: Alignment.center,
                child: const Icon(Icons.insights_rounded,
                    color: _Zal.peach, size: 14)),
            const SizedBox(width: 10),
            Text('Сводка дня', style: _T.headline.copyWith(fontSize: 14))
          ]),
          const SizedBox(height: 14),
          Row(children: [
            _buildSummaryItem(Icons.directions_walk_rounded, '$steps',
                'шагов', _Zal.blue),
            _divider(),
            _buildSummaryItem(Icons.straighten_rounded,
                distanceKm.toStringAsFixed(1), 'км', _Zal.sage),
            _divider(),
            _buildSummaryItem(Icons.local_fire_department_rounded,
                '$calories', 'ккал', _Zal.peach)
          ]),
          if (hasWorkouts) ...[
            const SizedBox(height: 14),
            Container(height: 1, color: _Zal.line),
            const SizedBox(height: 14),
            Row(children: [
              _buildSummaryItem(Icons.fitness_center_rounded, '${logs.length}',
                  'трен.', _Zal.rose),
              _divider(),
              _buildSummaryItem(Icons.check_circle_rounded, '$completed',
                  'готово', _Zal.limeDark),
              _divider(),
              _buildSummaryItem(
                  dominant.icon, dominant.value, dominant.label, dominant.color),
              _divider(),
              _buildSummaryItem(
                  Icons.repeat_rounded, '$totalExercises', 'упр', _Zal.peach)
            ]),
          ],
          if (hasNutrition) ...[
            const SizedBox(height: 14),
            Container(height: 1, color: _Zal.line),
            const SizedBox(height: 14),
            _buildCompactNutrition(nutrition, goals),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ChangeNotifierProvider.value(
                            value: nutritionProvider,
                            child: const FuelDashboardScreen(isDark: true))));
              },
              child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                      color: _Zal.sage.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _Zal.sage.withOpacity(0.3))),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Подробнее о питании',
                            style: _T.caption.copyWith(
                                color: _Zal.sage,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded,
                            size: 14, color: _Zal.sage)
                      ])),
            ),
          ],
        ],
      ),
    );
  }

  ({IconData icon, String value, String label, Color color})
  _dominantDayMetric(
      {required double kg,
        required double km,
        required double sec,
        required double rounds}) {
    if (km > 0)
      return (
      icon: Icons.directions_run_rounded,
      value: km.toStringAsFixed(km >= 10 ? 0 : 2),
      label: 'км',
      color: _Zal.blue
      );
    if (rounds > 0)
      return (
      icon: Icons.sports_mma_rounded,
      value: rounds.toStringAsFixed(0),
      label: 'раунд',
      color: _Zal.peach
      );
    if (kg > 0)
      return (
      icon: Icons.fitness_center_rounded,
      value: kg.toStringAsFixed(0),
      label: 'кг',
      color: _Zal.rose
      );
    if (sec > 0)
      return (
      icon: Icons.timer_rounded,
      value: sec.toStringAsFixed(0),
      label: 'сек',
      color: _Zal.limeDark
      );
    return (
    icon: Icons.fitness_center_rounded,
    value: '0',
    label: 'кг',
    color: _Zal.muted
    );
  }

  Widget _divider() => Container(width: 1, height: 36, color: _Zal.line);

  Widget _buildSummaryItem(
      IconData icon, String value, String label, Color color) {
    return Expanded(
        child: Column(children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 6),
          Text(value,
              style: _T.number.copyWith(fontSize: 15, color: _Zal.ink)),
          const SizedBox(height: 2),
          Text(label, style: _T.caption.copyWith(fontSize: 10, color: _Zal.muted))
        ]));
  }

  Widget _buildCompactNutrition(
      DailyNutritionSummary summary, NutritionGoals goals) {
    final calPercent = summary.percentOf(goals);
    final pPercent = summary.proteinPercentOf(goals);
    final fPercent = summary.fatPercentOf(goals);
    final cPercent = summary.carbsPercentOf(goals);

    return Row(
      children: [
        SizedBox(
          width: 60,
          height: 60,
          child: Stack(alignment: Alignment.center, children: [
            SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                    value: calPercent.clamp(0, 1),
                    strokeWidth: 6,
                    backgroundColor: _Zal.line,
                    valueColor: AlwaysStoppedAnimation(
                        calPercent > 1 ? _Zal.peach : _Zal.sage))),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('${summary.calories.round()}',
                  style: _T.number.copyWith(fontSize: 14, color: _Zal.ink)),
              Text('ккал',
                  style: _T.caption.copyWith(fontSize: 9, color: _Zal.muted))
            ]),
          ]),
        ),
        const SizedBox(width: 14),
        Expanded(
            child: Column(children: [
              _buildSmallMacro('Б', summary.protein, goals.protein, pPercent, _Zal.limeDark),
              const SizedBox(height: 6),
              _buildSmallMacro('Ж', summary.fat, goals.fat, fPercent, _Zal.rose),
              const SizedBox(height: 6),
              _buildSmallMacro('У', summary.carbs, goals.carbs, cPercent, _Zal.peach)
            ])),
      ],
    );
  }

  Widget _buildSmallMacro(String label, double current, double goal,
      double percent, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 16,
          child: Text(label,
              style: _T.caption.copyWith(
                  color: color, fontWeight: FontWeight.w700)),
        ),
        Expanded(
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 4,
                decoration: BoxDecoration(
                  color: _Zal.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              FractionallySizedBox(
                widthFactor: percent.clamp(0.0, 1.0),
                alignment: Alignment.centerLeft,
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text('${current.round()}/${goal.round()}',
            style: _T.caption.copyWith(fontSize: 10, color: _Zal.muted)),
      ],
    );
  }

  // =====================================================================
  // LOG CARD
  // =====================================================================
  Widget _buildLogCard(WorkoutLog log, FitnessProvider provider) {
    final isCompleted = log.status == WorkoutDayStatus.completed;
    final cardKey = log.id;
    final accent = isCompleted ? _Zal.limeDark : _Zal.rose;
    _expandedCards.putIfAbsent(cardKey, () => false);
    final primary = _metricPrimaryBadge(log);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _Zal.line)),
      child: Column(
        children: [
          GestureDetector(
            onTap: () =>
                setState(() => _expandedCards[cardKey] = !(_expandedCards[cardKey] ?? false)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  _buildLogCardLeading(log, provider, accent, isCompleted),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isCompleted ? 'Тренировка' : 'Пропущено',
                            style: _T.headline.copyWith(fontSize: 14)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                                '${log.date.hour}:${log.date.minute.toString().padLeft(2, '0')}',
                                style: _T.caption.copyWith(color: _Zal.muted)),
                            if (isCompleted) ...[
                              const SizedBox(width: 6),
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: primary.color.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(color: primary.color.withOpacity(0.3))),
                                  child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(primary.icon,
                                            size: 10, color: primary.color),
                                        const SizedBox(width: 3),
                                        Text('${primary.value} ${primary.label}',
                                            style: _T.caption.copyWith(
                                                color: primary.color,
                                                fontWeight: FontWeight.w700))
                                      ])),
                            ],
                            if (log.exercisesLog.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: _Zal.sage.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(5),
                                      border: Border.all(color: _Zal.sage.withOpacity(0.3))),
                                  child: Text('${log.exercisesLog.length} упр',
                                      style: _T.caption.copyWith(
                                          color: _Zal.sage,
                                          fontWeight: FontWeight.w700))),
                            ],
                          ],
                        ),
                        if (log.comment != null && log.comment!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(log.comment!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _T.caption.copyWith(
                                  fontStyle: FontStyle.italic,
                                  color: _Zal.muted))
                        ],
                      ],
                    ),
                  ),
                  AnimatedRotation(
                      duration: const Duration(milliseconds: 300),
                      turns: (_expandedCards[cardKey] ?? false) ? 0.5 : 0,
                      child: const Icon(Icons.keyboard_arrow_down_rounded,
                          color: _Zal.muted, size: 20)),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: _buildExpandedContent(log, provider)),
            crossFadeState: (_expandedCards[cardKey] ?? false)
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
          ),
        ],
      ),
    );
  }

  Widget _buildLogCardLeading(
      WorkoutLog log, FitnessProvider provider, Color accent, bool isCompleted) {
    if (isCompleted && log.exercisesLog.isNotEmpty) {
      final first = log.exercisesLog.first;
      final exData = provider.exercises.firstWhere((e) => e.id == first.exerciseId,
          orElse: () => Exercise(id: '', name: ''));
      if (exData.id.isNotEmpty) {
        return _buildExThumb(exData.imageUrl,
            size: 40,
            radius: 11,
            accent: accent,
            fallbackEmoji: exData.exerciseType.emoji);
      }
    }
    return Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
            color: accent.withOpacity(0.12),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: accent.withOpacity(0.3))),
        alignment: Alignment.center,
        child: Icon(
            isCompleted ? Icons.fitness_center_rounded : Icons.cancel_rounded,
            color: accent,
            size: 18));
  }

  Widget _buildExpandedContent(WorkoutLog log, FitnessProvider provider) {
    if (log.status != WorkoutDayStatus.completed) {
      return _buildSkippedContent(log, provider);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildDetailedStats(log),
        const SizedBox(height: 10),
        _buildLogMetricsRow(log),
        const SizedBox(height: 14),
        if (log.moodEnergy != null || log.moodNotes != null) ...[
          _buildMoodSection(log),
          const SizedBox(height: 14)
        ],
        if (log.workoutPhotoPath != null &&
            File(log.workoutPhotoPath!).existsSync()) ...[
          _buildWorkoutPhoto(log),
          const SizedBox(height: 14)
        ],
        if (log.exercisesLog.isNotEmpty) ...[
          Text('Упражнения', style: _T.headline.copyWith(fontSize: 13)),
          const SizedBox(height: 10),
          ...log.exercisesLog.asMap().entries.map((entry) {
            final exercise = entry.value;
            final exerciseData = provider.exercises.firstWhere(
                    (e) => e.id == exercise.exerciseId,
                orElse: () => Exercise(id: '', name: 'Удалено'));
            return _buildExerciseTile(exercise, exerciseData, provider);
          }),
        ],
        const SizedBox(height: 10),
        _buildCommentField(log, provider),
      ],
    );
  }

  Widget _buildSkippedContent(WorkoutLog log, FitnessProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: _Zal.forest2,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _Zal.line)),
            child: Row(children: [
              const Icon(Icons.info_outline_rounded,
                  color: _Zal.muted, size: 16),
              const SizedBox(width: 10),
              Text('Тренировка была пропущена',
                  style: _T.body.copyWith(color: _Zal.ink))
            ])),
        const SizedBox(height: 10),
        _buildCommentField(log, provider),
      ],
    );
  }

  Widget _buildDetailedStats(WorkoutLog log) {
    final duration = log.duration;
    final hours = duration?.inHours ?? 0;
    final minutes = duration?.inMinutes.remainder(60) ?? 0;
    final primary = _metricPrimaryBadge(log);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _Zal.line)),
      child: Row(children: [
        _buildDetailStat(
            Icons.timer_rounded,
            hours > 0 ? '${hours}ч ${minutes}м' : '${minutes}м',
            'время',
            _Zal.sage),
        _statDivider(),
        _buildDetailStat(
            Icons.speed_rounded,
            log.avgRpe != null ? log.avgRpe!.toStringAsFixed(1) : '--',
            'RPE',
            _Zal.rose),
        _statDivider(),
        _buildDetailStat(Icons.fitness_center_rounded,
            '${log.exercisesLog.length}', 'упр', _Zal.limeDark),
        _statDivider(),
        _buildDetailStat(
            primary.icon, primary.value, primary.label, primary.color)
      ]),
    );
  }

  Widget _statDivider() => Container(width: 1, height: 34, color: _Zal.line);

  Widget _buildDetailStat(
      IconData icon, String value, String label, Color color) {
    return Expanded(
        child: Column(children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 6),
          Text(value,
              style: _T.number.copyWith(fontSize: 13, color: _Zal.ink)),
          const SizedBox(height: 2),
          Text(label, style: _T.caption.copyWith(fontSize: 10, color: _Zal.muted))
        ]));
  }

  Widget _buildLogMetricsRow(WorkoutLog log) {
    final badges = _metricBadges(log);
    if (badges.isEmpty) return const SizedBox.shrink();
    return Wrap(
        spacing: 6,
        runSpacing: 6,
        children: badges
            .map((b) => Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: b.color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: b.color.withOpacity(0.3))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(b.icon, size: 12, color: b.color),
              const SizedBox(width: 5),
              Text(b.value,
                  style: _T.number.copyWith(
                      fontSize: 12, color: b.color)),
              const SizedBox(width: 3),
              Text(b.label,
                  style: _T.caption.copyWith(
                      fontSize: 10, color: b.color.withOpacity(0.8)))
            ])))
            .toList());
  }

  Widget _buildExerciseTile(
      WorkoutExercise exercise, Exercise exerciseData, FitnessProvider provider) {
    final completedSets =
    exercise.sets.where((s) => s.status == SetStatus.completed).toList();
    final accent = exerciseData.muscleGroups.isNotEmpty
        ? exerciseData.muscleGroups.first.color
        : _Zal.peach;
    final format = _resolveFormat(exercise, provider);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _Zal.forest2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _Zal.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildExThumb(exerciseData.imageUrl,
                  size: 32,
                  radius: 9,
                  accent: accent,
                  fallbackEmoji: exerciseData.exerciseType.emoji),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(exerciseData.name,
                            style: _T.headline.copyWith(fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 3),
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: _Zal.line)),
                            child: Text('${format.emoji} ${format.shortName}',
                                style: _T.caption.copyWith(color: _Zal.muted)))
                      ])),
              Text('${completedSets.length} подх',
                  style: _T.caption.copyWith(color: _Zal.muted)),
            ],
          ),
          if (completedSets.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
                spacing: 6,
                runSpacing: 6,
                children: completedSets.map((set) {
                  final displayText =
                  FitnessHelpers.formatSetForDisplay(set, format);
                  return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: _Zal.line)),
                      child: Text(displayText,
                          style: _T.number.copyWith(
                              fontSize: 11, color: _Zal.ink)));
                }).toList()),
          ],
        ],
      ),
    );
  }

  Widget _buildMoodSection(WorkoutLog log) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _Zal.roseSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _Zal.rose.withOpacity(0.3))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.mood_rounded, color: _Zal.rose, size: 14),
            const SizedBox(width: 6),
            Text('Настроение',
                style: _T.caption.copyWith(
                    color: _Zal.rose, fontWeight: FontWeight.w700))
          ]),
          const SizedBox(height: 14),
          Row(children: [
            if (log.moodEnergy != null)
              _buildMoodChip('⚡', 'энергия', log.moodEnergy!),
            if (log.moodSleep != null)
              _buildMoodChip('😴', 'сон', log.moodSleep!),
            if (log.moodMotivation != null)
              _buildMoodChip('🎯', 'мотив', log.moodMotivation!)
          ]),
          if (log.moodNotes != null && log.moodNotes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(log.moodNotes!,
                style: _T.body.copyWith(
                    fontStyle: FontStyle.italic,
                    color: _Zal.muted,
                    height: 1.4))
          ],
        ],
      ),
    );
  }

  Widget _buildMoodChip(String emoji, String label, int value) {
    final color = value <= 3
        ? _Zal.rose
        : (value <= 5
        ? _Zal.peach
        : (value <= 7 ? _Zal.sage : _Zal.limeDark));
    return Expanded(
        child: Column(children: [
          Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  shape: BoxShape.circle,
                  border: Border.all(color: color.withOpacity(0.3))),
              alignment: Alignment.center,
              child: Text(emoji, style: const TextStyle(fontSize: 16))),
          const SizedBox(height: 5),
          Text('$value/10',
              style: _T.number.copyWith(fontSize: 12, color: color)),
          const SizedBox(height: 2),
          Text(label, style: _T.caption.copyWith(fontSize: 10, color: _Zal.muted))
        ]));
  }

  Widget _buildWorkoutPhoto(WorkoutLog log) {
    final file = File(log.workoutPhotoPath!);
    return GestureDetector(
      onTap: () {
        if (file.existsSync()) _showFullScreenPhoto(context, file);
      },
      child: Container(
        height: 170,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _Zal.line)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              file.existsSync()
                  ? Image.file(file, fit: BoxFit.cover)
                  : Container(
                  color: _Zal.forest2,
                  child: const Center(
                      child: Icon(Icons.broken_image_rounded,
                          color: _Zal.muted, size: 32))),
              Positioned(
                  bottom: 10,
                  right: 10,
                  child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(8)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.fullscreen_rounded,
                            color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        Text('Открыть',
                            style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w500))
                      ]))),
            ],
          ),
        ),
      ),
    );
  }

  void _showFullScreenPhoto(BuildContext context, File file) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: Stack(
              children: [
                Center(
                  child: InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Image.file(file, fit: BoxFit.contain),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 16,
                  child: GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ],
            ), // Закрывает Stack
          ),   // Закрывает SafeArea
        ),     // Закрывает Scaffold
      ),       // Закрывает MaterialPageRoute
    );         // Закрывает Navigator.push
  }

  Widget _buildCommentField(WorkoutLog log, FitnessProvider provider) {
    final isCompleted = log.status == WorkoutDayStatus.completed;
    return TextField(
      style: _T.body.copyWith(color: _Zal.ink),
      maxLines: 2,
      cursorColor: _Zal.limeDark,
      decoration: InputDecoration(
        hintText:
        isCompleted ? 'Добавить комментарий…' : 'Почему пропустили?',
        hintStyle: _T.caption.copyWith(color: _Zal.muted),
        filled: true,
        fillColor: _Zal.forest2,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: _Zal.limeDark, width: 1.2)),
        contentPadding: const EdgeInsets.all(14),
        prefixIcon:
        Icon(Icons.comment_rounded, size: 16, color: _Zal.muted),
      ),
      onSubmitted: (value) {
        if (value.isNotEmpty) {
          provider.updateLogComment(log.id, value);
          HapticFeedback.mediumImpact();
          _showSnack('Комментарий сохранён', success: true);
        }
      },
    );
  }

  // =====================================================================
  // MONTH PICKER
  // =====================================================================
  void _showMonthPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: const BoxDecoration(
              color: _Zal.canvas,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: _Zal.line, width: 1))),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                    child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                            color: _Zal.line,
                            borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 20),
                Row(children: [
                  Text('Месяц и год', style: _T.title2)
                ]),
                const SizedBox(height: 18),
                Row(
                  children: [
                    GestureDetector(
                        onTap: () {
                          setState(() => _selectedMonth = DateTime(
                              _selectedMonth.year - 1, _selectedMonth.month));
                          setSheetState(() {});
                        },
                        child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: _Zal.line)),
                            child: const Icon(Icons.chevron_left_rounded,
                                color: _Zal.muted, size: 20))),
                    Expanded(
                        child: Container(
                            margin:
                            const EdgeInsets.symmetric(horizontal: 14),
                            padding:
                            const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                                color: _Zal.peachSoft,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: _Zal.peach.withOpacity(0.3))),
                            child: Center(
                                child: Text('${_selectedMonth.year}',
                                    style: _T.number.copyWith(
                                        fontSize: 22, color: _Zal.peach))))),
                    GestureDetector(
                        onTap: () {
                          setState(() => _selectedMonth = DateTime(
                              _selectedMonth.year + 1, _selectedMonth.month));
                          setSheetState(() {});
                        },
                        child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: _Zal.line)),
                            child: const Icon(Icons.chevron_right_rounded,
                                color: _Zal.muted, size: 20))),
                  ],
                ),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1.4),
                  itemCount: 12,
                  itemBuilder: (context, index) {
                    final month = index + 1;
                    const monthNames = [
                      'Янв', 'Фев', 'Мар', 'Апр', 'Май', 'Июн',
                      'Июл', 'Авг', 'Сен', 'Окт', 'Ноя', 'Дек'
                    ];
                    final isSelected = _selectedMonth.month == month;
                    final isCurrent = DateTime.now().month == month &&
                        DateTime.now().year == _selectedMonth.year;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedMonth =
                            DateTime(_selectedMonth.year, month));
                        Navigator.pop(ctx);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                            color: isSelected
                                ? _Zal.peach
                                : (isCurrent ? _Zal.peachSoft : _Zal.paper),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: isSelected
                                    ? _Zal.peach
                                    : (isCurrent
                                    ? _Zal.peach.withOpacity(0.3)
                                    : _Zal.line))),
                        alignment: Alignment.center,
                        child: Text(monthNames[index],
                            style: _T.headline.copyWith(
                                fontSize: 12,
                                color: isSelected ? _Zal.forest : _Zal.ink)),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() => _selectedMonth = DateTime.now());
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _Zal.lime,
                        foregroundColor: _Zal.forest,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12))),
                    child: Text('Сегодня',
                        style: _T.headline.copyWith(
                            fontSize: 13, color: _Zal.forest)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================================
  // HELPERS
  // =====================================================================
  void _showSnack(String text, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          if (success) ...[
            const Icon(Icons.check_circle_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 8)
          ],
          Expanded(child: Text(text, style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.w600)))
        ]),
        backgroundColor: success ? _Zal.limeDark : _Zal.rose,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<Map<String, int>> _getDaySteps(String dayKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'steps': prefs.getInt(dayKey) ?? 0,
        'minutes': prefs.getInt('${dayKey}_minutes') ?? 0
      };
    } catch (_) {
      return {'steps': 0, 'minutes': 0};
    }
  }

  List<WorkoutLog> _getLogsForMonth(FitnessProvider provider) {
    final start = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final end = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);
    return provider.logs
        .where((log) =>
    log.date.isAfter(start.subtract(const Duration(days: 1))) &&
        log.date.isBefore(end.add(const Duration(days: 1))))
        .toList();
  }

  String _formatDateFull(DateTime date) {
    const months = [
      'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
      'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'
    ];
    final now = DateTime.now();
    if (date.day == now.day &&
        date.month == now.month &&
        date.year == now.year) return 'Сегодня';
    final yesterday = now.subtract(const Duration(days: 1));
    if (date.day == yesterday.day &&
        date.month == yesterday.month &&
        date.year == yesterday.year) return 'Вчера';
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
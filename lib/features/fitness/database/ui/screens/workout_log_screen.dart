// features/fitness/database/ui/screens/workout_log_screen.dart
//
// ZAL LIFE — TRAINING JOURNAL · EDITORIAL PERFORMANCE
// — Месячная сводка, чистая сетка активности и быстрый просмотр дня
// — Сохранены история, программы, питание, шаги и подробности тренировки
// 🆕 Адаптировано под глобальную тему ZalThemeProvider (без фонового изображения в шапке).

import 'dart:io';
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zal_life/theme/zal_theme.dart';
import '../../../../nutrition/providers/nutrition_provider.dart';
import '../../../../nutrition/models/nutrition_models.dart';
import '../../../../nutrition/ui/screens/fuel_dashboard_screen.dart';
import '../../../models/fitness_models.dart';
import '../../../models/enums.dart';
import '../../../models/helpers.dart';
import '../../../providers/fitness_provider.dart';
import 'active_program_screen.dart';

// ═══════════════════════════════════════════════════════════════════
//  DESIGN SYSTEM — Proxy to Global Theme
// ═══════════════════════════════════════════════════════════════════
class _Zal {
  static Color get canvas => Zal.canvas;
  static Color get paper => Zal.paper;
  static Color get ink => Zal.ink;
  static Color get muted => Zal.muted;
  static Color get line => Zal.line;
  static Color get forest => Zal.forest;
  static Color get forest2 => Zal.paperAlt;
  static Color get lime => Zal.lime;
  static Color get limeDark => Zal.limeDark;
  static Color get rose => Zal.rose;
  static Color get roseSoft => Zal.roseSoft;
  static Color get sage => Zal.sage;
  static Color get sageSoft => Zal.sageSoft;
  static Color get peach => Zal.peach;
  static Color get peachSoft => Zal.peachSoft;
  static Color get blue => Zal.blue;
  static Color get blueSoft => Zal.blueSoft;
  static Color get yellow => Zal.yellow;
  static Color get dark => Zal.dark;
}

class _T {
  static TextStyle get title1 => GoogleFonts.manrope(
      fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.8, color: _Zal.ink);
  static TextStyle get title2 => GoogleFonts.manrope(
      fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: _Zal.ink);
  static TextStyle get headline =>
      GoogleFonts.manrope(fontSize: 16, fontWeight: FontWeight.w800, color: _Zal.ink);
  static TextStyle get body =>
      GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle get caption =>
      GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w500, color: _Zal.muted);
  static TextStyle get overline => GoogleFonts.inter(
      fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: _Zal.muted);
  static TextStyle get number => GoogleFonts.manrope(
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
          errorWidget: (_, __, ___) => fb);
    }
    return Image.file(File(p), fit: fit, errorBuilder: (_, __, ___) => fb);
  }
}

// ═══════════════════════════════════════════════════════════════════
//  METRICS
// ═══════════════════════════════════════════════════════════════════
({String label, String value, IconData icon, Color color, String emoji})
_dominantDayMetricGlobal(List<WorkoutLog> logs) {
  final totalKg = logs.fold<double>(0, (s, l) => s + l.metricValue('kg'));
  final totalKm = logs.fold<double>(0, (s, l) => s + l.metricValue('km'));
  final totalSec = logs.fold<double>(0, (s, l) => s + l.metricValue('sec'));
  final totalRounds = logs.fold<double>(0, (s, l) => s + l.metricValue('rounds'));

  if (totalKm > 0)
    return (
    label: 'км',
    value: totalKm.toStringAsFixed(totalKm >= 10 ? 0 : 2),
    icon: Icons.directions_run_rounded,
    color: _Zal.blue,
    emoji: '🏃'
    );
  if (totalRounds > 0)
    return (
    label: 'раунд',
    value: totalRounds.toStringAsFixed(0),
    icon: Icons.sports_mma_rounded,
    color: _Zal.peach,
    emoji: '🥊'
    );
  if (totalKg > 0)
    return (
    label: 'кг',
    value: totalKg.toStringAsFixed(0),
    icon: Icons.fitness_center_rounded,
    color: _Zal.rose,
    emoji: '🏋️'
    );
  if (totalSec > 0)
    return (
    label: 'сек',
    value: totalSec.toStringAsFixed(0),
    icon: Icons.timer_rounded,
    color: _Zal.limeDark,
    emoji: '⏱️'
    );
  return (
  label: 'активность',
  value: '0',
  icon: Icons.bolt_rounded,
  color: _Zal.sage,
  emoji: '🧘'
  );
}

// ═══════════════════════════════════════════════════════════════════
//  ROUTE
// ═══════════════════════════════════════════════════════════════════
enum _RouteStatus { planned, current, done, skipped }

class _RouteDay {
  final int index;
  final int number;
  final bool isRest;
  final _RouteStatus status;

  const _RouteDay({
    required this.index,
    required this.number,
    required this.isRest,
    required this.status,
  });
}

class _Route {
  final WorkoutProgram program;
  final ProgramSession? session;
  final DateTime start;
  final DateTime end;
  final bool anchorFallback;

  const _Route({
    required this.program,
    required this.session,
    required this.start,
    required this.end,
    required this.anchorFallback,
  });

  int get total => program.days.length;
  int get trainingDays => program.days.where((d) => !d.isRestDay).length;
  int get restDays => total - trainingDays;
  int get doneCount =>
      session?.daySessions.where((d) => d.status == DaySessionStatus.completed).length ?? 0;

  String get statusLabel {
    final s = session?.status;
    if (s == ProgramSessionStatus.active) return 'активна';
    if (s == ProgramSessionStatus.paused) return 'пауза';
    if (s == ProgramSessionStatus.completed) return 'завершена';
    return anchorFallback ? 'черновик' : 'запланирована';
  }

  Color get statusColor {
    final s = session?.status;
    if (s == ProgramSessionStatus.active) return _Zal.limeDark;
    if (s == ProgramSessionStatus.paused) return _Zal.peach;
    if (s == ProgramSessionStatus.completed) return _Zal.sage;
    return _Zal.blue;
  }

  bool get canOpen {
    final s = session?.status;
    return s == ProgramSessionStatus.active || s == ProgramSessionStatus.paused;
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
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDate;
  String? _routeProgramId;

  NutritionProvider? _nutritionProvider;
  Future<NutritionProvider>? _nutritionFuture;

  final List<String> _emptyStateQuotes = [
    'Каждый день — новая возможность',
    'Сегодня ты можешь всё',
    'Начни с малого',
    'Прогресс начинается с шага',
    'Верь в себя',
  ];

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _fadeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 460))
      ..forward();
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeOutCubic);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<FitnessProvider>();
      final ordered = _orderedPrograms(provider);
      if (ordered.isNotEmpty && _routeProgramId == null) {
        setState(() => _routeProgramId = ordered.first.id);
      }
    });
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

  // ── route resolution ───────────────────────────────────────────
  ProgramSession? _sessionFor(FitnessProvider provider, String programId) {
    final all = provider.sessions
        .where((s) =>
    s.programId == programId &&
        s.status != ProgramSessionStatus.abandoned)
        .toList();
    if (all.isEmpty) return null;
    int rank(ProgramSession s) {
      switch (s.status) {
        case ProgramSessionStatus.active:
          return 0;
        case ProgramSessionStatus.paused:
          return 1;
        case ProgramSessionStatus.completed:
          return 2;
        case ProgramSessionStatus.abandoned:
          return 3;
      }
    }

    all.sort((a, b) {
      final c = rank(a).compareTo(rank(b));
      if (c != 0) return c;
      return b.startDate.compareTo(a.startDate);
    });
    return all.first;
  }

  List<WorkoutProgram> _orderedPrograms(FitnessProvider provider) {
    final activeId = provider.activeSession?.programId;
    final list = List<WorkoutProgram>.from(provider.programs);
    int score(WorkoutProgram p) {
      if (p.id == activeId) return 0;
      final s = _sessionFor(provider, p.id);
      if (s != null && s.status == ProgramSessionStatus.active) return 0;
      if (s != null && s.status == ProgramSessionStatus.paused) return 1;
      if (p.startDate != null) return 2;
      return 3;
    }

    list.sort((a, b) {
      final c = score(a).compareTo(score(b));
      if (c != 0) return c;
      return b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  _Route? _resolveRoute(FitnessProvider provider) {
    final ordered = _orderedPrograms(provider);
    if (ordered.isEmpty) return null;

    final program = ordered.firstWhere(
          (p) => p.id == _routeProgramId,
      orElse: () => ordered.first,
    );
    if (program.days.isEmpty) return null;

    final session = _sessionFor(provider, program.id);
    final planned = program.startDate;
    final raw = session?.startDate ?? planned ?? program.createdAt;
    final anchor = DateTime(raw.year, raw.month, raw.day);

    return _Route(
      program: program,
      session: session,
      start: anchor,
      end: anchor.add(Duration(days: program.days.length - 1)),
      anchorFallback: session == null && planned == null,
    );
  }

  Map<int, _RouteDay> _routeDaysInMonth(_Route route) {
    final map = <int, _RouteDay>{};
    for (int i = 0; i < route.total; i++) {
      final date = route.start.add(Duration(days: i));
      if (date.year != _selectedMonth.year ||
          date.month != _selectedMonth.month) continue;

      _RouteStatus status = _RouteStatus.planned;
      final session = route.session;
      if (session != null && i < session.daySessions.length) {
        switch (session.daySessions[i].status) {
          case DaySessionStatus.completed:
            status = _RouteStatus.done;
            break;
          case DaySessionStatus.skipped:
            status = _RouteStatus.skipped;
            break;
          case DaySessionStatus.current:
            status = _RouteStatus.current;
            break;
          default:
            status = _RouteStatus.planned;
        }
      }

      map[date.day] = _RouteDay(
        index: i,
        number: i + 1,
        isRest: route.program.days[i].isRestDay,
        status: status,
      );
    }
    return map;
  }

  int _routeDaysBefore(_Route route) {
    final monthStart = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    if (!route.start.isBefore(monthStart)) return 0;
    return monthStart.difference(route.start).inDays.clamp(0, route.total);
  }

  int _routeDaysAfter(_Route route) {
    final monthEnd = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);
    if (!route.end.isAfter(monthEnd)) return 0;
    return route.end.difference(monthEnd).inDays.clamp(0, route.total);
  }

  int _dayLoad(List<WorkoutLog> logs) {
    var sets = 0;
    var exercises = 0;
    for (final l in logs) {
      if (l.status != WorkoutDayStatus.completed) continue;
      exercises += l.exercisesLog.length;
      for (final e in l.exercisesLog) {
        sets += e.sets.where((s) => s.status == SetStatus.completed).length;
      }
    }
    return sets > 0 ? sets : exercises;
  }

  String _dayWord(int n) {
    if (n % 10 == 1 && n % 100 != 11) return 'день';
    if (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14))
      return 'дня';
    return 'дней';
  }

  String _exerciseWord(int n) {
    if (n % 10 == 1 && n % 100 != 11) return 'упражнение';
    if (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14))
      return 'упражнения';
    return 'упражнений';
  }

  @override
  Widget build(BuildContext context) {
    // 🆕 Подписка на глобальную тему — пересборка при переключении.
    context.watch<ZalThemeProvider>();

    final provider = context.watch<FitnessProvider>();
    final logs = _getLogsForMonth(provider);
    final route = _resolveRoute(provider);

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Column(
            children: [
              _buildHeader(provider),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (provider.programs.length > 1)
                        _buildProgramSwitcher(provider, route),
                      if (route != null) _buildRouteMetaLine(route),
                      _buildQuietCalendar(provider, logs, route),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================================
  // HEADER (Clean, no background image)
  // =====================================================================
  Widget _buildHeader(FitnessProvider provider) {
    const monthNames = [
      'ЯНВАРЬ', 'ФЕВРАЛЬ', 'МАРТ', 'АПРЕЛЬ', 'МАЙ', 'ИЮНЬ',
      'ИЮЛЬ', 'АВГУСТ', 'СЕНТЯБРЬ', 'ОКТЯБРЬ', 'НОЯБРЬ', 'ДЕКАБРЬ'
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Row(
        children: [
          _circleButton(Icons.arrow_back_rounded, () => Navigator.pop(context)),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ZAL LIFE  /  TRAINING',
                    style: _T.overline.copyWith(
                      color: _Zal.sage,
                      fontSize: 9,
                      letterSpacing: 1.6,
                    )),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('История', style: _T.title2.copyWith(fontSize: 22)),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        '${monthNames[_selectedMonth.month - 1]} ${_selectedMonth.year}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _T.overline.copyWith(
                          color: _Zal.peach,
                          fontSize: 9,
                          letterSpacing: .7,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _circleButton(Icons.calendar_month_rounded, () => _showMonthPicker(context),
              iconColor: _Zal.peach, size: 20),
          const SizedBox(width: 7),
          _circleButton(Icons.restaurant_rounded, () async {
            final nutrition = await _getNutritionProvider();
            if (!mounted) return;
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                  value: nutrition,
                  child: const FuelDashboardScreen(isDark: false),
                ),
              ),
            );
          }, iconColor: _Zal.sage, size: 19),
        ],
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap,
      {Color iconColor = const Color(0xFF202923), double size = 22}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
            color: _Zal.paper,
            shape: BoxShape.circle,
            border: Border.all(color: _Zal.line)),
        child: Icon(icon, color: iconColor, size: size),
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
    final now = DateTime.now();
    final isCurrent = _selectedMonth.year == now.year &&
        _selectedMonth.month == now.month;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Row(
        children: [
          _circleButton(
            Icons.chevron_left_rounded,
                () => setState(() => _selectedMonth =
                DateTime(_selectedMonth.year, _selectedMonth.month - 1)),
            iconColor: _Zal.muted,
            size: 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _showMonthPicker(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${monthNames[_selectedMonth.month - 1]} ${_selectedMonth.year}',
                      style: _T.title2.copyWith(fontSize: 19)),
                  const SizedBox(height: 2),
                  Text('МЕСЯЦ · ОБЗОР АКТИВНОСТИ',
                      style: _T.overline.copyWith(fontSize: 8, letterSpacing: 1.25)),
                ],
              ),
            ),
          ),
          if (!isCurrent)
            GestureDetector(
              onTap: () => setState(() {
                _selectedMonth = DateTime(now.year, now.month);
                _selectedDate = now;
              }),
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Text('СЕГОДНЯ',
                    style: _T.overline.copyWith(color: _Zal.sage, fontSize: 8)),
              ),
            ),
          _circleButton(
            Icons.chevron_right_rounded,
                () => setState(() => _selectedMonth =
                DateTime(_selectedMonth.year, _selectedMonth.month + 1)),
            iconColor: _Zal.muted,
            size: 21,
          ),
        ],
      ),
    );
  }

  // =====================================================================
  // PROGRAM SWITCHER
  // =====================================================================
  Widget _buildProgramSwitcher(FitnessProvider provider, _Route? route) {
    final programs = _orderedPrograms(provider);

    return SizedBox(
      height: 32,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        physics: const BouncingScrollPhysics(),
        itemCount: programs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, i) {
          final p = programs[i];
          final active = p.id == route?.program.id;
          final isActiveSession =
              _sessionFor(provider, p.id)?.status == ProgramSessionStatus.active;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _routeProgramId = p.id);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                active ? _Zal.lime.withOpacity(.12) : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: active
                        ? _Zal.limeDark.withOpacity(.5)
                        : _Zal.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isActiveSession) ...[
                    Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                          color: active ? _Zal.lime : _Zal.limeDark,
                          shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                  ],
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _T.caption.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: active ? _Zal.ink : _Zal.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${p.days.length}',
                    style: _T.number.copyWith(
                        fontSize: 10,
                        color: active
                            ? _Zal.limeDark
                            : _Zal.muted.withOpacity(.7)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // =====================================================================
  // ROUTE META
  // =====================================================================
  Widget _buildRouteMetaLine(_Route route) {
    final progress = route.total == 0 ? 0.0 : route.doneCount / route.total;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: route.canOpen
            ? () {
          HapticFeedback.selectionClick();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChangeNotifierProvider.value(
                value: context.read<FitnessProvider>(),
                child: ActiveProgramScreen(program: route.program, isDark: false),
              ),
            ),
          );
        }
            : null,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
          decoration: BoxDecoration(
            color: _Zal.paper.withOpacity(.72),
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: _Zal.line.withOpacity(.75)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text(route.program.emoji, style: const TextStyle(fontSize: 17)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(route.program.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _T.headline.copyWith(fontSize: 12.5)),
                        const SizedBox(height: 2),
                        Text('ПРОГРАММА · ${route.statusLabel.toUpperCase()}',
                            style: _T.overline.copyWith(fontSize: 7.5)),
                      ],
                    ),
                  ),
                  Text('${route.doneCount}/${route.total}',
                      style: _T.number.copyWith(fontSize: 15, color: route.statusColor)),
                  if (route.canOpen)
                    const Padding(
                      padding: EdgeInsets.only(left: 4),
                      child: Icon(Icons.arrow_outward_rounded,
                          size: 14, color: Color(0xFF7C877F)),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 3,
                  backgroundColor: _Zal.line,
                  valueColor: AlwaysStoppedAnimation(route.statusColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================================
  // TRAINING JOURNAL — MONTH OVERVIEW
  // =====================================================================
  static const double _kCellH = 66;

  Widget _buildQuietCalendar(
      FitnessProvider provider, List<WorkoutLog> monthLogs, _Route? route) {
    final daysInMonth =
        DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    final firstWeekday =
        DateTime(_selectedMonth.year, _selectedMonth.month, 1).weekday;
    final completedLogs = monthLogs
        .where((l) => l.status == WorkoutDayStatus.completed)
        .toList();
    final activeDays = completedLogs
        .map((l) => DateTime(l.date.year, l.date.month, l.date.day))
        .toSet()
        .length;
    final totalSets = completedLogs.fold<int>(0, (sum, log) =>
    sum + log.exercisesLog.fold<int>(0, (s, e) =>
    s + e.sets.where((set) => set.status == SetStatus.completed).length));
    final totalExercises = completedLogs.fold<int>(
        0, (sum, log) => sum + log.exercisesLog.length);

    final Map<int, List<WorkoutLog>> logsByDay = {};
    for (final log in monthLogs) {
      logsByDay[log.date.day] = [...logsByDay[log.date.day] ?? [], log];
    }
    final routeDays = route == null ? <int, _RouteDay>{} : _routeDaysInMonth(route);
    final now = DateTime.now();
    final isCurrentMonth = _selectedMonth.year == now.year &&
        _selectedMonth.month == now.month;
    final todayDay = isCurrentMonth ? now.day : null;
    final selectedDay = (_selectedDate != null &&
        _selectedDate!.year == _selectedMonth.year &&
        _selectedDate!.month == _selectedMonth.month)
        ? _selectedDate!.day
        : null;
    final totalCells = firstWeekday - 1 + daysInMonth;
    final rows = (totalCells / 7).ceil();
    const dayNames = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
    final selectedLogs = selectedDay == null
        ? <WorkoutLog>[]
        : (logsByDay[selectedDay] ?? []);
    final selectedCompleted = selectedLogs
        .where((l) => l.status == WorkoutDayStatus.completed).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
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
                    Text('ТРЕНИРОВКИ ЗА МЕСЯЦ',
                        style: _T.overline.copyWith(color: _Zal.peach, fontSize: 9, letterSpacing: 1.5)),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('$activeDays',
                            style: _T.number.copyWith(
                                fontSize: 50, height: 1, letterSpacing: -2.5,
                                color: _Zal.sage)),
                        const SizedBox(width: 7),
                        Text('дней', style: _T.body.copyWith(fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
              _monthMetric('УПРАЖНЕНИЯ', '$totalExercises'),
              const SizedBox(width: 20),
              _monthMetric('ПОДХОДЫ', '$totalSets'),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1.4, color: _Zal.line.withOpacity(.95)),
          const SizedBox(height: 16),
          Row(
            children: List.generate(7, (i) => Expanded(
              child: Center(
                child: Text(dayNames[i],
                    style: _T.overline.copyWith(
                      fontSize: 9,
                      letterSpacing: .9,
                      color: i > 4 ? _Zal.muted.withOpacity(.48) : _Zal.muted,
                    )),
              ),
            )),
          ),
          const SizedBox(height: 7),
          LayoutBuilder(
            builder: (context, constraints) {
              final cellW = constraints.maxWidth / 7;
              return SizedBox(
                height: rows * _kCellH,
                child: Column(
                  children: List.generate(rows, (r) => SizedBox(
                    height: _kCellH,
                    child: Row(
                      children: List.generate(7, (c) {
                        final index = r * 7 + c;
                        final day = index - (firstWeekday - 1) + 1;
                        if (day < 1 || day > daysInMonth) {
                          return const Expanded(child: SizedBox());
                        }
                        final dayLogs = logsByDay[day] ?? [];
                        final routeDay = routeDays[day];
                        return Expanded(
                          child: _buildDayCellV11(
                            day: day,
                            logs: dayLogs,
                            routeDay: routeDay,
                            isToday: todayDay == day,
                            isSelected: selectedDay == day,
                            isCurrentMonth: isCurrentMonth,
                            isWeekend: c >= 5,
                            intensity: dayLogs.isEmpty ? 0 : 1,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedDate = DateTime(
                                  _selectedMonth.year, _selectedMonth.month, day));
                            },
                          ),
                        );
                      }),
                    ),
                  )),
                ),
              );
            },
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              _legendDot(_Zal.sage, 'Тренировка'),
              const SizedBox(width: 17),
              _legendDot(_Zal.rose, 'Пропуск'),
              const SizedBox(width: 17),
              _legendDot(_Zal.blue, 'План'),
            ],
          ),
          const SizedBox(height: 22),
          _buildSelectedDayPreview(
              selectedDay, selectedLogs, selectedCompleted,
              selectedDay == null ? null : routeDays[selectedDay]),
          const SizedBox(height: 26),
        ],
      ),
    );
  }

  Widget _monthMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: _T.overline.copyWith(fontSize: 7, letterSpacing: .8)),
        const SizedBox(height: 5),
        Text(value, style: _T.number.copyWith(fontSize: 17, color: _Zal.ink)),
      ],
    );
  }

  Widget _buildDayCellV11({
    required int day,
    required List<WorkoutLog> logs,
    required _RouteDay? routeDay,
    required bool isToday,
    required bool isSelected,
    required bool isCurrentMonth,
    required bool isWeekend,
    required double intensity,
    required VoidCallback onTap,
  }) {
    final completed = logs.any((l) => l.status == WorkoutDayStatus.completed);
    final skipped = logs.any((l) => l.status == WorkoutDayStatus.skipped);
    final hasPlan = routeDay != null;
    final markerColor = completed
        ? _Zal.sage
        : (skipped || routeDay?.status == _RouteStatus.skipped
        ? _Zal.rose
        : (hasPlan ? _Zal.blue : Colors.transparent));
    final textColor = !isCurrentMonth
        ? _Zal.muted.withOpacity(.35)
        : (isSelected ? _Zal.ink : (isWeekend ? _Zal.muted : _Zal.ink.withOpacity(.88)));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected
              ? _Zal.peachSoft
              : (completed
              ? _Zal.sage.withOpacity(.18)
              : (hasPlan ? _Zal.blue.withOpacity(.10) : Colors.transparent)),
          borderRadius: BorderRadius.circular(15),
          border: isToday && !isSelected
              ? Border.all(color: _Zal.peach, width: 1.5)
              : (completed && !isSelected
              ? Border.all(color: _Zal.sage.withOpacity(.42), width: 1)
              : null),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day',
                style: _T.number.copyWith(
                  fontSize: 17,
                  fontWeight: isSelected || isToday || completed ? FontWeight.w900 : FontWeight.w600,
                  color: isSelected ? _Zal.ink : (completed ? _Zal.sage : textColor),
                )),
            const SizedBox(height: 5),
            Container(
              width: completed ? 20 : (hasPlan || skipped ? 8 : 3),
              height: completed ? 4 : 3.5,
              decoration: BoxDecoration(
                color: markerColor.withOpacity(completed ? 1 : .95),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(width: 6, height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: _T.caption.copyWith(fontSize: 9, color: _Zal.muted)),
    ],
  );

  Widget _buildSelectedDayPreview(
      int? day, List<WorkoutLog> logs, int completed, _RouteDay? routeDay) {
    final date = _selectedDate;
    if (date == null || day == null) return const SizedBox.shrink();
    const weekdays = ['ПОНЕДЕЛЬНИК', 'ВТОРНИК', 'СРЕДА', 'ЧЕТВЕРГ',
      'ПЯТНИЦА', 'СУББОТА', 'ВОСКРЕСЕНЬЕ'];
    const months = ['ЯНВАРЯ', 'ФЕВРАЛЯ', 'МАРТА', 'АПРЕЛЯ', 'МАЯ', 'ИЮНЯ',
      'ИЮЛЯ', 'АВГУСТА', 'СЕНТЯБРЯ', 'ОКТЯБРЯ', 'НОЯБРЯ', 'ДЕКАБРЯ'];
    final metric = logs.isEmpty ? null : _dominantDayMetricGlobal(logs);
    final hasData = logs.isNotEmpty || routeDay != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(weekdays[date.weekday - 1],
                    style: _T.overline.copyWith(color: _Zal.sage, fontSize: 8)),
                const SizedBox(height: 4),
                Text('${date.day} ${months[date.month - 1]}', style: _T.title2.copyWith(fontSize: 21)),
              ]),
            ),
            Text(hasData ? '$completed ЗАВЕРШЕНО' : 'БЕЗ ЗАПИСЕЙ',
                style: _T.overline.copyWith(fontSize: 7.5,
                    color: hasData ? _Zal.sage : _Zal.muted)),
          ],
        ),
        const SizedBox(height: 12),
        if (!hasData)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(children: [
              const Icon(Icons.event_available_rounded, color: Color(0xFF7C877F), size: 18),
              const SizedBox(width: 10),
              Expanded(child: Text('В этот день пока нет тренировок.', style: _T.body.copyWith(fontSize: 12))),
            ]),
          )
        else ...[
          if (routeDay != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(children: [
                Icon(Icons.route_rounded, size: 15, color: _Zal.blue),
                const SizedBox(width: 8),
                Text(routeDay.isRest ? 'День отдыха по программе' : 'День ${routeDay.number} по программе',
                    style: _T.caption.copyWith(color: _Zal.muted)),
              ]),
            ),
          ...logs.take(2).map((log) {
            final done = log.status == WorkoutDayStatus.completed;
            final m = done ? _dominantDayMetricGlobal([log]) : null;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _openSheet(),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(children: [
                  Container(width: 3, height: 34,
                      decoration: BoxDecoration(color: done ? _Zal.sage : _Zal.rose,
                          borderRadius: BorderRadius.circular(3))),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(done ? 'Тренировка' : 'Пропущено', style: _T.headline.copyWith(fontSize: 13)),
                    const SizedBox(height: 3),
                    Text('${log.date.hour}:${log.date.minute.toString().padLeft(2, '0')} · ${log.exercisesLog.length} упражнений',
                        style: _T.caption.copyWith(fontSize: 10)),
                  ])),
                  if (m != null)
                    Text('${m.value} ${m.label}', style: _T.number.copyWith(fontSize: 11, color: m.color)),
                  const SizedBox(width: 5),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFF7C877F), size: 18),
                ]),
              ),
            );
          }),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _openSheet,
            style: OutlinedButton.styleFrom(
              foregroundColor: _Zal.ink,
              side: BorderSide(color: _Zal.line.withOpacity(.9)),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text('ПОДРОБНОСТИ ДНЯ', style: _T.overline.copyWith(color: _Zal.ink, fontSize: 8)),
              const SizedBox(width: 7),
              const Icon(Icons.arrow_forward_rounded, size: 14),
            ]),
          ),
        ),
      ],
    );
  }

  // =====================================================================
  // BOTTOM SHEET
  // =====================================================================
  void _openSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      isDismissible: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.60,
        minChildSize: 0.40,
        maxChildSize: 0.90,
        snap: true,
        snapSizes: const [0.40, 0.60, 0.90],
        builder: (context, scrollController) {
          return Container(
            decoration: BoxDecoration(
              color: _Zal.canvas,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    width: double.infinity,
                    child: Center(
                      child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                              color: _Zal.line,
                              borderRadius: BorderRadius.circular(2))),
                    ),
                  ),
                ),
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
      return Center(child: Text('Нажмите на день', style: _T.body));
    }

    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        _getDaySteps(
            'stats_${_selectedDate!.year}_${_selectedDate!.month}_${_selectedDate!.day}'),
        _getNutritionProvider(),
      ]),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
              child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(Color(0xFF668B45))));
        }
        final stepsData = snapshot.data![0] as Map<String, int>;
        final nutrition = snapshot.data![1] as NutritionProvider;
        final provider = context.read<FitnessProvider>();

        final steps = stepsData['steps'] ?? 0;
        final stepsCalories = (steps * 0.04).round();
        final nutritionSummary = nutrition.getSummaryForDate(_selectedDate!);
        final logs = provider.getLogsForDate(_selectedDate!);
        final dominant =
        logs.isNotEmpty ? _dominantDayMetricGlobal(logs) : null;

        final route = _resolveRoute(provider);
        _RouteDay? routeDay;
        if (route != null) {
          final diff = DateTime(_selectedDate!.year, _selectedDate!.month,
              _selectedDate!.day)
              .difference(route.start)
              .inDays;
          if (diff >= 0 && diff < route.total) {
            routeDay = _RouteDay(
              index: diff,
              number: diff + 1,
              isRest: route.program.days[diff].isRestDay,
              status: _RouteStatus.planned,
            );
          }
        }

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
            dayPhotos.isNotEmpty ||
            routeDay != null;

        return ListView(
          controller: scrollController,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          physics: const BouncingScrollPhysics(),
          children: [
            _buildSheetDateHeader(),
            const SizedBox(height: 18),
            if (routeDay != null && route != null) ...[
              _buildSheetRouteLine(route, routeDay),
              const SizedBox(height: 16),
            ],
            if (!hasAnyData)
              _buildEmptyDayState(_selectedDate!)
            else ...[
              if (dominant != null) ...[
                _buildSheetMetricHero(dominant),
                const SizedBox(height: 14),
              ],
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _buildStatTile(Icons.directions_walk_rounded, '$steps',
                      'шагов', _Zal.blue),
                  _buildStatTile(Icons.local_fire_department_rounded,
                      '$stepsCalories', 'ккал', _Zal.peach),
                  if (logs.isNotEmpty)
                    _buildStatTile(
                      Icons.check_circle_rounded,
                      '${logs.where((l) => l.status == WorkoutDayStatus.completed).length}/${logs.length}',
                      'трен.',
                      _Zal.rose,
                    ),
                  if (logs.isNotEmpty)
                    _buildStatTile(
                      Icons.repeat_rounded,
                      '${logs.fold(0, (s, l) => s + l.exercisesLog.length)}',
                      'упр.',
                      _Zal.limeDark,
                    ),
                ],
              ),
              if (nutritionSummary.entriesCount > 0) ...[
                const SizedBox(height: 14),
                _buildCompactNutrition(nutritionSummary,
                    nutrition.getGoalsForDate(_selectedDate!)),
              ],
              if (dayWellbeing.isNotEmpty) ...[
                const SizedBox(height: 14),
                _buildDayWellbeingCard(dayWellbeing.first)
              ],
              if (dayPhotos.isNotEmpty) ...[
                const SizedBox(height: 14),
                _buildDayPhotosGrid(dayPhotos)
              ],
              if (logs.isNotEmpty) ...[
                const SizedBox(height: 24),
                Row(children: [
                  Text('Тренировки', style: _T.headline),
                  const SizedBox(width: 8),
                  Text('${logs.length}',
                      style:
                      _T.number.copyWith(fontSize: 12, color: _Zal.muted)),
                ]),
                const SizedBox(height: 12),
                ...logs.map((log) => _buildLogCard(log, provider)),
              ],
            ],
            const SizedBox(height: 40),
          ],
        );
      },
    );
  }

  Widget _buildSheetDateHeader() {
    const months = [
      'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
      'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'
    ];
    const weekdays = [
      'Понедельник', 'Вторник', 'Среда', 'Четверг',
      'Пятница', 'Суббота', 'Воскресенье'
    ];
    final d = _selectedDate!;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(weekdays[d.weekday - 1].toUpperCase(),
                  style: _T.overline.copyWith(
                      color: _Zal.limeDark, fontSize: 8)),
              const SizedBox(height: 4),
              Text('${d.day} ${months[d.month - 1]}', style: _T.title2),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.line)),
            child: const Icon(Icons.close_rounded, color: Color(0xFF202923), size: 17),
          ),
        ),
      ],
    );
  }

  Widget _buildSheetRouteLine(_Route route, _RouteDay rd) {
    final day = route.program.days[rd.index];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _Zal.line),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 30,
            decoration: BoxDecoration(
                color: route.statusColor.withOpacity(.8),
                borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${route.program.name.toUpperCase()} · ДЕНЬ ${rd.number}/${route.total}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _T.overline
                      .copyWith(color: _Zal.muted, fontSize: 8),
                ),
                const SizedBox(height: 4),
                Text(
                  rd.isRest
                      ? 'Запланирован отдых'
                      : '${day.exercises.length} ${_exerciseWord(day.exercises.length)} по плану',
                  style: _T.headline.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          Icon(
              rd.isRest
                  ? Icons.bedtime_rounded
                  : Icons.fitness_center_rounded,
              size: 16,
              color: route.statusColor),
        ],
      ),
    );
  }

  Widget _buildSheetMetricHero(
      ({String label, String value, IconData icon, Color color, String emoji}) dominant) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: dominant.color.withOpacity(.22)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
                color: dominant.color.withOpacity(.14), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(dominant.icon, color: dominant.color, size: 22),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ГЛАВНАЯ МЕТРИКА ДНЯ',
                    style: _T.overline
                        .copyWith(color: _Zal.muted, fontSize: 8)),
                const SizedBox(height: 5),
                Text(
                  '${dominant.value} ${dominant.label}',
                  style: _T.title1
                      .copyWith(fontSize: 26, height: 1, color: _Zal.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile(
      IconData icon, String value, String label, Color color) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 50) / 2,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Zal.line)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(height: 12),
            Text(value,
                style: _T.number.copyWith(fontSize: 19, color: _Zal.ink)),
            const SizedBox(height: 3),
            Text(label.toUpperCase(),
                style: _T.overline.copyWith(
                    fontSize: 8.5, color: _Zal.muted, letterSpacing: 1)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyDayState(DateTime date) {
    final quote = _emptyStateQuotes[date.day % _emptyStateQuotes.length];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
                color: _Zal.paper,
                shape: BoxShape.circle,
                border: Border.all(color: _Zal.line)),
            alignment: Alignment.center,
            child: const Icon(Icons.self_improvement_rounded,
                size: 30, color: Color(0xFF7C877F)),
          ),
          const SizedBox(height: 18),
          Text('Пустой день', style: _T.title2.copyWith(fontSize: 18)),
          const SizedBox(height: 8),
          Text(quote,
              textAlign: TextAlign.center,
              style: _T.body.copyWith(height: 1.4)),
        ],
      ),
    );
  }

  Widget _buildDayWellbeingCard(WellbeingNote note) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Zal.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.favorite_rounded, color: Color(0xFF4F9870), size: 14),
            const SizedBox(width: 8),
            Text('Самочувствие',
                style: _T.headline.copyWith(fontSize: 13)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            _buildMoodStat('⚡', 'Энергия', note.energyLevel),
            _buildMoodStat('😴', 'Сон', note.sleepQuality),
            _buildMoodStat('🎯', 'Мотив', note.motivationLevel),
          ]),
          if (note.notes != null && note.notes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(note.notes!,
                style: _T.body
                    .copyWith(fontStyle: FontStyle.italic, height: 1.4)),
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
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: color.withOpacity(.11), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 17)),
          ),
          const SizedBox(height: 6),
          Text('$value/10',
              style: _T.number.copyWith(fontSize: 12, color: color)),
          const SizedBox(height: 2),
          Text(label, style: _T.caption.copyWith(fontSize: 10)),
        ],
      ),
    );
  }

  Widget _buildDayPhotosGrid(List<FitnessPhoto> photos) {
    final display = photos.take(4).toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Zal.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.photo_camera_rounded, color: Color(0xFFD96F7D), size: 14),
            const SizedBox(width: 8),
            Text('Фото дня', style: _T.headline.copyWith(fontSize: 13)),
            const Spacer(),
            Text('${photos.length}',
                style:
                _T.number.copyWith(fontSize: 11, color: _Zal.muted)),
          ]),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: display.length == 1 ? 1 : 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: display.length == 1 ? 1.8 : 1.0,
            ),
            itemCount: display.length,
            itemBuilder: (context, index) => ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: _AppImg(
                  path: display[index].imageUrl,
                  fit: BoxFit.cover,
                  fallback: Container(color: _Zal.forest2)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactNutrition(
      DailyNutritionSummary summary, NutritionGoals goals) {
    final calPercent = summary.percentOf(goals);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _Zal.line)),
      child: Row(
        children: [
          SizedBox(
            width: 62,
            height: 62,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox(
                width: 62,
                height: 62,
                child: CircularProgressIndicator(
                  value: calPercent.clamp(0, 1),
                  strokeWidth: 5,
                  backgroundColor: _Zal.line,
                  valueColor: AlwaysStoppedAnimation(
                      calPercent > 1 ? _Zal.peach : _Zal.sage),
                ),
              ),
              Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('${summary.calories.round()}',
                    style: _T.number.copyWith(fontSize: 15, color: _Zal.ink)),
                Text('ккал', style: _T.caption.copyWith(fontSize: 9)),
              ]),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              children: [
                _buildSmallMacro('Б', summary.protein, goals.protein,
                    summary.proteinPercentOf(goals), _Zal.limeDark),
                const SizedBox(height: 8),
                _buildSmallMacro('Ж', summary.fat, goals.fat,
                    summary.fatPercentOf(goals), _Zal.rose),
                const SizedBox(height: 8),
                _buildSmallMacro('У', summary.carbs, goals.carbs,
                    summary.carbsPercentOf(goals), _Zal.peach),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallMacro(
      String label, double current, double goal, double percent, Color color) {
    return Row(
      children: [
        SizedBox(
            width: 18,
            child: Text(label,
                style: _T.caption
                    .copyWith(color: color, fontWeight: FontWeight.w700))),
        Expanded(
          child: Stack(alignment: Alignment.centerLeft, children: [
            Container(
                height: 5,
                decoration: BoxDecoration(
                    color: _Zal.line,
                    borderRadius: BorderRadius.circular(3))),
            FractionallySizedBox(
              widthFactor: percent.clamp(0.0, 1.0),
              alignment: Alignment.centerLeft,
              child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3))),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Text('${current.round()}/${goal.round()}',
            style: _T.caption.copyWith(fontSize: 10)),
      ],
    );
  }

  // =====================================================================
  // LOG CARD → DETAIL
  // =====================================================================
  Widget _buildLogCard(WorkoutLog log, FitnessProvider provider) {
    final isCompleted = log.status == WorkoutDayStatus.completed;
    final dominant = isCompleted ? _dominantDayMetricGlobal([log]) : null;
    final accent =
        dominant?.color ?? (isCompleted ? _Zal.limeDark : _Zal.rose);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: provider,
              child: WorkoutLogDetailScreen(log: log),
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _Zal.line)),
        child: Row(
          children: [
            Container(
                width: 3,
                height: 36,
                decoration: BoxDecoration(
                    color: accent, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          isCompleted ? 'Тренировка' : 'Пропущено',
                          style: _T.headline.copyWith(fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isCompleted && dominant != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${dominant.value} ${dominant.label}',
                          style: _T.number.copyWith(fontSize: 11, color: accent),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${log.date.hour}:${log.date.minute.toString().padLeft(2, '0')} · ${log.exercisesLog.length} упр.',
                    style: _T.caption.copyWith(fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFF7C877F), size: 19),
          ],
        ),
      ),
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
          decoration: BoxDecoration(
            color: _Zal.canvas,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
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
                Row(children: [Text('Месяц и год', style: _T.title2)]),
                const SizedBox(height: 18),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() => _selectedMonth = DateTime(
                            _selectedMonth.year - 1, _selectedMonth.month));
                        setSheetState(() {});
                      },
                      child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(Icons.chevron_left_rounded,
                              color: Color(0xFF7C877F), size: 22)),
                    ),
                    Expanded(
                      child: Center(
                        child: Text('${_selectedMonth.year}',
                            style: _T.number
                                .copyWith(fontSize: 22, color: _Zal.peach)),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() => _selectedMonth = DateTime(
                            _selectedMonth.year + 1, _selectedMonth.month));
                        setSheetState(() {});
                      },
                      child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(Icons.chevron_right_rounded,
                              color: Color(0xFF7C877F), size: 22)),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.4,
                  ),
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
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? _Zal.peach
                              : (isCurrent ? _Zal.peachSoft : _Zal.paper),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: isSelected
                                  ? _Zal.peach
                                  : (isCurrent
                                  ? _Zal.peach.withOpacity(.3)
                                  : _Zal.line)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          monthNames[index],
                          style: _T.headline.copyWith(
                              fontSize: 12,
                              color: isSelected ? _Zal.forest : _Zal.ink),
                        ),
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
                      final now = DateTime.now();
                      setState(() =>
                      _selectedMonth = DateTime(now.year, now.month));
                      Navigator.pop(ctx);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _Zal.lime,
                      foregroundColor: _Zal.forest,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Сегодня',
                        style: _T.headline
                            .copyWith(fontSize: 13, color: _Zal.forest)),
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
    final end = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 1);
    return provider.logs
        .where((log) => !log.date.isBefore(start) && log.date.isBefore(end))
        .toList();
  }
}

// ═══════════════════════════════════════════════════════════════════
//  WORKOUT LOG DETAIL
// ═══════════════════════════════════════════════════════════════════
class WorkoutLogDetailScreen extends StatelessWidget {
  final WorkoutLog log;
  const WorkoutLogDetailScreen({super.key, required this.log});

  @override
  Widget build(BuildContext context) {
    // 🆕 Подписка на глобальную тему.
    context.watch<ZalThemeProvider>();

    final provider = context.watch<FitnessProvider>();
    final isCompleted = log.status == WorkoutDayStatus.completed;
    final dominant = isCompleted ? _dominantDayMetricGlobal([log]) : null;
    final accent =
        dominant?.color ?? (isCompleted ? _Zal.limeDark : _Zal.rose);
    const months = [
      'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'
    ];

    return Scaffold(
      backgroundColor: _Zal.canvas,
      appBar: AppBar(
        backgroundColor: _Zal.canvas,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF202923)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('${log.date.day} ${months[log.date.month - 1]}',
            style: _T.headline),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withOpacity(.22)),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: accent.withOpacity(.14), shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Icon(
                      dominant?.icon ?? Icons.cancel_rounded,
                      color: accent,
                      size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(isCompleted ? 'ТРЕНИРОВКА' : 'ПРОПУЩЕНО',
                          style: _T.overline
                              .copyWith(color: _Zal.muted, fontSize: 8)),
                      const SizedBox(height: 4),
                      Text(
                        isCompleted && dominant != null
                            ? '${dominant.value} ${dominant.label}'
                            : 'Без нагрузки',
                        style: _T.title2.copyWith(fontSize: 20),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${log.date.hour}:${log.date.minute.toString().padLeft(2, '0')} · ${log.exercisesLog.length} упр.',
                        style: _T.caption.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (!isCompleted)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _Zal.line)),
              child: Row(children: [
                const Icon(Icons.info_outline_rounded,
                    color: Color(0xFF7C877F), size: 16),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('Тренировка была пропущена',
                        style: _T.body.copyWith(color: _Zal.ink))),
              ]),
            )
          else ...[
            if (log.moodEnergy != null || log.moodNotes != null) ...[
              _LogMoodSection(log: log),
              const SizedBox(height: 20),
            ],
            Row(children: [
              Expanded(
                  child:
                  Container(height: 1, color: _Zal.line.withOpacity(.5))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('УПРАЖНЕНИЯ',
                    style: _T.overline
                        .copyWith(fontSize: 8.5, color: _Zal.muted)),
              ),
              Expanded(
                  child:
                  Container(height: 1, color: _Zal.line.withOpacity(.5))),
            ]),
            const SizedBox(height: 16),
            ...log.exercisesLog.map((exercise) {
              final exerciseData = provider.exercises.firstWhere(
                    (e) => e.id == exercise.exerciseId,
                orElse: () => Exercise(id: '', name: 'Удалено'),
              );
              return _LogExerciseTile(
                  exercise: exercise, exerciseData: exerciseData);
            }),
          ],
          const SizedBox(height: 20),
          _LogCommentField(log: log, provider: provider),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _LogMoodSection extends StatelessWidget {
  final WorkoutLog log;
  const _LogMoodSection({required this.log});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Zal.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.mood_rounded, color: Color(0xFFD96F7D), size: 14),
            const SizedBox(width: 8),
            Text('Настроение',
                style: _T.caption
                    .copyWith(color: Color(0xFFD96F7D), fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            if (log.moodEnergy != null)
              _LogMoodChip(emoji: '⚡', value: log.moodEnergy!),
            if (log.moodSleep != null)
              _LogMoodChip(emoji: '😴', value: log.moodSleep!),
            if (log.moodMotivation != null)
              _LogMoodChip(emoji: '🎯', value: log.moodMotivation!),
          ]),
          if (log.moodNotes != null && log.moodNotes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(log.moodNotes!,
                style: _T.body
                    .copyWith(fontStyle: FontStyle.italic, height: 1.4)),
          ],
        ],
      ),
    );
  }
}

class _LogMoodChip extends StatelessWidget {
  final String emoji;
  final int value;
  const _LogMoodChip({required this.emoji, required this.value});

  @override
  Widget build(BuildContext context) {
    final color = value <= 3
        ? _Zal.rose
        : (value <= 5
        ? _Zal.peach
        : (value <= 7 ? _Zal.sage : _Zal.limeDark));
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
            color: color.withOpacity(.1),
            borderRadius: BorderRadius.circular(9)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text('$value', style: _T.number.copyWith(fontSize: 12, color: color)),
        ]),
      ),
    );
  }
}

class _LogExerciseTile extends StatelessWidget {
  final WorkoutExercise exercise;
  final Exercise exerciseData;
  const _LogExerciseTile({required this.exercise, required this.exerciseData});

  @override
  Widget build(BuildContext context) {
    final completedSets =
    exercise.sets.where((s) => s.status == SetStatus.completed).toList();
    final format = FitnessHelpers.resolveFormat(
        exercise, exerciseData.id.isEmpty ? null : exerciseData);
    final accent = exerciseData.muscleGroups.isNotEmpty
        ? exerciseData.muscleGroups.first.color
        : _Zal.peach;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: _Zal.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Zal.line)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10)),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: (exerciseData.imageUrl != null &&
                    exerciseData.imageUrl!.isNotEmpty)
                    ? _AppImg(
                  path: exerciseData.imageUrl,
                  fit: BoxFit.cover,
                  fallback: Text(exerciseData.exerciseType.emoji,
                      style: const TextStyle(fontSize: 18)),
                )
                    : Text(exerciseData.exerciseType.emoji,
                    style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(exerciseData.name,
                          style: _T.headline.copyWith(fontSize: 13),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 3),
                      Text(
                          '${format.shortName} · ${completedSets.length} подх',
                          style: _T.caption.copyWith(fontSize: 10.5)),
                    ]),
              ),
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
                  padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: _Zal.forest2,
                      borderRadius: BorderRadius.circular(6)),
                  child: Text(displayText,
                      style: _T.number.copyWith(fontSize: 11, color: _Zal.ink)),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _LogCommentField extends StatefulWidget {
  final WorkoutLog log;
  final FitnessProvider provider;
  const _LogCommentField({required this.log, required this.provider});

  @override
  State<_LogCommentField> createState() => _LogCommentFieldState();
}

class _LogCommentFieldState extends State<_LogCommentField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.log.comment);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = widget.log.status == WorkoutDayStatus.completed;
    return TextField(
      controller: _controller,
      style: _T.body.copyWith(color: _Zal.ink),
      maxLines: 2,
      cursorColor: _Zal.limeDark,
      decoration: InputDecoration(
        hintText:
        isCompleted ? 'Добавить комментарий…' : 'Почему пропустили?',
        hintStyle: _T.caption,
        filled: true,
        fillColor: _Zal.paper,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _Zal.line)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: _Zal.limeDark, width: 1.2)),
        contentPadding: const EdgeInsets.all(14),
      ),
      onSubmitted: (value) {
        widget.provider.updateLogComment(widget.log.id, value);
        HapticFeedback.mediumImpact();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Комментарий сохранён'),
            backgroundColor: _Zal.limeDark,
            behavior: SnackBarBehavior.floating,
            shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
    );
  }
}
// home_screen_signal.dart
// SIGNAL / BODY OS — ночная лаборатория движения (тёмная тема).
// Переключение стилей — ТОЛЬКО через home_screen_style_selector.dart.
//
// ПРИМЕНЕНЫ ВСЕ УЛУЧШЕНИЯ:
//   · Hero: фото до самого верха, скругление 30 снизу, метрики поверх фото
//   · 01 Сегодня — тренировка + питание в одном общем фоне на всю ширину
//   · 02 Мои цели — разворачиваются на месте (кнопка "Ещё N" / "Свернуть")
//   · 03 Объём и регулярность
//   · 04 Серия + награды — высококачественная ДНК-диаграмма с весами рядом с названиями
//   · ДНК тренировок: убраны кардио, гибкость, всё тело, пресс и косые (нет весов)
//   · 05 Восстановление · 06 Инструменты
//   · Плавающий навбар из отдельных островов поверх контента

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zal_life/features/fitness/database/ui/screens/active_program_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/exercise_library_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/fitness_dashboard.dart';
import 'package:zal_life/features/fitness/database/ui/screens/fitness_target_details_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/fitness_targets_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/pedometer_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/progress_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/wellbeing_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/workout_execution_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/workout_log_screen.dart';
import 'package:zal_life/features/fitness/models/fitness_models.dart';
import 'package:zal_life/features/fitness/providers/fitness_provider.dart';
import 'package:zal_life/features/fitness/providers/pedometer_provider.dart';

import 'package:zal_life/features/nutrition/providers/nutrition_provider.dart';
import 'package:zal_life/features/nutrition/providers/wellness_provider.dart';
import 'package:zal_life/features/nutrition/ui/screens/add_pantry_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/fuel_dashboard_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/knowledge_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/plan_tracker_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/profile_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/programs_hub_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/shopping_mode_screen.dart';
import 'package:zal_life/features/nutrition/ui/widgets/season_vine_card.dart';
import 'package:zal_life/zal_nav_bar.dart';

import 'features/fitness/models/enums.dart';
import 'home_screen_style_selector.dart';

const int _weekGoal = 7;

String _enumKey(Object value) => value.toString().split('.').last.toLowerCase();

/// Защищённый прогресс: NaN / infinity / отрицательные значения не ломают UI.
double _safeProgress(num? value) {
  if (value == null) return 0;
  final v = value.toDouble();
  if (v.isNaN || v.isInfinite) return 0;
  return v.clamp(0.0, 1.0).toDouble();
}

String _exerciseEmoji(ExerciseType type) {
  final key = _enumKey(type);
  if (key.contains('strength') || key.contains('weight') || key.contains('power')) return '🏋️';
  if (key.contains('cardio') || key.contains('run')) return '🏃';
  if (key.contains('stretch') || key.contains('flex')) return '🧘';
  if (key.contains('yoga')) return '🧘‍♀️';
  if (key.contains('swim')) return '🏊';
  if (key.contains('cycle') || key.contains('bike')) return '🚴';
  if (key.contains('box') || key.contains('fight')) return '🥊';
  if (key.contains('walk')) return '🚶';
  if (key.contains('team') || key.contains('sport')) return '⚽';
  return '💪';
}

String _targetEmoji(FitnessTargetType type) {
  final key = _enumKey(type);
  if (key.contains('weight') || key.contains('mass')) return '⚖️';
  if (key.contains('strength') || key.contains('lift')) return '🏋️';
  if (key.contains('workout') || key.contains('training')) return '💪';
  if (key.contains('run') || key.contains('cardio')) return '🏃';
  if (key.contains('body') || key.contains('composition')) return '🎯';
  return '🏆';
}

String _targetTypeLabel(FitnessTargetType type) {
  final key = _enumKey(type);
  if (key.contains('weight') || key.contains('mass')) return 'ВЕС ТЕЛА';
  if (key.contains('strength') || key.contains('lift')) return 'СИЛА';
  if (key.contains('workout') || key.contains('training')) return 'ТРЕНИРОВКИ';
  if (key.contains('run') || key.contains('cardio')) return 'КАРДИО';
  if (key.contains('body') || key.contains('composition')) return 'КОМПОЗИЦИЯ';
  return 'ЛИЧНАЯ ЦЕЛЬ';
}

Color _muscleGroupColor(MuscleGroup group) {
  final key = _enumKey(group);
  if (key.contains('chest')) return const Color(0xFFD48C70);
  if (key.contains('back') || key.contains('lat')) return const Color(0xFF6B8CAE);
  if (key.contains('leg') || key.contains('quad') || key.contains('glute')) return const Color(0xFF9B83D8);
  if (key.contains('shoulder') || key.contains('delt')) return const Color(0xFFE8B88A);
  if (key.contains('arm') || key.contains('bicep') || key.contains('tricep')) return const Color(0xFFC48BA8);
  if (key.contains('core') || key.contains('ab')) return const Color(0xFF6B8E6B);
  return _Zal.sage;
}

/// Фильтр: исключаем «Кардио», «Гибкость», «Всё тело», «Пресс» и «Косые» —
/// для них нет весов, и они только зашумят радар ДНК тренировок.
bool _isStrengthMuscle(MuscleGroup group) {
  final key = _enumKey(group);
  if (key.contains('cardio')) return false;
  if (key.contains('flex')) return false;
  if (key.contains('full') && key.contains('body')) return false;
  if (key == 'fullbody') return false;
  if (key.contains('core')) return false;
  if (key.contains('abs')) return false;
  if (key.contains('oblique')) return false;
  return true;
}

// SIGNAL / BODY OS — ночная лаборатория движения.
class _Zal {
  static const canvas = Color(0xFF090B11);
  static const paper = Color(0xFF141923);
  static const paperAlt = Color(0xFF1D2430);
  static const ink = Color(0xFFF4F5EF);
  static const muted = Color(0xFF8993A2);
  static const line = Color(0xFF303947);
  static const sage = Color(0xFF626BFF);       // indigo
  static const sageSoft = Color(0xFF242A50);
  static const clay = Color(0xFFFF704D);       // signal orange
  static const claySoft = Color(0xFF3B2524);
  static const slate = Color(0xFF4DE0C1);      // mint-teal
  static const slateSoft = Color(0xFF1B3938);
  static const sand = Color(0xFFD4FF38);       // neon chartreuse
  static const sandSoft = Color(0xFF2D3A1D);
  static const iris = Color(0xFFB87DFF);       // violet accent
  static const irisSoft = Color(0xFF2E2150);
  static const shadow = Color(0x55000000);
}

const List<String> _heroBackgrounds = [
  'assets/images/nature_hero.jpg', 'assets/images/nature_hero2.jpg', 'assets/images/nature_hero3.jpg',
  'assets/images/nature_hero4.jpg', 'assets/images/nature_hero5.jpg', 'assets/images/nature_hero6.jpg',
  'assets/images/nature_hero7.jpg', 'assets/images/nature_hero8.jpg', 'assets/images/nature_hero9.jpg',
  'assets/images/nature_hero10.jpg', 'assets/images/nature_hero11.jpg', 'assets/images/nature_hero12.jpg',
  'assets/images/nature_hero13.jpg', 'assets/images/nature_hero14.jpg', 'assets/images/nature_hero15.jpg',
  'assets/images/nature_hero16.jpg', 'assets/images/nature_hero17.jpg', 'assets/images/nature_hero18.jpg',
  'assets/images/nature_hero19.jpg', 'assets/images/nature_hero20.jpg', 'assets/images/nature_hero21.jpg',
];

const List<String> _backgroundNames = [
  'Тропа', 'Закат 1', 'Закат 2', 'Закат 3', 'Лес', 'Горы', 'Закат 4',
  'Рассвет', 'Поле', 'Река', 'Озеро', 'Море', 'Пляж', 'Пустыня',
  'Водопад', 'Каньон', 'Степь', 'Тайга', 'Луг', 'Дюны', 'Утёс',
];

DateTime? _logDate(dynamic log) {
  try {
    final value = log.date;
    if (value is DateTime) return value;
  } catch (_) {}
  try {
    final value = log.startedAt;
    if (value is DateTime) return value;
  } catch (_) {}
  try {
    final value = log.createdAt;
    if (value is DateTime) return value;
  } catch (_) {}
  try {
    final value = log.performedAt;
    if (value is DateTime) return value;
  } catch (_) {}
  try {
    final value = log.timestamp;
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  } catch (_) {}
  return null;
}

double _logVolume(dynamic log) {
  try {
    final value = log.totalVolume;
    if (value is num) return value.toDouble();
  } catch (_) {}
  try {
    final value = log.volume;
    if (value is num) return value.toDouble();
  } catch (_) {}
  try {
    var total = 0.0;
    final exerciseLogs = log.exercisesLog;
    if (exerciseLogs is List) {
      for (final exercise in exerciseLogs) {
        final sets = exercise.sets;
        if (sets is List) {
          for (final set in sets) {
            final weight = set.weight;
            final reps = set.reps;
            if (weight is num && reps is num) {
              total += weight.toDouble() * reps.toDouble();
            }
          }
        }
      }
    }
    return total;
  } catch (_) {
    return 0;
  }
}

int _statInt(Map<String, dynamic> stats, String key) {
  final value = stats[key];
  return value is num ? value.toInt() : 0;
}

double _statDouble(Map<String, dynamic> stats, String key) {
  final value = stats[key];
  return value is num ? value.toDouble() : 0;
}

int _workoutsFromLogs(FitnessProvider fitness, DateTime today) {
  final monday = DateTime(today.year, today.month, today.day - today.weekday + 1);
  var count = 0;
  for (final log in fitness.logs) {
    final date = _logDate(log);
    if (date == null) continue;
    final day = DateTime(date.year, date.month, date.day);
    if (!day.isBefore(monday) && !day.isAfter(today)) count++;
  }
  return count;
}

int _workoutsThisWeek(FitnessProvider fitness, DateTime today) {
  final fromProvider = _statInt(fitness.getStats(), 'workoutsThisWeek');
  return fromProvider > 0 ? fromProvider : _workoutsFromLogs(fitness, today);
}

class _WeekDay {
  final DateTime date;
  final int workouts;
  final double volume;
  const _WeekDay(this.date, this.workouts, this.volume);
}

List<_WeekDay> _weekDays(FitnessProvider fitness, DateTime today) {
  final monday = DateTime(today.year, today.month, today.day - today.weekday + 1);
  return List.generate(7, (index) {
    final day = monday.add(Duration(days: index));
    if (day.isAfter(DateTime(today.year, today.month, today.day))) {
      return _WeekDay(day, 0, 0);
    }
    final logs = fitness.getLogsForDate(day);
    var volume = 0.0;
    for (final log in logs) {
      volume += _logVolume(log);
    }
    return _WeekDay(day, logs.length, volume);
  });
}

String _number(int value) {
  final source = value.toString();
  final out = StringBuffer();
  for (var i = 0; i < source.length; i++) {
    if (i > 0 && (source.length - i) % 3 == 0) out.write(' ');
    out.write(source[i]);
  }
  return out.toString();
}

String _compactNumber(int value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}м';
  if (value >= 10000) return '${(value / 1000).toStringAsFixed(1)}к';
  return _number(value);
}

String _compactVolume(double value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}м';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}к';
  return value.round().toString();
}

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 6) return 'Доброй ночи';
  if (hour < 12) return 'Доброе утро';
  if (hour < 18) return 'Добрый день';
  return 'Добрый вечер';
}

class HomeScreenSignal extends StatefulWidget {
  final VoidCallback? onToggleTheme;
  const HomeScreenSignal({super.key, this.onToggleTheme});

  @override
  State<HomeScreenSignal> createState() => _HomeScreenSignalState();
}

class _HomeScreenSignalState extends State<HomeScreenSignal> with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _confettiController;
  late final AnimationController _navFloat;
  late final ScrollController _scrollController;
  late final List<_ConfettiParticle> _confettiParticles;
  StreamSubscription<AccelerometerEvent>? _sensorSubscription;

  bool? _weekGoalWasReached;
  bool _reduceMotion = false;
  String _profileName = 'Спортсмен';
  String _heroBackground = _heroBackgrounds[1];
  double _tiltX = 0;
  double _tiltY = 0;

  // Разворачивание блока «Мои цели» — показываем все цели на месте.
  bool _expandedGoals = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250))..forward();
    _confettiController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _navFloat = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..repeat();
    _scrollController = ScrollController();
    _confettiParticles = _makeConfetti();
    _loadPreferences();
    _listenToMotion();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _navFloat.stop();
      } else if (!_navFloat.isAnimating) {
        _navFloat.repeat();
      }
    }
  }

  void _listenToMotion() {
    try {
      _sensorSubscription = accelerometerEventStream().listen((event) {
        if (!mounted) return;
        final nextX = (event.x / 48).clamp(-1.0, 1.0).toDouble();
        final nextY = (event.y / 48).clamp(-1.0, 1.0).toDouble();
        if ((nextX - _tiltX).abs() < 0.035 && (nextY - _tiltY).abs() < 0.035) return;
        setState(() {
          _tiltX = nextX;
          _tiltY = nextY;
        });
      }, onError: (_) {});
    } catch (_) {}
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _profileName = prefs.getString('profile_name') ?? 'Спортсмен';
      _heroBackground = prefs.getString('hero_bg_image') ?? _heroBackgrounds[1];
    });
  }

  @override
  void dispose() {
    _sensorSubscription?.cancel();
    _entranceController.dispose();
    _confettiController.dispose();
    _navFloat.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<_ConfettiParticle> _makeConfetti() {
    final random = math.Random(73);
    const colors = [_Zal.sage, _Zal.clay, _Zal.sand, _Zal.slate, _Zal.iris, _Zal.sage];
    return List.generate(70, (_) => _ConfettiParticle(
      x: random.nextDouble(), y: -random.nextDouble() * 0.7, drift: (random.nextDouble() - 0.5) * 330,
      speed: 0.65 + random.nextDouble() * 0.75, rotation: random.nextDouble() * math.pi * 2,
      spin: (random.nextDouble() - 0.5) * 10, width: 3 + random.nextDouble() * 6,
      height: 5 + random.nextDouble() * 9, color: colors[random.nextInt(colors.length)],
    ));
  }

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();
    if (mounted) setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 350));
    HapticFeedback.lightImpact();
  }

  void _checkWeekGoal(int workouts) {
    final reached = workouts >= _weekGoal;
    if (_weekGoalWasReached == null) {
      _weekGoalWasReached = reached;
      return;
    }
    if (reached && _weekGoalWasReached == false) {
      _weekGoalWasReached = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _confettiController.forward(from: 0);
      });
    } else if (!reached) {
      _weekGoalWasReached = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final fitness = context.watch<FitnessProvider>();
    final nutrition = context.watch<NutritionProvider>();
    final pedometer = context.watch<PedometerProvider>();
    final wellness = context.watch<WellnessProvider>();
    final now = DateTime.now();
    final stats = fitness.getStats();
    final weeklyWorkouts = _workoutsThisWeek(fitness, now);
    _checkWeekGoal(weeklyWorkouts);

    final session = fitness.activeSession;
    final summary = nutrition.getSummaryForDate(now);
    final goals = nutrition.getGoalsForDate(now);
    final navProgress = <double?>[
      null,
      session != null
          ? _safeProgress(session.progressPercent)
          : _safeProgress(_statInt(stats, 'workoutsThisWeek') / 4),
      goals.calories > 0 ? _safeProgress(summary.calories / goals.calories) : 0.0,
      _safeProgress(pedometer.progress),
    ];

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: Stack(
        children: [
          SafeArea(
            top: false, bottom: false,
            child: RefreshIndicator(
              color: _Zal.sage, backgroundColor: _Zal.paper, displacement: 48,
              onRefresh: _refresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(child: _heroHeader(fitness, nutrition, pedometer)),
                  SliverToBoxAdapter(child: _appear(0.10, _todaySection(fitness, nutrition))),
                  SliverToBoxAdapter(child: _appear(0.24, _goalsSection(fitness))),
                  SliverToBoxAdapter(child: _appear(0.38, _volumeSection(fitness, stats))),
                  SliverToBoxAdapter(child: _appear(0.52, _streakSection(fitness, stats))),
                  SliverToBoxAdapter(child: _appear(0.64, _wellnessSection(wellness, nutrition))),
                  SliverToBoxAdapter(child: _appear(0.74, _quickStartSection(fitness))),
                  // Отступ под плавающие острова навбара.
                  const SliverToBoxAdapter(child: SizedBox(height: 132)),
                ],
              ),
            ),
          ),
          Positioned.fill(child: IgnorePointer(child: _confettiLayer())),
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: _NavBar(
              index: 0,
              onSelect: _goTab,
              progress: navProgress,
              liveWorkout: session != null,
              bottomInset: MediaQuery.paddingOf(context).bottom,
              entrance: _entranceController,
              float: _navFloat,
              reduceMotion: _reduceMotion,
            ),
          ),
        ],
      ),
    );
  }

  Widget _appear(double delay, Widget child) {
    if (_reduceMotion) return child;
    return AnimatedBuilder(
      animation: _entranceController,
      child: child,
      builder: (context, content) {
        final t = ((_entranceController.value - delay) / (1 - delay)).clamp(0.0, 1.0).toDouble();
        final eased = Curves.easeOutCubic.transform(t);
        return Opacity(
          opacity: eased,
          child: Transform.translate(offset: Offset(0, 25 * (1 - eased)), child: content),
        );
      },
    );
  }

  Widget _confettiLayer() {
    return AnimatedBuilder(
      animation: _confettiController,
      builder: (context, _) {
        final progress = _confettiController.value;
        if (progress <= 0 || progress >= 1) return const SizedBox.shrink();
        return CustomPaint(size: Size.infinite, painter: _ConfettiPainter(progress, _confettiParticles));
      },
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HERO — фото до верха, метрики поверх фото, скругление 30
  // ═════════════════════════════════════════════════════════
  Widget _heroHeader(FitnessProvider fitness, NutritionProvider nutrition, PedometerProvider pedometer) {
    final today = DateTime.now();
    final summary = nutrition.getSummaryForDate(today);
    final weekly = _workoutsThisWeek(fitness, today);
    final stepProgress = pedometer.goal <= 0 ? 0.0 : _safeProgress(pedometer.steps / pedometer.goal);
    final topInset = MediaQuery.paddingOf(context).top;
    final dateLabel = '${today.day.toString().padLeft(2, '0')}.${today.month.toString().padLeft(2, '0')}';

    Widget metric(String value, String label, Color accent) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.only(left: 10),
          decoration: BoxDecoration(border: Border(left: BorderSide(color: accent, width: 2))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 26, height: .9, letterSpacing: .3,
                    shadows: [Shadow(color: Colors.black.withOpacity(.6), blurRadius: 10)])),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: .9)),
          ]),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        child: GestureDetector(
          onTap: _openProfileScreen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 356),
            child: Stack(children: [
              Positioned.fill(
                child: Transform.scale(
                  scale: 1.045,
                  child: Transform.translate(
                    offset: Offset(_tiltX * 5, _tiltY * 4),
                    child: _AppImage(path: _heroBackground, fit: BoxFit.cover, fallback: const ColoredBox(color: _Zal.canvas)),
                  ),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(.20),
                        Colors.black.withOpacity(.45),
                        Colors.black.withOpacity(.78),
                        _Zal.canvas.withOpacity(.98),
                      ],
                      stops: const [0.0, 0.42, 0.76, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _SignalGridPainter())),
              ),
              Positioned(right: -40, top: 60, child: IgnorePointer(child: Container(
                width: 220, height: 220,
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _Zal.sage.withOpacity(.20), width: 1)),
              ))),
              Padding(
                padding: EdgeInsets.fromLTRB(18, topInset + 12, 18, 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    GestureDetector(
                      onTap: _openProfileScreen,
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(color: _Zal.sage, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.fingerprint_rounded, color: _Zal.canvas, size: 24),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('ZAL / BODY OS', style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1.6)),
                      const SizedBox(height: 2),
                      Text(_profileName.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.0)),
                    ])),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                      decoration: BoxDecoration(border: Border.all(color: _Zal.line), borderRadius: BorderRadius.circular(2)),
                      child: Text(dateLabel, style: GoogleFonts.spaceMono(color: _Zal.ink, fontSize: 9, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 6),
                    _heroBtn(Icons.wallpaper_rounded, _chooseHeroBackground),
                    const SizedBox(width: 6),
                    _heroBtn(Icons.tune_rounded, _openSettings),
                  ]),
                  const SizedBox(height: 18),
                  Row(children: [
                    Container(width: 6, height: 6, decoration: const BoxDecoration(color: _Zal.sand, shape: BoxShape.circle)),
                    const SizedBox(width: 7),
                    Text('SYSTEM ONLINE  /  ${_greeting().toUpperCase()}',
                        style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7.5, letterSpacing: 1.0)),
                  ]),
                  const SizedBox(height: 10),
                  Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('MOVE\nBEYOND',
                          style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 58, height: .78, letterSpacing: 1.2)),
                      const SizedBox(height: 10),
                      Text('ТВОЁ ТЕЛО — ТВОЯ СИСТЕМА.',
                          style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1.3)),
                    ])),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 110, height: 110,
                      child: Stack(alignment: Alignment.center, children: [
                        Transform.rotate(angle: -.35, child: Container(
                          width: 110, height: 110,
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _Zal.line, width: 1.2)),
                        )),
                        ClipOval(child: SizedBox(width: 70, height: 70, child: Opacity(
                          opacity: .32,
                          child: _AppImage(path: _heroBackground, fit: BoxFit.cover, fallback: const ColoredBox(color: _Zal.paperAlt)),
                        ))),
                        Container(
                          width: 94, height: 94,
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _Zal.paperAlt, width: 7)),
                          child: CircularProgressIndicator(
                            value: stepProgress, strokeWidth: 7, strokeCap: StrokeCap.square,
                            backgroundColor: Colors.transparent, valueColor: const AlwaysStoppedAnimation(_Zal.sand),
                          ),
                        ),
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('${(stepProgress * 100).round()}%',
                              style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 19, fontWeight: FontWeight.w700)),
                          Text('DAILY\nLOAD', textAlign: TextAlign.center,
                              style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 6, height: 1.2, letterSpacing: 1.0)),
                        ]),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
                    decoration: BoxDecoration(
                      color: _Zal.paper.withOpacity(.90),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: _Zal.line),
                    ),
                    child: Column(children: [
                      Row(children: [
                        Text('TODAY TELEMETRY', style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7.5, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                        const Spacer(),
                        Container(width: 6, height: 6, decoration: const BoxDecoration(color: _Zal.slate, shape: BoxShape.circle)),
                        const SizedBox(width: 6),
                        Text('LIVE', style: GoogleFonts.spaceMono(color: _Zal.slate, fontSize: 7.5, fontWeight: FontWeight.w700)),
                      ]),
                      const SizedBox(height: 12),
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(_number(pedometer.steps), maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.spaceMono(color: _Zal.ink, fontSize: 27, fontWeight: FontWeight.w700, letterSpacing: -1.5)),
                          const SizedBox(height: 3),
                          Text('STEPS', style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7.5, letterSpacing: 1.2)),
                        ])),
                        _heroStat('$weekly', 'WORKOUTS'),
                        Container(width: 1, height: 34, color: _Zal.line, margin: const EdgeInsets.symmetric(horizontal: 12)),
                        _heroStat('${summary.calories.round()}', 'KCAL'),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(1),
                            child: SizedBox(
                              height: 5,
                              child: LinearProgressIndicator(
                                value: _safeProgress(weekly / _weekGoal),
                                backgroundColor: _Zal.paperAlt,
                                valueColor: const AlwaysStoppedAnimation<Color>(_Zal.sand),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text('$weekly/$_weekGoal', style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 10, fontWeight: FontWeight.w700)),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: Text('PERSONAL PERFORMANCE INTERFACE',
                        style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 6.5, letterSpacing: 1.0))),
                    Text('V. 02.6', style: GoogleFonts.spaceMono(color: _Zal.line, fontSize: 7.5)),
                  ]),
                ]),
              ),
            ]),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
        child: Row(children: [
          Expanded(child: _editorialAction(Icons.shopping_bag_outlined, 'ПОКУПКИ', () => _openShoppingMode(nutrition), false)),
          const SizedBox(width: 9),
          Expanded(child: _editorialAction(Icons.add_rounded, 'В КЛАДОВУЮ', () => _openAddPantry(nutrition), true)),
        ]),
      ),
    ]);
  }

  Widget _heroStat(String value, String label) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(value, style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 24, height: .9, letterSpacing: .3)),
    const SizedBox(height: 3),
    Text(label, style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: 1.0)),
  ]);

  Widget _heroBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: _Zal.paper,
      child: InkWell(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: Container(
          width: 40, height: 40,
          decoration: BoxDecoration(border: Border.all(color: _Zal.line)),
          child: Icon(icon, color: _Zal.ink, size: 17),
        ),
      ),
    );
  }

  Widget _editorialAction(IconData icon, String label, VoidCallback onTap, bool filled) {
    final bgColor = filled ? _Zal.sage : _Zal.paper;
    final fgColor = filled ? _Zal.canvas : _Zal.ink;
    return Material(
      color: bgColor,
      child: InkWell(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          decoration: BoxDecoration(border: Border.all(color: filled ? _Zal.sage : _Zal.line)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 15, color: fgColor),
            const SizedBox(width: 8),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.spaceMono(color: fgColor, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: .6))),
          ]),
        ),
      ),
    );
  }

  Future<void> _openSettings() async {
    HapticFeedback.mediumImpact();
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _SettingsSheet(
        profileName: _profileName,
        backgroundName: _backgroundNames[_heroBackgrounds.indexOf(_heroBackground).clamp(0, 20).toInt()],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'profile': await _openProfileScreen(); break;
      case 'theme': await showHomeScreenStyleSelector(context); break;
      case 'background': await _chooseHeroBackground(); break;
    }
  }

  Future<void> _openProfileScreen() async {
    HapticFeedback.mediumImpact();
    final fitness = context.read<FitnessProvider>();
    final stats = fitness.getStats();
    final result = await Navigator.push<ProfileResult>(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          initialName: _profileName,
          initialEmoji: '💪',
          initialImagePath: '',
          level: 1 + (_statInt(stats, 'totalWorkouts') ~/ 3),
          streak: _statInt(stats, 'currentStreak'),
          totalWorkouts: _statInt(stats, 'totalWorkouts'),
          totalVolume: _statDouble(stats, 'totalVolume'),
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() => _profileName = result.name);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', result.name);
    HapticFeedback.lightImpact();
  }

  Future<void> _chooseHeroBackground() async {
    final selected = await showModalBottomSheet<String>(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (sheetContext) => _BackgroundPickerSheet(selected: _heroBackground, backgrounds: _heroBackgrounds, labels: _backgroundNames),
    );
    if (!mounted || selected == null || selected == _heroBackground) return;
    setState(() => _heroBackground = selected);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hero_bg_image', selected);
    HapticFeedback.lightImpact();
  }

  // ═════════════════════════════════════════════════════════
  //  01 · СЕГОДНЯ — общий фон на всю ширину экрана
  // ═════════════════════════════════════════════════════════
  Widget _todaySection(FitnessProvider fitness, NutritionProvider nutrition) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 26, 18, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('01', style: GoogleFonts.bebasNeue(color: _Zal.sand, fontSize: 38, height: .8, letterSpacing: 1)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ТРЕНИРОВКА / ПИТАНИЕ — ОДИН ПЛАН', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: 1.0)),
                    const SizedBox(height: 4),
                    Text('СЕГОДНЯ', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 30, height: .9, letterSpacing: 1.1)),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Общий фон — на всю ширину экрана.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _Zal.paper,
            border: Border(
              top: BorderSide(color: _Zal.line),
              bottom: BorderSide(color: _Zal.line),
            ),
          ),
          child: Column(
            children: [
              _workoutFocusCard(fitness),
              const SizedBox(height: 12),
              _nutritionTile(nutrition),
            ],
          ),
        ),
      ],
    );
  }

  Widget _workoutFocusCard(FitnessProvider fitness) {
    final session = fitness.activeSession;
    final wellbeing = fitness.getTodayWellbeing();
    WorkoutProgram? activeProgram;
    if (session != null) {
      try { activeProgram = fitness.programs.firstWhere((p) => p.id == session.programId); } catch (_) {}
    }

    late final String eyebrow;
    late final String title;
    late final String description;
    late final String buttonLabel;
    late final IconData icon;
    late final VoidCallback onTap;

    if (session != null) {
      eyebrow = 'ПРОДОЛЖИТЬ СЕССИЮ';
      title = activeProgram?.name ?? 'Активная тренировка';
      description = 'День ${session.currentDayIndex + 1} · ${(_safeProgress(session.progressPercent) * 100).round()}% выполнено';
      buttonLabel = 'Продолжить';
      icon = Icons.play_arrow_rounded;
      onTap = () {
        HapticFeedback.lightImpact();
        if (activeProgram == null) { _quickStartWorkout(fitness); return; }
        Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: ActiveProgramScreen(program: activeProgram!, isDark: true))));
      };
    } else if (wellbeing == null) {
      eyebrow = 'ПЕРЕД СТАРТОМ';
      title = 'Как ты себя чувствуешь?';
      description = 'Отметь состояние и настрой нагрузку под сегодня';
      buttonLabel = 'Отметить состояние';
      icon = Icons.spa_rounded;
      onTap = _openWellbeing;
    } else {
      eyebrow = 'СЛЕДУЮЩИЙ ШАГ';
      title = 'Время двигаться.';
      description = 'Собери тренировку под сегодняшний день';
      buttonLabel = 'Начать тренировку';
      icon = Icons.bolt_rounded;
      onTap = () => _quickStartWorkout(fitness);
    }

    final progress = session == null ? 0.0 : _safeProgress(session.progressPercent);
    final String? targetBg = activeProgram?.backgroundImage;
    final hasBg = targetBg != null && targetBg.isNotEmpty;

    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(4)),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        if (hasBg)
          Positioned.fill(child: _AppImage(path: targetBg, fit: BoxFit.cover, fallback: const ColoredBox(color: _Zal.sage))),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: hasBg ? null : _Zal.sage,
              gradient: hasBg
                  ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Colors.black.withOpacity(.50), Colors.black.withOpacity(.88)])
                  : null,
            ),
          ),
        ),
        if (!hasBg)
          Positioned(right: -14, top: -38, child: Icon(icon, size: 168, color: Colors.white.withOpacity(.06))),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 33, height: 33, color: _Zal.canvas,
                  child: Icon(icon, color: _Zal.sand, size: 19)),
              const SizedBox(width: 10),
              Expanded(child: Text(eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceMono(color: Colors.white.withOpacity(.8), fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1.3))),
              if (session != null)
                Text('${(progress * 100).round()}%', style: GoogleFonts.bebasNeue(color: _Zal.sand, fontSize: 22, height: .9)),
            ]),
            const SizedBox(height: 15),
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(color: Colors.white, fontSize: 22, height: 1.06, fontWeight: FontWeight.w900, letterSpacing: -.8)),
            const SizedBox(height: 6),
            Text(description, style: GoogleFonts.inter(color: Colors.white.withOpacity(.82), fontSize: 11.5, height: 1.4)),
            if (session != null) ...[
              const SizedBox(height: 14),
              _ProgressTrack(value: progress, color: _Zal.sand, trackColor: Colors.white.withOpacity(.20), height: 6),
            ],
            const SizedBox(height: 16),
            Material(
              color: _Zal.canvas,
              child: InkWell(
                onTap: () { HapticFeedback.selectionClick(); onTap(); },
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(border: Border.all(color: _Zal.sand, width: 1.2)),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(icon, size: 18, color: _Zal.sand),
                    const SizedBox(width: 8),
                    Flexible(child: Text(buttonLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: .4))),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 15, color: _Zal.sand),
                  ]),
                ),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _nutritionTile(NutritionProvider nutrition) {
    final today = DateTime.now();
    final summary = nutrition.getSummaryForDate(today);
    final goals = nutrition.getGoalsForDate(today);
    final kcal = summary.calories.toDouble();
    final goal = goals.calories.toDouble();
    final progress = goal <= 0 ? 0.0 : _safeProgress(kcal / goal);
    final program = nutrition.activeProgram;

    if (program == null) {
      return Material(
        color: _Zal.sandSoft,
        child: InkWell(
          onTap: () { HapticFeedback.selectionClick(); _openProgramsHub(); },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(border: Border.all(color: _Zal.line)),
            child: Row(children: [
              Container(width: 46, height: 46, color: _Zal.sand,
                  child: const Icon(Icons.restaurant_menu_rounded, color: _Zal.canvas, size: 22)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ПИТАНИЕ БЕЗ ХАОСА', style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: 1.0)),
                const SizedBox(height: 3),
                Text('Собери свой рацион', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -.4)),
                const SizedBox(height: 3),
                Text('Настрой цели и следи за балансом дня', maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10.5, height: 1.3)),
              ])),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, color: _Zal.sand, size: 18),
            ]),
          ),
        ),
      );
    }

    return Material(
      color: _Zal.sandSoft,
      child: InkWell(
        onTap: () { HapticFeedback.selectionClick(); _openPlanTracker(); },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(border: Border.all(color: _Zal.line)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 33, height: 33, color: _Zal.sand,
                  child: const Icon(Icons.restaurant_rounded, color: _Zal.canvas, size: 18)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ТВОЙ ПЛАН ПИТАНИЯ', style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: 1.0)),
                const SizedBox(height: 2),
                Text(program.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: -.3)),
              ])),
              const Icon(Icons.north_east_rounded, color: _Zal.sand, size: 16),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${kcal.round()}', style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 38, height: .9, letterSpacing: -.5)),
                const SizedBox(height: 4),
                Text('ИЗ ${goal.round()} ККАЛ', style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: .5)),
                const SizedBox(height: 8),
                Text(kcal > goal ? 'ПЕРЕБОР ${(kcal - goal).round()} ККАЛ' : 'ОСТАЛОСЬ ${(goal - kcal).round().clamp(0, 999999)} ККАЛ',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceMono(color: kcal > goal ? _Zal.clay : _Zal.sand, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: .4)),
                const SizedBox(height: 9),
                _ProgressTrack(value: progress, color: _Zal.sand, trackColor: _Zal.sand.withOpacity(.16), height: 6),
              ])),
              const SizedBox(width: 16),
              _ProgressRing(value: progress, size: 76, color: _Zal.sand, track: _Zal.sand.withOpacity(.16), label: '${(progress * 100).round()}%'),
            ]),
          ]),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  02 · МОИ ЦЕЛИ — стильный и защищённый блок
  // ═════════════════════════════════════════════════════════
  Widget _goalsSection(FitnessProvider fitness) {
    List<FitnessTarget> targets;
    try {
      targets = List<FitnessTarget>.from(fitness.activeTargets);
    } catch (_) {
      targets = <FitnessTarget>[];
    }
    return _StudioSection(
      number: '02', title: 'Мои цели', caption: 'К ЧЕМУ ТЫ ИДЁШЬ',
      action: targets.isEmpty ? 'Добавить' : 'Все', onAction: _openTargets,
      child: _goalsCard(fitness, targets),
    );
  }

  Widget _goalsCard(FitnessProvider fitness, List<FitnessTarget> targets) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _Zal.line),
      ),
      child: Stack(children: [
        Positioned(right: -30, top: -40, child: IgnorePointer(child: Container(
          width: 150, height: 150,
          decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [_Zal.claySoft, Colors.transparent])),
        ))),
        if (targets.isEmpty)
          _goalsEmpty()
        else
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const _TinyIcon(icon: Icons.flag_rounded, color: _Zal.clay, background: _Zal.claySoft),
              const SizedBox(width: 10),
              Expanded(child: Text('АКТИВНЫХ ЦЕЛЕЙ: ${targets.length}', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 8.5, fontWeight: FontWeight.w700, letterSpacing: .6))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                color: _Zal.canvas,
                child: Text('ДО ${(targets.fold<double>(0, (m, t) => math.max(m, _safeProgress(t.progressPercent))) * 100).round()}%',
                    style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .5)),
              ),
            ]),
            const SizedBox(height: 13),
            _goalFeatured(targets.first, fitness),
            if (targets.length > 1) ...[
              const SizedBox(height: 10),
              ...(_expandedGoals ? targets.skip(1) : targets.skip(1).take(2)).map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _goalRow(t, fitness),
              )),
            ],
            if (targets.length > 3)
              Align(
                alignment: Alignment.centerLeft,
                child: Material(
                  color: _Zal.canvas,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _expandedGoals = !_expandedGoals);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(border: Border.all(color: _Zal.line)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(
                          _expandedGoals ? 'СВЕРНУТЬ' : 'ЕЩЁ ${targets.length - 3}',
                          style: GoogleFonts.spaceMono(color: _Zal.ink, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .5),
                        ),
                        const SizedBox(width: 6),
                        AnimatedRotation(
                          turns: _expandedGoals ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 220),
                          child: const Icon(Icons.keyboard_arrow_down_rounded, color: _Zal.muted, size: 16),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
      ]),
    );
  }

  Widget _goalsEmpty() {
    return Material(
      color: _Zal.sageSoft,
      child: InkWell(
        onTap: () { HapticFeedback.selectionClick(); _openTargets(); },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          decoration: BoxDecoration(border: Border.all(color: _Zal.sage.withOpacity(.40))),
          child: Column(children: [
            Container(width: 56, height: 56, color: _Zal.canvas,
                child: const Icon(Icons.flag_outlined, color: _Zal.sage, size: 26)),
            const SizedBox(height: 12),
            Text('ПОСТАВЬ ПЕРВУЮ ЦЕЛЬ', style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 24, letterSpacing: .4)),
            const SizedBox(height: 5),
            Text('Жим 100 кг, 12 тренировок за месяц или минус 4 кг — цель превращает усилие в результат',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, height: 1.4)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: _Zal.sage, border: Border.all(color: _Zal.sage)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.add_rounded, color: _Zal.canvas, size: 16),
                const SizedBox(width: 6),
                Text('СОЗДАТЬ ЦЕЛЬ', style: GoogleFonts.spaceMono(color: _Zal.canvas, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .5)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _goalFeatured(FitnessTarget target, FitnessProvider fitness) {
    Exercise? exercise;
    final exerciseId = target.exerciseId;
    if (exerciseId != null && exerciseId.isNotEmpty) {
      try { exercise = fitness.exercises.firstWhere((item) => item.id == exerciseId); } catch (_) {}
    }
    final name = target.name.trim().isEmpty ? 'Личная цель' : target.name.trim();
    final accent = target.accentColor;
    final progress = _safeProgress(target.progressPercent);
    final emoji = exercise != null ? _exerciseEmoji(exercise.exerciseType) : _targetEmoji(target.type);
    final imagePath = exercise?.imageUrl;
    final done = progress >= 0.999;

    return Material(
      color: accent.withOpacity(.10),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: FitnessTargetDetailsScreen(target: target, isDark: true))));
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(border: Border.all(color: accent.withOpacity(.45))),
          child: Row(children: [
            SizedBox(
              width: 68, height: 68,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: Duration(milliseconds: _reduceMotion ? 0 : 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => CircularProgressIndicator(
                      value: v, strokeWidth: 6, strokeCap: StrokeCap.butt,
                      backgroundColor: _Zal.line, valueColor: AlwaysStoppedAnimation(accent),
                    ),
                  ),
                ),
                Container(
                  width: 46, height: 46, clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: _Zal.canvas, border: Border.all(color: _Zal.line)),
                  child: imagePath != null && imagePath.isNotEmpty
                      ? _AppImage(path: imagePath, fit: BoxFit.cover, fallback: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))))
                      : Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
                ),
              ]),
            ),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  color: _Zal.canvas,
                  child: Text(done ? 'ВЫПОЛНЕНО' : 'ГЛАВНАЯ ЦЕЛЬ',
                      style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 7, fontWeight: FontWeight.w800, letterSpacing: .6)),
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(_targetTypeLabel(target.type), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7.5, fontWeight: FontWeight.w700, letterSpacing: .5))),
              ]),
              const SizedBox(height: 6),
              Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 15.5, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: -.3)),
              const SizedBox(height: 9),
              Row(children: [
                Expanded(child: _ProgressTrack(value: progress, color: accent, trackColor: _Zal.line, height: 5)),
                const SizedBox(width: 9),
                Text('${(progress * 100).round()}%', style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 19, height: 1)),
              ]),
            ])),
            const SizedBox(width: 4),
            Icon(done ? Icons.verified_rounded : Icons.arrow_outward_rounded, color: done ? _Zal.sand : _Zal.muted, size: 16),
          ]),
        ),
      ),
    );
  }

  Widget _goalRow(FitnessTarget target, FitnessProvider fitness) {
    Exercise? exercise;
    final exerciseId = target.exerciseId;
    if (exerciseId != null && exerciseId.isNotEmpty) {
      try { exercise = fitness.exercises.firstWhere((item) => item.id == exerciseId); } catch (_) {}
    }
    final name = target.name.trim().isEmpty ? 'Личная цель' : target.name.trim();
    final accent = target.accentColor;
    final progress = _safeProgress(target.progressPercent);
    final emoji = exercise != null ? _exerciseEmoji(exercise.exerciseType) : _targetEmoji(target.type);
    final imagePath = exercise?.imageUrl;

    return Material(
      color: _Zal.canvas,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: FitnessTargetDetailsScreen(target: target, isDark: true))));
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
          decoration: BoxDecoration(border: Border.all(color: _Zal.line)),
          child: Row(children: [
            Container(
              width: 38, height: 38, clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: accent.withOpacity(.16), border: Border.all(color: _Zal.line, width: .8)),
              child: imagePath != null && imagePath.isNotEmpty
                  ? _AppImage(path: imagePath, fit: BoxFit.cover, fallback: Center(child: Text(emoji, style: const TextStyle(fontSize: 17))))
                  : Center(child: Text(emoji, style: const TextStyle(fontSize: 17))),
            ),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              _ProgressTrack(value: progress, color: accent, trackColor: _Zal.line, height: 4),
            ])),
            const SizedBox(width: 10),
            Text('${(progress * 100).round()}%', style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 17, height: 1)),
            const SizedBox(width: 2),
            const Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 18),
          ]),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  03 · ОБЪЁМ И РЕГУЛЯРНОСТЬ
  // ═════════════════════════════════════════════════════════
  Widget _volumeSection(FitnessProvider fitness, Map<String, dynamic> stats) {
    final week = _weekDays(fitness, DateTime.now());
    return _StudioSection(
      number: '03', title: 'Объём и регулярность', caption: 'ТОННАЖ ПО ДНЯМ НЕДЕЛИ',
      action: 'Журнал', onAction: _openWorkoutLog,
      child: _weeklyAnalyticsCard(week, stats),
    );
  }

  Widget _weeklyAnalyticsCard(List<_WeekDay> week, Map<String, dynamic> stats) {
    final hasData = week.any((day) => day.workouts > 0);
    final totalVolume = week.fold<double>(0, (sum, day) => sum + day.volume);
    final activeDays = week.where((day) => day.workouts > 0).length;
    final average = totalVolume / 7;
    final streak = _statInt(stats, 'currentStreak');
    var bestIndex = -1;
    var bestVolume = 0.0;
    for (var i = 0; i < week.length; i++) {
      if (week[i].volume > bestVolume) { bestVolume = week[i].volume; bestIndex = i; }
    }
    const labels = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _Zal.line),
      ),
      child: Stack(children: [
        Positioned(right: -20, top: -20, child: IgnorePointer(child: Container(width: 120, height: 120,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [_Zal.sageSoft, Colors.transparent]))))),
        Positioned(left: -30, bottom: -30, child: IgnorePointer(child: Container(width: 150, height: 150,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [_Zal.slateSoft, Colors.transparent]))))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const _TinyIcon(icon: Icons.query_stats_rounded, color: _Zal.sage, background: _Zal.sageSoft),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('НЕДЕЛЬНЫЙ ОТЧЁТ', style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7.5, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
              const SizedBox(height: 2),
              Text('Тоннаж по дням', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 17, fontWeight: FontWeight.w900)),
            ])),
            if (streak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                color: _Zal.claySoft,
                child: Text('🔥 $streak', style: GoogleFonts.inter(color: _Zal.clay, fontSize: 11, fontWeight: FontWeight.w900)),
              ),
          ]),
          const SizedBox(height: 17),
          if (!hasData)
            _analyticsEmpty()
          else ...[
            Row(children: [
              Expanded(child: _LightMetric(value: '${_compactVolume(totalVolume)} кг', label: 'ТОННАЖ', icon: '↗', color: _Zal.sage)),
              const SizedBox(width: 8),
              Expanded(child: _LightMetric(value: '${_compactVolume(average)} кг', label: 'СРЕДНЕЕ / ДЕНЬ', icon: '∿', color: _Zal.slate)),
              const SizedBox(width: 8),
              Expanded(child: _LightMetric(value: '$activeDays / 7', label: 'АКТИВНЫЕ ДНИ', icon: '◷', color: _Zal.clay)),
            ]),
            const SizedBox(height: 22),
            SizedBox(height: 128, width: double.infinity, child: CustomPaint(painter: _WeeklyChartPainter(week.map((day) => day.volume).toList()))),
            const SizedBox(height: 9),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) => Text(labels[i],
                  style: GoogleFonts.spaceMono(color: i == DateTime.now().weekday - 1 ? _Zal.sage : _Zal.muted, fontSize: 7.5, fontWeight: FontWeight.w700))),
            ),
            const SizedBox(height: 15),
            Container(height: 1, color: _Zal.line),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.emoji_events_rounded, color: _Zal.sand, size: 16),
              const SizedBox(width: 7),
              Expanded(child: Text(
                bestIndex >= 0 ? 'Лучший день: ${labels[bestIndex]} · ${_compactVolume(bestVolume)} кг' : 'Продолжай — здесь появится твой лучший день',
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10, fontWeight: FontWeight.w700),
              )),
              Text('$streak дн. серия', style: GoogleFonts.inter(color: _Zal.clay, fontSize: 9, fontWeight: FontWeight.w800)),
            ]),
          ],
        ]),
      ]),
    );
  }

  Widget _analyticsEmpty() {
    return Container(
      width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 15),
      decoration: BoxDecoration(color: _Zal.sageSoft, border: Border.all(color: _Zal.line)),
      child: Column(children: [
        const Icon(Icons.insights_rounded, color: _Zal.sage, size: 27),
        const SizedBox(height: 8),
        Text('Пока нет данных для графика', style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Проведи первую тренировку — и мы покажем динамику', textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10, height: 1.4)),
      ]),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  04 · СЕРИЯ + НАГРАДЫ (с высококачественной ДНК-диаграммой)
  // ═════════════════════════════════════════════════════════
  Widget _streakSection(FitnessProvider fitness, Map<String, dynamic> stats) {
    final week = _weekDays(fitness, DateTime.now());
    final badges = _earnedBadges(stats);
    final records = _personalRecords(fitness, stats);
    return _StudioSection(
      number: '04', title: 'Серия', caption: 'РИТМ, КОТОРЫЙ ДЕРЖИТ ФОРМУ',
      action: 'Прогресс', onAction: _openProgress,
      child: Column(children: [
        _streakCard(stats, week, fitness),
        if (badges.isNotEmpty) ...[const SizedBox(height: 17), _horizontalTagList('ДОСТИЖЕНИЯ', badges)],
        if (records.isNotEmpty) ...[const SizedBox(height: 17), _horizontalTagList('ЛИЧНЫЕ РЕКОРДЫ', records)],
      ]),
    );
  }

  Widget _streakCard(Map<String, dynamic> stats, List<_WeekDay> week, FitnessProvider fitness) {
    final streak = _statInt(stats, 'currentStreak');
    final workouts = week.fold<int>(0, (sum, day) => sum + day.workouts);
    final activeDays = week.where((day) => day.workouts > 0).length;
    final muscleData = fitness.getTonnageByMuscle();

    // Фильтруем «пустые» группы без весов.
    final allMuscles = MuscleGroup.values.where(_isStrengthMuscle).toList();

    final muscleVolumes = allMuscles.map((group) => muscleData[group]?.totalVolume ?? 0.0).toList();
    final maxVolume = muscleVolumes.isEmpty ? 0.0 : muscleVolumes.reduce((a, b) => a > b ? a : b);
    final activeMuscles = allMuscles.where((group) => (muscleData[group]?.totalVolume ?? 0) > 0).toList()
      ..sort((a, b) {
        final av = muscleData[a]?.totalVolume ?? 0;
        final bv = muscleData[b]?.totalVolume ?? 0;
        return bv.compareTo(av);
      });
    final totalSets = activeMuscles.fold<int>(0, (sum, group) => sum + (muscleData[group]?.totalSets ?? 0));
    final radarValues = muscleVolumes.map((volume) => maxVolume <= 0 ? 0.0 : (volume / maxVolume).clamp(0.0, 1.0).toDouble()).toList();
    final radarLabels = allMuscles.map((group) => group.displayName).toList();

    String formatVolume(double value) {
      if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(2)} млн кг';
      if (value >= 10000) return '${(value / 1000).toStringAsFixed(1)} т';
      if (value >= 1000) return '${(value / 1000).toStringAsFixed(2)} т';
      return '${value.toStringAsFixed(0)} кг';
    }

    final strongestMuscle = activeMuscles.isNotEmpty ? activeMuscles.first.displayName : '—';
    final totalVolume = activeMuscles.fold<double>(0, (sum, group) => sum + (muscleData[group]?.totalVolume ?? 0));

    final muscleColors = [
      _Zal.clay,
      _Zal.sand,
      _Zal.slate,
      _Zal.iris,
      _Zal.sage,
      const Color(0xFFFFD18B),
    ];
    Color muscleColor(int index) => muscleColors[index % muscleColors.length];

    return _PressCard(
      onTap: _openProgress,
      color: _Zal.paper,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(color: _Zal.claySoft, borderRadius: BorderRadius.circular(13)),
                  child: const Icon(Icons.biotech_rounded, color: _Zal.clay, size: 20),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TRAINING DNA', style: GoogleFonts.spaceMono(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: _Zal.muted)),
                      const SizedBox(height: 2),
                      Text('ДНК ТРЕНИРОВОК', style: GoogleFonts.bebasNeue(fontSize: 26, height: 0.9, letterSpacing: 0.5, color: _Zal.ink)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  color: _Zal.canvas,
                  child: Text('${allMuscles.length} ГРУПП', style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1, color: _Zal.sand)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('MUSCLE INTELLIGENCE', style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.5, color: _Zal.muted)),
                      const SizedBox(height: 2),
                      Text('Карта мышечной нагрузки', style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w900, color: _Zal.ink)),
                    ],
                  ),
                ),
                Text('LIFETIME', style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: _Zal.muted)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (allMuscles.isNotEmpty)
            SizedBox(
              width: double.infinity,
              height: 430,
              child: CustomPaint(
                painter: _TrainingDnaPainter(
                  values: radarValues,
                  labels: radarLabels,
                  volumes: muscleVolumes,
                  color: _Zal.clay,
                  gridColor: _Zal.ink.withOpacity(.12),
                  textColor: _Zal.ink,
                  mutedColor: _Zal.muted,
                ),
              ),
            )
          else
            const SizedBox(height: 220, child: Center(child: Text('Пока нет данных о мышечных группах', style: TextStyle(color: _Zal.muted)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
            child: Row(
              children: [
                Container(width: 7, height: 7, color: _Zal.clay),
                const SizedBox(width: 7),
                Text('ОТНОСИТЕЛЬНЫЙ ТОННАЖ', style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1, color: _Zal.muted)),
                const Spacer(),
                Text('МАКСИМУМ = 100%', style: GoogleFonts.spaceMono(fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: .7, color: _Zal.muted)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
              decoration: BoxDecoration(color: _Zal.canvas, border: Border.all(color: _Zal.line)),
              child: Row(
                children: [
                  Expanded(child: _DnaMetricForm(label: 'ГРУППЫ', value: '${activeMuscles.length}/${allMuscles.length}', icon: Icons.bubble_chart_rounded)),
                  Container(width: 1, height: 34, color: _Zal.line),
                  Expanded(child: _DnaMetricForm(label: 'ОБЩИЙ ОБЪЁМ', value: formatVolume(totalVolume), icon: Icons.monitor_weight_outlined)),
                  Container(width: 1, height: 34, color: _Zal.line),
                  Expanded(child: _DnaMetricForm(label: 'ЛИДЕР', value: strongestMuscle, icon: Icons.trending_up_rounded)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 20),
              childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              collapsedIconColor: _Zal.muted,
              iconColor: _Zal.clay,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              title: Text('ПОДРОБНАЯ АНАЛИТИКА', style: GoogleFonts.spaceMono(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: _Zal.ink)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Мышцы, тоннаж и активность', style: GoogleFonts.inter(fontSize: 10, color: _Zal.muted)),
              ),
              children: [
                Row(
                  children: [
                    Text('МЫШЕЧНЫЕ ГРУППЫ', style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: _Zal.muted)),
                    const Spacer(),
                    Text('${activeMuscles.length} АКТИВНЫХ', style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w700, color: _Zal.clay)),
                  ],
                ),
                const SizedBox(height: 13),
                if (activeMuscles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text('Данные появятся после выполнения упражнений', style: GoogleFonts.inter(fontSize: 12, color: _Zal.muted)),
                  )
                else
                  ...activeMuscles.asMap().entries.map((entry) {
                    final index = entry.key;
                    final group = entry.value;
                    final info = muscleData[group];
                    final volume = info?.totalVolume ?? 0.0;
                    final sets = info?.totalSets ?? 0;
                    final ratio = maxVolume > 0 ? (volume / maxVolume).clamp(0.0, 1.0) : 0.0;
                    final color = muscleColor(index);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(width: 8, height: 8, color: color),
                              const SizedBox(width: 9),
                              Expanded(child: Text(group.displayName, style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w900, color: _Zal.ink))),
                              Text(formatVolume(volume), style: GoogleFonts.spaceMono(fontSize: 11, fontWeight: FontWeight.w700, color: _Zal.ink)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRect(
                            child: Stack(
                              children: [
                                Container(height: 5, width: double.infinity, color: _Zal.ink.withOpacity(.10)),
                                FractionallySizedBox(
                                  widthFactor: ratio.toDouble(),
                                  child: Container(height: 5, color: color),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Text('$sets подходов', style: GoogleFonts.spaceMono(fontSize: 8, color: _Zal.muted)),
                              const Spacer(),
                              Text('${(ratio * 100).round()}% от максимума', style: GoogleFonts.spaceMono(fontSize: 8, color: _Zal.muted)),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 5),
                Container(height: 1, color: _Zal.line),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Text('НЕДЕЛЬНАЯ АКТИВНОСТЬ', style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: _Zal.muted)),
                    const Spacer(),
                    Text('$activeDays / 7 ДНЕЙ', style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w700, color: _Zal.clay)),
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(child: _DnaMetricForm(label: 'ТРЕНИРОВКИ', value: '$workouts', icon: Icons.fitness_center_rounded)),
                    Expanded(child: _DnaMetricForm(label: 'АКТИВНЫЕ ДНИ', value: '$activeDays', icon: Icons.calendar_month_rounded)),
                    Expanded(child: _DnaMetricForm(label: 'СЕРИЯ', value: '$streak', icon: Icons.local_fire_department_rounded)),
                  ],
                ),
                const SizedBox(height: 17),
                Builder(
                  builder: (context) {
                    const weekLabels = ['П', 'В', 'С', 'Ч', 'П', 'С', 'В'];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: week.asMap().entries.map((entry) {
                        final index = entry.key;
                        final day = entry.value;
                        final isActive = day.workouts > 0;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(
                              children: [
                                Container(
                                  height: isActive ? 30 : 12,
                                  decoration: BoxDecoration(
                                    color: isActive ? _Zal.clay : _Zal.ink.withOpacity(.10),
                                    border: Border.all(color: isActive ? _Zal.clay : _Zal.line, width: isActive ? 0 : 0.8),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(weekLabels[index % weekLabels.length], style: GoogleFonts.spaceMono(fontSize: 8, fontWeight: FontWeight.w700, color: isActive ? _Zal.ink : _Zal.muted)),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: _Zal.claySoft, border: Border.all(color: _Zal.clay.withOpacity(.3))),
                  child: Row(
                    children: [
                      const Icon(Icons.layers_rounded, color: _Zal.clay, size: 19),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Всего подходов по активным группам', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w700, color: _Zal.ink))),
                      Text('$totalSets', style: GoogleFonts.bebasNeue(fontSize: 22, color: _Zal.clay)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Особенность расчёта: если упражнение задействует несколько мышечных групп, его тоннаж учитывается в каждой из них. Поэтому сумма тоннажа по всем мышцам может превышать общий тоннаж тренировок.',
                  style: GoogleFonts.inter(fontSize: 9, height: 1.5, color: _Zal.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<_AchievementData> _earnedBadges(Map<String, dynamic> stats) {
    final workouts = _statInt(stats, 'totalWorkouts');
    final streak = _statInt(stats, 'currentStreak');
    final volume = _statDouble(stats, 'totalVolume');
    final result = <_AchievementData>[];
    if (workouts >= 1) result.add(const _AchievementData('🏅', 'Первый шаг', 'Первая тренировка', _Zal.clay));
    if (streak >= 7) result.add(const _AchievementData('🔥', 'Неделя', '7 дней подряд', _Zal.clay));
    if (workouts >= 10) result.add(const _AchievementData('💪', 'Десятка', '10 тренировок', _Zal.sage));
    if (volume >= 1000) result.add(const _AchievementData('⚡', 'Тонна', '1 000 кг объёма', _Zal.sand));
    if (streak >= 30) result.add(const _AchievementData('👑', 'Месяц', '30 дней подряд', _Zal.iris));
    return result;
  }

  List<_RecordData> _personalRecords(FitnessProvider fitness, Map<String, dynamic> stats) {
    final records = <_RecordData>[];
    var maxWorkoutVolume = 0.0;
    final byDay = <String, int>{};
    for (final log in fitness.logs) {
      maxWorkoutVolume = math.max(maxWorkoutVolume, _logVolume(log)).toDouble();
      final date = _logDate(log);
      if (date == null) continue;
      final key = '${date.year}-${date.month}-${date.day}';
      byDay[key] = (byDay[key] ?? 0) + 1;
    }
    if (maxWorkoutVolume > 0) records.add(_RecordData('⚡', _compactVolume(maxWorkoutVolume), 'кг за тренировку'));
    if (byDay.isNotEmpty) {
      final maxPerDay = byDay.values.reduce((a, b) => a > b ? a : b);
      if (maxPerDay > 0) records.add(_RecordData('🏋️', '$maxPerDay', 'тренировок за день'));
    }
    final totalWorkouts = _statInt(stats, 'totalWorkouts');
    final totalVolume = _statDouble(stats, 'totalVolume');
    if (totalWorkouts > 0) records.add(_RecordData('🎯', _compactNumber(totalWorkouts), 'всего тренировок'));
    if (totalVolume > 0) records.add(_RecordData('🔥', '${_compactVolume(totalVolume)} кг', 'общий тоннаж'));
    return records;
  }

  Widget _horizontalTagList(String title, List<dynamic> items) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(left: 2, bottom: 9),
          child: Text(title, style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: 1.2))),
      SizedBox(
        height: 83,
        child: ListView.separated(
          scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final item = items[index];
            if (item is _AchievementData) {
              return Container(
                width: 146, padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(color: _Zal.paper, border: Border.all(color: _Zal.line)),
                child: Row(children: [
                  Text(item.emoji, style: const TextStyle(fontSize: 23)),
                  const SizedBox(width: 8),
                  Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, height: 1.25)),
                  ])),
                ]),
              );
            }
            final record = item as _RecordData;
            return Container(
              width: 146, padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: _Zal.paper, border: Border.all(color: _Zal.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(children: [
                  Text(record.emoji, style: const TextStyle(fontSize: 15)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(record.value, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 22, height: 1))),
                ]),
                const SizedBox(height: 4),
                Text(record.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7.5, fontWeight: FontWeight.w700)),
              ]),
            );
          },
        ),
      ),
    ]);
  }

  // ═════════════════════════════════════════════════════════
  //  05 · ВОССТАНОВЛЕНИЕ
  // ═════════════════════════════════════════════════════════
  Widget _wellnessSection(WellnessProvider wellness, NutritionProvider nutrition) {
    return _StudioSection(
      number: '05', title: 'Восстановление', caption: 'САМОЧУВСТВИЕ / ЗНАНИЯ',
      action: 'База знаний', onAction: _openKnowledge,
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: _Zal.line)),
        clipBehavior: Clip.antiAlias,
        child: SeasonVineCard(
          wellness: wellness, nutrition: nutrition,
          scale: (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2).toDouble(),
          onOpenKnowledge: _openKnowledge,
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  06 · ИНСТРУМЕНТЫ
  // ═════════════════════════════════════════════════════════
  Widget _quickStartSection(FitnessProvider fitness) {
    final actions = <_QuickActionData>[
      _QuickActionData(Icons.bolt_rounded, 'Тренировка', _Zal.sage, () => _quickStartWorkout(fitness)),
      _QuickActionData(Icons.history_rounded, 'Журнал', _Zal.clay, _openWorkoutLog),
      _QuickActionData(Icons.fitness_center_rounded, 'Упражнения', _Zal.slate, _openExerciseLibrary),
      _QuickActionData(Icons.spa_rounded, 'Самочувствие', _Zal.iris, _openWellbeing),
      _QuickActionData(Icons.flag_rounded, 'Цели', _Zal.sand, _openTargets),
    ];
    return _StudioSection(
      number: '06', title: 'Инструменты', caption: 'ВСЁ НУЖНОЕ — В ОДНОМ МЕСТЕ',
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: _Zal.canvas, border: Border.all(color: _Zal.line)),
        child: Column(children: actions.asMap().entries.map((entry) {
          final i = entry.key; final action = entry.value;
          return Column(children: [
            InkWell(
              onTap: () { HapticFeedback.selectionClick(); action.onTap(); },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
                child: Row(children: [
                  Text('0${i + 1}', style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 10, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 15),
                  Container(width: 36, height: 36,
                      decoration: BoxDecoration(color: action.color.withOpacity(.18), border: Border.all(color: action.color.withOpacity(.4))),
                      child: Icon(action.icon, color: action.color, size: 18)),
                  const SizedBox(width: 13),
                  Expanded(child: Text(action.label, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w900))),
                  const Icon(Icons.arrow_outward_rounded, color: _Zal.muted, size: 17),
                ]),
              ),
            ),
            if (i != actions.length - 1) const Divider(height: 1, indent: 58, color: _Zal.line),
          ]);
        }).toList()),
      ),
    );
  }

  Future<void> _quickStartWorkout(FitnessProvider provider) async {
    HapticFeedback.mediumImpact();
    final searchController = TextEditingController();
    final selectedExercises = <Exercise>[];

    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final query = searchController.text.trim().toLowerCase();
            final filtered = provider.exercises.where((exercise) => query.isEmpty || exercise.name.toLowerCase().contains(query)).toList();
            return Container(
              height: MediaQuery.sizeOf(sheetContext).height * 0.86,
              decoration: const BoxDecoration(color: _Zal.canvas, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 11, 18, 12),
                  child: Column(children: [
                    Container(width: 38, height: 4, color: _Zal.line),
                    const SizedBox(height: 17),
                    Row(children: [
                      Container(width: 43, height: 43, color: _Zal.sageSoft,
                          child: const Icon(Icons.bolt_rounded, color: _Zal.sage, size: 23)),
                      const SizedBox(width: 11),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Быстрая тренировка', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 18, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text('Выбери упражнения для своей сессии', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                      ])),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        color: _Zal.sageSoft,
                        child: Text('${selectedExercises.length} выбрано', style: GoogleFonts.spaceMono(color: _Zal.sage, fontSize: 9, fontWeight: FontWeight.w800)),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    TextField(
                      controller: searchController, onChanged: (_) => setSheetState(() {}),
                      style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Найти упражнение…', hintStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: 12),
                        prefixIcon: const Icon(Icons.search_rounded, color: _Zal.muted, size: 20),
                        suffixIcon: searchController.text.isEmpty ? null : IconButton(
                          tooltip: 'Очистить поиск',
                          onPressed: () { searchController.clear(); setSheetState(() {}); HapticFeedback.selectionClick(); },
                          icon: const Icon(Icons.close_rounded, color: _Zal.muted, size: 18),
                        ),
                        filled: true, fillColor: _Zal.paper, contentPadding: const EdgeInsets.symmetric(vertical: 13),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: const BorderSide(color: _Zal.line)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: const BorderSide(color: _Zal.sage, width: 1.3)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(child: Text('Упражнения не найдены', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12)))
                          : ListView.separated(
                        physics: const BouncingScrollPhysics(), padding: const EdgeInsets.only(bottom: 12),
                        itemCount: filtered.length, separatorBuilder: (_, __) => const SizedBox(height: 7),
                        itemBuilder: (context, index) {
                          final exercise = filtered[index];
                          final isSelected = selectedExercises.any((item) => item.id == exercise.id);
                          final muscleColor = exercise.muscleGroups.isNotEmpty ? _muscleGroupColor(exercise.muscleGroups.first) : _Zal.sage;
                          final imagePath = exercise.imageUrl;
                          return Material(
                            color: _Zal.paper,
                            child: InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setSheetState(() {
                                  if (isSelected) {
                                    selectedExercises.removeWhere((item) => item.id == exercise.id);
                                  } else {
                                    selectedExercises.add(exercise);
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                                decoration: BoxDecoration(border: Border.all(color: isSelected ? _Zal.sage : _Zal.line, width: isSelected ? 1.3 : 0.8)),
                                child: Row(children: [
                                  Container(
                                    width: 46, height: 46, clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(color: muscleColor.withOpacity(0.12), border: Border.all(color: _Zal.line, width: .7)),
                                    child: imagePath != null && imagePath.isNotEmpty
                                        ? _AppImage(path: imagePath, fit: BoxFit.cover, fallback: Center(child: Text(_exerciseEmoji(exercise.exerciseType), style: const TextStyle(fontSize: 21))))
                                        : Center(child: Text(_exerciseEmoji(exercise.exerciseType), style: const TextStyle(fontSize: 21))),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(child: Text(exercise.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800))),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 28, height: 28,
                                    decoration: BoxDecoration(color: isSelected ? _Zal.sage : _Zal.paperAlt, border: Border.all(color: _Zal.line, width: .8)),
                                    child: Icon(isSelected ? Icons.check_rounded : Icons.add_rounded, color: isSelected ? _Zal.canvas : _Zal.muted, size: 18),
                                  ),
                                ]),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 9),
                    SizedBox(
                      width: double.infinity, height: 52,
                      child: FilledButton(
                        onPressed: selectedExercises.isEmpty ? null : () {
                          final timestamp = DateTime.now().millisecondsSinceEpoch;
                          final quickDay = WorkoutDay(
                            id: 'quick_$timestamp', programId: 'quick', dayNumber: 1,
                            exercises: List.generate(selectedExercises.length, (index) {
                              final exercise = selectedExercises[index];
                              return WorkoutExercise(id: 'quick_ex_${timestamp}_$index', exerciseId: exercise.id, order: index, sets: [ExerciseSet(setNumber: 1, reps: 10, weight: 0)]);
                            }),
                          );
                          Navigator.pop(sheetContext);
                          Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: provider, child: WorkoutExecutionScreen(day: quickDay, isDark: true))));
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _Zal.sage, disabledBackgroundColor: _Zal.paperAlt,
                          foregroundColor: _Zal.canvas, disabledForegroundColor: _Zal.muted,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.play_arrow_rounded, size: 20),
                          const SizedBox(width: 7),
                          Text(selectedExercises.isEmpty ? 'ДОБАВЬ УПРАЖНЕНИЯ' : 'НАЧАТЬ · ${selectedExercises.length}',
                              style: GoogleFonts.spaceMono(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                        ]),
                      ),
                    ),
                  ]),
                ),
              ),
            );
          },
        );
      },
    );
    searchController.dispose();
  }

  // ═════════════════════════════════════════════════════════
  //  НАВИГАЦИЯ — вкладки только через навбар, экраны — push
  // ═════════════════════════════════════════════════════════
  void _goTab(int index) {
    ZalNav.go(context, index);
  }

  void _openKnowledge() {
    HapticFeedback.selectionClick();
    Navigator.push(context, MaterialPageRoute(builder: (_) => MultiProvider(providers: [
      ChangeNotifierProvider.value(value: context.read<WellnessProvider>()),
      ChangeNotifierProvider.value(value: context.read<NutritionProvider>()),
    ], child: const KnowledgeScreen())));
  }

  void _openShoppingMode(NutritionProvider nutrition) {
    HapticFeedback.selectionClick();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: nutrition, child: const ShoppingModeScreen())));
  }

  void _openAddPantry(NutritionProvider nutrition) {
    HapticFeedback.selectionClick();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: nutrition, child: const AddPantryScreen())));
  }

  // Это ТЁМНАЯ тема — isDark: true у всех внутренних экранов корректен.
  void _openWorkoutLog() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const WorkoutLogScreen(isDark: true))));
  void _openTargets() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const FitnessTargetsScreen(isDark: true))));
  void _openExerciseLibrary() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const ExerciseLibraryScreen(isDark: true))));
  void _openWellbeing() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const WellbeingScreen(isDark: true))));
  void _openProgress() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const ProgressScreen(isDark: true))));
  void _openProgramsHub() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<NutritionProvider>(), child: const ProgramsHubScreen())));
  void _openPlanTracker() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<NutritionProvider>(), child: const PlanTrackerScreen())));
}

// ═══════════════════════════════════════════════════════════════════
//  ПЛАВАЮЩИЙ НАВБАР — отдельные острова, SIGNAL версия
// ═══════════════════════════════════════════════════════════════════
class _NavTab {
  final String label;
  final IconData icon;
  final Color accent;
  final Color deep;
  final Color onAccent;
  const _NavTab(this.label, this.icon, this.accent, this.deep, this.onAccent);
}

const List<_NavTab> _navTabs = [
  _NavTab('Главная', Icons.cottage_rounded, _Zal.sage, _Zal.sage, _Zal.canvas),
  _NavTab('Фитнес', Icons.fitness_center_rounded, _Zal.clay, _Zal.clay, _Zal.canvas),
  _NavTab('Питание', Icons.restaurant_rounded, _Zal.slate, _Zal.slate, _Zal.canvas),
  _NavTab('Шагомер', Icons.directions_walk_rounded, _Zal.sand, _Zal.sand, _Zal.canvas),
];

class _NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final List<double?> progress;
  final bool liveWorkout;
  final double bottomInset;
  final AnimationController entrance;
  final AnimationController float;
  final bool reduceMotion;

  const _NavBar({
    required this.index,
    required this.onSelect,
    required this.progress,
    required this.liveWorkout,
    required this.bottomInset,
    required this.entrance,
    required this.float,
    required this.reduceMotion,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Positioned(
          left: 0, right: 0, bottom: 0, height: 118,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [_Zal.canvas.withOpacity(0.0), _Zal.canvas.withOpacity(0.95)],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 30, 16, bottomInset + 12),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(4, (i) => _NavIsland(
                  meta: _navTabs[i],
                  active: i == index,
                  progress: progress[i],
                  badge: i == 1 && liveWorkout,
                  onTap: () => onSelect(i),
                  entrance: entrance,
                  float: float,
                  delay: 0.05 * i,
                  phase: i * 1.35,
                  reduceMotion: reduceMotion,
                )),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavIsland extends StatefulWidget {
  final _NavTab meta;
  final bool active;
  final double? progress;
  final bool badge;
  final VoidCallback onTap;
  final AnimationController entrance;
  final AnimationController float;
  final double delay;
  final double phase;
  final bool reduceMotion;

  const _NavIsland({
    required this.meta,
    required this.active,
    required this.progress,
    required this.badge,
    required this.onTap,
    required this.entrance,
    required this.float,
    required this.delay,
    required this.phase,
    required this.reduceMotion,
  });

  @override
  State<_NavIsland> createState() => _NavIslandState();
}

class _NavIslandState extends State<_NavIsland> with SingleTickerProviderStateMixin {
  bool _pressed = false;
  bool _preview = false;
  late final AnimationController _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  static final Map<String, double> _labelWidths = {};

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  TextStyle get _labelStyle => GoogleFonts.spaceMono(fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1.0, color: widget.meta.onAccent);

  double get _expandedWidth {
    final label = widget.meta.label.toUpperCase();
    final w = _labelWidths.putIfAbsent(label, () {
      final tp = TextPainter(text: TextSpan(text: label, style: _labelStyle), textDirection: TextDirection.ltr, maxLines: 1)..layout();
      return tp.width;
    });
    return 52 + w + 18;
  }

  void _handleTap() {
    if (widget.active) {
      HapticFeedback.selectionClick();
      if (!widget.reduceMotion) _pop.forward(from: 0);
    } else {
      setState(() => _preview = false);
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final meta = widget.meta;
    final active = widget.active;
    final progress = widget.progress;
    final expanded = _expandedWidth;
    final labelW = _labelWidths[meta.label.toUpperCase()] ?? 44;
    final dur = widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 340);

    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _handleTap,
      onLongPressStart: (_) {
        if (active) return;
        HapticFeedback.selectionClick();
        setState(() => _preview = true);
      },
      onLongPressEnd: (_) => setState(() => _preview = false),
      onLongPressCancel: () => setState(() => _preview = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: AnimatedBuilder(
          animation: _pop,
          builder: (context, child) {
            final pop = widget.reduceMotion ? 0.0 : math.sin(math.pi * _pop.value);
            return Transform.scale(scale: 1 + pop * 0.07, child: child);
          },
          child: AnimatedContainer(
            duration: dur,
            curve: Curves.easeOutCubic,
            width: active ? expanded : 52,
            height: 52,
            decoration: BoxDecoration(
              color: active ? meta.accent : _Zal.paper,
              border: Border.all(color: active ? meta.accent : _Zal.line, width: 1.2),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(.5), blurRadius: 16, offset: const Offset(0, 6)),
                BoxShadow(color: meta.accent.withOpacity(active ? 0.40 : 0.0), blurRadius: active ? 20 : 0, offset: const Offset(0, 6)),
              ],
            ),
            child: ClipRect(
              child: Stack(children: [
                if (!active && progress != null)
                  Positioned.fill(child: CustomPaint(painter: _NavRingPainter(progress: progress, color: meta.deep))),
                Row(children: [
                  SizedBox(
                    width: 52,
                    child: Center(
                      child: TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: active ? meta.onAccent : meta.deep),
                        duration: widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 260),
                        builder: (_, color, __) => Icon(meta.icon, size: 21, color: color),
                      ),
                    ),
                  ),
                  Flexible(
                    child: ClipRect(
                      child: AnimatedOpacity(
                        opacity: active ? 1 : 0,
                        duration: widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 230),
                        curve: const Interval(0.25, 1.0, curve: Curves.easeOut),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(meta.label.toUpperCase(), maxLines: 1, softWrap: false, overflow: TextOverflow.clip, style: _labelStyle),
                              if (progress != null) ...[
                                const SizedBox(height: 4),
                                SizedBox(
                                  width: labelW, height: 3,
                                  child: Stack(children: [
                                    Positioned.fill(child: ColoredBox(color: meta.onAccent.withOpacity(.22))),
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 600),
                                      curve: Curves.easeOutCubic,
                                      width: labelW * _safeProgress(progress),
                                      color: meta.onAccent.withOpacity(.9),
                                    ),
                                  ]),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
                if (widget.badge && !active)
                  Positioned(
                    top: 5, right: 5,
                    child: Container(
                      width: 9, height: 9,
                      decoration: BoxDecoration(
                        color: _Zal.clay,
                        border: Border.all(color: _Zal.paper, width: 1.5),
                        boxShadow: [BoxShadow(color: _Zal.clay.withOpacity(.6), blurRadius: 6)],
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );

    final showAbove = active || _preview;

    return AnimatedBuilder(
      animation: Listenable.merge([widget.entrance, widget.float]),
      builder: (context, child) {
        double dy = 0;
        double opacity = 1;
        if (!widget.reduceMotion) {
          final t = ((widget.entrance.value - widget.delay) / (1 - widget.delay)).clamp(0.0, 1.0);
          final eased = Curves.easeOutCubic.transform(t);
          opacity = eased;
          dy = (1 - eased) * 70 + math.sin(widget.float.value * 2 * math.pi + widget.phase) * 2.0;
        }
        return Opacity(opacity: opacity, child: Transform.translate(offset: Offset(0, dy), child: child));
      },
      child: Semantics(
        button: true,
        selected: active,
        label: meta.label,
        value: progress != null ? '${(progress * 100).round()}%' : null,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            button,
            Positioned(
              bottom: 60,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: showAbove ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: AnimatedSlide(
                    offset: showAbove ? Offset.zero : const Offset(0, 0.4),
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: (_preview && !active)
                        ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: _Zal.paper,
                        border: Border.all(color: meta.accent, width: 1.2),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.45), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 5, height: 5, color: meta.accent),
                        const SizedBox(width: 5),
                        Text(meta.label.toUpperCase(),
                            style: GoogleFonts.spaceMono(color: _Zal.ink, fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: .6)),
                      ]),
                    )
                        : AnimatedScale(
                      scale: active ? 1 : 0,
                      duration: const Duration(milliseconds: 360),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 7, height: 7,
                        decoration: BoxDecoration(color: meta.deep, border: Border.all(color: _Zal.paper, width: 1)),
                      ),
                    ),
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

class _NavRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  const _NavRingPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 2.4;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(center, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = _Zal.line);
    final p = _safeProgress(progress);
    if (p <= 0.004) return;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * p, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = color.withOpacity(.9));
    if (p >= 0.999) {
      canvas.drawCircle(center, radius, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = color.withOpacity(.45)
        ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 4));
    }
  }

  @override
  bool shouldRepaint(covariant _NavRingPainter old) => old.progress != progress || old.color != color;
}

// ═══════════════════════════════════════════════════════════════════
//  SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════
class _StudioSection extends StatelessWidget {
  final String number; final String title; final String caption; final String? action; final VoidCallback? onAction; final Widget child;
  const _StudioSection({required this.number, required this.title, required this.caption, this.action, this.onAction, required this.child});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 26, 18, 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(number, style: GoogleFonts.bebasNeue(color: _Zal.sand, fontSize: 38, height: .8, letterSpacing: 1)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: 1.0)),
          const SizedBox(height: 4),
          Text(title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 30, height: .9, letterSpacing: 1.1)),
        ])),
        if (action != null) GestureDetector(
          onTap: () { HapticFeedback.selectionClick(); onAction?.call(); },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(border: Border.all(color: _Zal.line)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(action!, style: GoogleFonts.spaceMono(color: _Zal.ink, fontSize: 8, fontWeight: FontWeight.w800)),
              const SizedBox(width: 4),
              const Icon(Icons.north_east_rounded, color: _Zal.sand, size: 12),
            ]),
          ),
        ),
      ]),
      const SizedBox(height: 13),
      Container(height: 1, color: _Zal.line),
      const SizedBox(height: 16),
      child,
    ]),
  );
}

class _PressCard extends StatelessWidget {
  final Widget child; final VoidCallback? onTap; final Color color; final EdgeInsets padding;
  const _PressCard({required this.child, this.onTap, this.color = _Zal.paper, this.padding = const EdgeInsets.all(14)});
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    child: InkWell(
      onTap: onTap == null ? null : () { HapticFeedback.selectionClick(); onTap!(); },
      child: Ink(
        padding: padding,
        decoration: BoxDecoration(color: color, border: Border.all(color: _Zal.line, width: 1)),
        child: child,
      ),
    ),
  );
}

class _ProgressTrack extends StatelessWidget {
  final double value; final Color color; final Color trackColor; final double height;
  const _ProgressTrack({required this.value, required this.color, required this.trackColor, this.height = 6});
  @override
  Widget build(BuildContext context) {
    final progress = _safeProgress(value);
    return LayoutBuilder(builder: (context, constraints) {
      const count = 24; const gap = 2.0;
      final segmentWidth = (constraints.maxWidth - gap * (count - 1)) / count;
      final active = (progress * count).ceil();
      return Row(
        children: List.generate(count, (i) => Container(
          width: segmentWidth, height: height,
          margin: EdgeInsets.only(right: i == count - 1 ? 0 : gap),
          decoration: BoxDecoration(color: i < active ? color : trackColor),
        )),
      );
    });
  }
}

class _ProgressRing extends StatelessWidget {
  final double value; final double size; final Color color; final Color track; final String label;
  const _ProgressRing({required this.value, required this.size, required this.color, required this.track, required this.label});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size, height: size,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox.expand(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: _safeProgress(value)),
            duration: const Duration(milliseconds: 900), curve: Curves.easeOutCubic,
            builder: (_, animated, __) => CircularProgressIndicator(
              value: animated, strokeWidth: 7, strokeCap: StrokeCap.round,
              backgroundColor: track, valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        Text(label, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w900)),
      ]),
    );
  }
}

class _TinyIcon extends StatelessWidget {
  final IconData icon; final Color color; final Color background;
  const _TinyIcon({required this.icon, required this.color, required this.background});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34, height: 34,
      decoration: BoxDecoration(color: background, border: Border.all(color: _Zal.line)),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

class _LightMetric extends StatelessWidget {
  final String value; final String label; final String icon; final Color color;
  const _LightMetric({required this.value, required this.label, required this.icon, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 11, 8, 10),
    decoration: BoxDecoration(
      color: _Zal.paper,
      border: Border(left: BorderSide(color: color, width: 2), bottom: BorderSide(color: _Zal.line)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(icon, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w900)),
        const Spacer(),
        Container(width: 4, height: 4, color: color),
      ]),
      const SizedBox(height: 8),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(value, style: GoogleFonts.spaceMono(color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w700))),
      const SizedBox(height: 3),
      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: .5)),
    ]),
  );
}

class _AppImage extends StatelessWidget {
  final String? path; final BoxFit fit; final Widget? fallback;
  const _AppImage({this.path, this.fit = BoxFit.cover, this.fallback});
  @override
  Widget build(BuildContext context) {
    final source = path; final placeholder = fallback ?? const SizedBox.shrink();
    if (source == null || source.isEmpty) return placeholder;
    if (source.startsWith('assets/')) return Image.asset(source, fit: fit, errorBuilder: (_, __, ___) => placeholder);
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return CachedNetworkImage(imageUrl: source, fit: fit, placeholder: (_, __) => placeholder, errorWidget: (_, __, ___) => placeholder);
    }
    return Image.file(File(source), fit: fit, errorBuilder: (_, __, ___) => placeholder);
  }
}

class _SignalGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _Zal.sage.withOpacity(.06)..strokeWidth = .5;
    const step = 28.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
    final glow = Paint()..shader = RadialGradient(colors: [
      _Zal.sage.withOpacity(.08),
      Colors.transparent,
    ]).createShader(Rect.fromCircle(center: Offset(size.width * .85, size.height * .35), radius: size.width * .5));
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AchievementData {
  final String emoji; final String title; final String description; final Color color;
  const _AchievementData(this.emoji, this.title, this.description, this.color);
}

class _RecordData {
  final String emoji; final String value; final String label;
  const _RecordData(this.emoji, this.value, this.label);
}

class _QuickActionData {
  final IconData icon; final String label; final Color color; final VoidCallback onTap;
  const _QuickActionData(this.icon, this.label, this.color, this.onTap);
}

class _ConfettiParticle {
  final double x, y, drift, speed, rotation, spin, width, height; final Color color;
  const _ConfettiParticle({required this.x, required this.y, required this.drift, required this.speed, required this.rotation, required this.spin, required this.width, required this.height, required this.color});
}

class _ConfettiPainter extends CustomPainter {
  final double progress; final List<_ConfettiParticle> particles;
  const _ConfettiPainter(this.progress, this.particles);
  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      final t = (progress * particle.speed).clamp(0.0, 1.15).toDouble();
      final x = particle.x * size.width + particle.drift * t + math.sin(t * 8 + particle.rotation) * 13;
      final y = particle.y * size.height + t * size.height * 1.12;
      if (y < -30 || y > size.height + 30) continue;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(particle.rotation + particle.spin * t);
      final paint = Paint()..color = particle.color.withOpacity((1 - (progress * 0.75)).clamp(0.0, 1.0).toDouble());
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: particle.width, height: particle.height), paint);
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
}

class _WeeklyChartPainter extends CustomPainter {
  final List<double> values;
  const _WeeklyChartPainter(this.values);
  @override
  void paint(Canvas canvas, Size size) {
    const horizontalPadding = 6.0; const gap = 12.0;
    final count = values.length; if (count == 0) return;
    final maxValue = values.fold<double>(0, (a, b) => math.max(a, b).toDouble());
    final barWidth = (size.width - horizontalPadding * 2 - gap * (count - 1)) / count;
    final baseline = size.height - 4;
    final linePaint = Paint()..color = _Zal.line..strokeWidth = 1;
    canvas.drawLine(Offset(0, baseline), Offset(size.width, baseline), linePaint);
    for (var i = 0; i < count; i++) {
      final value = values[i];
      final normalized = maxValue <= 0 ? 0.035 : (value / maxValue).clamp(0.035, 1.0).toDouble();
      final barHeight = (size.height - 15) * normalized;
      final x = horizontalPadding + i * (barWidth + gap);
      final rect = Rect.fromLTWH(x, baseline - barHeight, barWidth, barHeight);
      final color = value <= 0 ? _Zal.line : (i == DateTime.now().weekday - 1 ? _Zal.clay : (value == maxValue ? _Zal.sage : _Zal.slate));
      canvas.drawRect(rect, Paint()..color = color);
      canvas.drawRect(rect, Paint()..color = _Zal.line..style = PaintingStyle.stroke..strokeWidth = .5);
      if (value > 0) {
        canvas.drawCircle(Offset(x + barWidth / 2, baseline - barHeight - 6), 2, Paint()..color = _Zal.muted);
      }
    }
  }
  @override
  bool shouldRepaint(covariant _WeeklyChartPainter oldDelegate) => oldDelegate.values != values;
}

class _SettingsSheet extends StatelessWidget {
  final String profileName;
  final String backgroundName;
  const _SettingsSheet({required this.profileName, required this.backgroundName});

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      heightFactor: 0.52,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SheetHandle(),
        const SizedBox(height: 18),
        Text('НАСТРОИТЬ ZAL LIFE', style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 28, letterSpacing: .5)),
        const SizedBox(height: 5),
        Text('Личный профиль и внешний вид', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
        const SizedBox(height: 20),
        _SettingsAction(icon: Icons.person_rounded, title: 'Профиль', subtitle: profileName, onTap: () => Navigator.pop(context, 'profile')),
        const SizedBox(height: 9),
        _SettingsAction(icon: Icons.palette_rounded, title: 'Стиль главного экрана', subtitle: 'Открыть селектор тем', onTap: () => Navigator.pop(context, 'theme')),
        const SizedBox(height: 9),
        _SettingsAction(icon: Icons.landscape_rounded, title: 'Фон главного экрана', subtitle: backgroundName, onTap: () => Navigator.pop(context, 'background')),
      ]),
    );
  }
}

class _BackgroundPickerSheet extends StatelessWidget {
  final String selected; final List<String> backgrounds; final List<String> labels;
  const _BackgroundPickerSheet({required this.selected, required this.backgrounds, required this.labels});
  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      heightFactor: 0.84,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _SheetHandle(), const SizedBox(height: 16),
        Text('ФОН ГЛАВНОГО ЭКРАНА', style: GoogleFonts.bebasNeue(color: _Zal.ink, fontSize: 28, letterSpacing: .5)),
        const SizedBox(height: 4),
        Text('${backgrounds.length} природных сюжетов', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10.5)),
        const SizedBox(height: 15),
        Expanded(
          child: GridView.builder(
            physics: const BouncingScrollPhysics(), padding: const EdgeInsets.only(bottom: 18),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 9, crossAxisSpacing: 9, childAspectRatio: 0.9),
            itemCount: backgrounds.length,
            itemBuilder: (context, index) {
              final path = backgrounds[index]; final isSelected = path == selected;
              return InkWell(
                onTap: () { HapticFeedback.selectionClick(); Navigator.pop(context, path); },
                child: Container(
                  decoration: BoxDecoration(border: Border.all(color: isSelected ? _Zal.sage : _Zal.line, width: isSelected ? 2 : 1)),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(fit: StackFit.expand, children: [
                    _AppImage(path: path, fit: BoxFit.cover, fallback: const ColoredBox(color: _Zal.paperAlt)),
                    const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xB9000000)]))),
                    Positioned(
                      left: 8, right: 6, bottom: 8,
                      child: Row(children: [
                        Expanded(child: Text(labels[index], maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800))),
                        if (isSelected) const Icon(Icons.check_circle_rounded, color: _Zal.sage, size: 15),
                      ]),
                    ),
                  ]),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _SheetFrame extends StatelessWidget {
  final Widget child; final double heightFactor;
  const _SheetFrame({required this.child, required this.heightFactor});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * heightFactor,
      decoration: const BoxDecoration(color: _Zal.canvas, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(19, 10, 19, 10), child: child)),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();
  @override
  Widget build(BuildContext context) => Center(child: Container(width: 38, height: 4, color: _Zal.line));
}

class _SettingsAction extends StatelessWidget {
  final IconData icon; final String title; final String subtitle; final VoidCallback onTap;
  const _SettingsAction({required this.icon, required this.title, required this.subtitle, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Zal.paper,
      child: InkWell(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(border: Border.all(color: _Zal.line)),
          child: Row(children: [
            Container(width: 39, height: 39, color: _Zal.paperAlt, child: Icon(icon, color: _Zal.sage, size: 19)),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
            ])),
            const Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 20),
          ]),
        ),
      ),
    );
  }
}

class _DnaMetricForm extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _DnaMetricForm({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 14, color: _Zal.clay),
        const SizedBox(height: 6),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: GoogleFonts.bebasNeue(fontSize: 18, height: 0.9, letterSpacing: 0.5, color: _Zal.ink)),
        const SizedBox(height: 3),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: GoogleFonts.spaceMono(fontSize: 7, fontWeight: FontWeight.w700, letterSpacing: .5, color: _Zal.muted)),
      ],
    );
  }
}

/// Улучшенный радар ДНК тренировок:
///   · плавные градиенты и многослойное свечение,
///   · более выразительные подписи с названиями и весами,
///   · аккуратная сетка с акцентом на внешнее кольцо,
///   · сглаженные вершины и мягкая «подушка» под полигоном.
class _TrainingDnaPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final List<double> volumes;
  final Color color;
  final Color gridColor;
  final Color textColor;
  final Color mutedColor;

  _TrainingDnaPainter({
    required this.values,
    required this.labels,
    required this.volumes,
    required this.color,
    required this.gridColor,
    required this.textColor,
    required this.mutedColor,
  });

  String _shortName(String value) {
    final name = value.trim();
    const replacements = {
      'Большая грудная': 'ГРУДЬ',
      'Малая грудная': 'ГРУДЬ',
      'Грудные мышцы': 'ГРУДЬ',
      'Широчайшие': 'ШИРОЧАЙШИЕ',
      'Широчайшая': 'ШИРОЧАЙШИЕ',
      'Трапециевидные': 'ТРАПЕЦИЯ',
      'Трапеция': 'ТРАПЕЦИЯ',
      'Передняя дельта': 'ПЕРЕДНЯЯ ДЕЛЬТА',
      'Средняя дельта': 'СРЕДНЯЯ ДЕЛЬТА',
      'Задняя дельта': 'ЗАДНЯЯ ДЕЛЬТА',
      'Квадрицепс': 'КВАДРИЦЕПС',
      'Квадрицепсы': 'КВАДРИЦЕПС',
      'Бицепс бедра': 'БИЦЕПС БЕДРА',
      'Икроножные': 'ИКРЫ',
      'Икроножная': 'ИКРЫ',
      'Предплечья': 'ПРЕДПЛЕЧЬЯ',
      'Предплечье': 'ПРЕДПЛЕЧЬЯ',
      'Ягодичные': 'ЯГОДИЦЫ',
      'Ягодичная': 'ЯГОДИЦЫ',
      'Пресс': 'ПРЕСС',
      'Бицепс': 'БИЦЕПС',
      'Трицепс': 'ТРИЦЕПС',
      'Плечи': 'ПЛЕЧИ',
      'Спина': 'СПИНА',
      'Грудь': 'ГРУДЬ',
      'Ноги': 'НОГИ',
    };
    return replacements[name] ??
        (name.length > 14 ? '${name.substring(0, 13)}…' : name.toUpperCase());
  }

  String _formatVolume(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)} млн';
    }
    if (value >= 10000) {
      return '${(value / 1000).toStringAsFixed(1)} т';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(2)} т';
    }
    return '${value.toStringAsFixed(0)} кг';
  }

  Offset _point(Offset center, double radius, double angle, double value) {
    final r = radius * value;
    return Offset(center.dx + math.cos(angle) * r, center.dy + math.sin(angle) * r);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final count = values.length;
    if (count < 3) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width * .37, size.height * .32);
    final labelRadius = radius + 32;

    final angles = List.generate(count, (i) => -math.pi / 2 + (2 * math.pi * i / count));

    // 1) Мягкое внешнее свечение — «подушка» под радаром.
    final outerGlow = Paint()
      ..shader = RadialGradient(
        colors: [color.withOpacity(.22), color.withOpacity(.08), color.withOpacity(0)],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius * 1.35));
    canvas.drawCircle(center, radius * 1.35, outerGlow);

    // 2) Концентрические уровни сетки — с мягким затуханием.
    for (int ring = 1; ring <= 4; ring++) {
      final level = ring / 4;
      final path = Path();
      for (int i = 0; i < count; i++) {
        final point = _point(center, radius, angles[i], level);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      final isOuter = ring == 4;
      canvas.drawPath(
        path,
        Paint()
          ..color = gridColor.withOpacity(isOuter ? 1.0 : .55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isOuter ? 1.25 : .7,
      );
    }

    // 3) Радиальные оси — тонкие, почти воздушные.
    final axisPaint = Paint()..color = gridColor.withOpacity(.55)..strokeWidth = .7;
    for (final angle in angles) {
      final end = _point(center, radius, angle, 1);
      canvas.drawLine(center, end, axisPaint);
    }

    // 4) Точки данных.
    final points = List.generate(count, (i) => _point(center, radius, angles[i], values[i].clamp(0.0, 1.0).toDouble()));

    final polygon = Path();
    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      if (i == 0) {
        polygon.moveTo(p.dx, p.dy);
      } else {
        polygon.lineTo(p.dx, p.dy);
      }
    }
    polygon.close();

    // 5) Основная заливка — многослойный радиальный градиент.
    final fillPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 1,
        colors: [color.withOpacity(.42), color.withOpacity(.26), color.withOpacity(.12)],
        stops: const [0, .55, 1],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.fill;
    canvas.drawPath(polygon, fillPaint);

    // 6) Внутреннее свечение области — мягкий blur по контуру.
    canvas.drawPath(
      polygon,
      Paint()
        ..color = color.withOpacity(.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    // 7) Чёткий контур.
    canvas.drawPath(
      polygon,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    // 8) Вершины — тройное кольцо (ореол → цвет → блик).
    for (final point in points) {
      canvas.drawCircle(point, 7, Paint()..color = color.withOpacity(.18));
      canvas.drawCircle(point, 4, Paint()..color = color);
      canvas.drawCircle(point, 1.6, Paint()..color = Colors.white);
    }

    // 9) Подписи: название мышцы + вес рядом. Без соединительных линий.
    for (int i = 0; i < count; i++) {
      final angle = angles[i];
      final dx = math.cos(angle);
      final dy = math.sin(angle);

      final stagger = i.isEven ? 0.0 : 10.0;
      final labelCenter = Offset(center.dx + dx * (labelRadius + stagger), center.dy + dy * (labelRadius + stagger));

      final labelWidth = math.min(92.0, size.width * .24);

      final namePainter = TextPainter(
        text: TextSpan(
          text: _shortName(labels[i]),
          style: TextStyle(color: textColor, fontSize: 9.2, fontWeight: FontWeight.w900, letterSpacing: .45, height: 1.05),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: labelWidth);

      final volume = i < volumes.length ? volumes[i] : 0.0;
      final volumePainter = TextPainter(
        text: TextSpan(
          text: _formatVolume(volume),
          style: TextStyle(
            color: color.withOpacity(.92),
            fontSize: 9,
            fontWeight: FontWeight.w800,
            letterSpacing: .2,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 1,
      )..layout(maxWidth: labelWidth);

      double left = labelCenter.dx - labelWidth / 2;
      double top = labelCenter.dy - 12;

      left = left.clamp(2.0, math.max(2.0, size.width - labelWidth - 2));
      top = top.clamp(2.0, math.max(2.0, size.height - 34));

      final bgRect = Rect.fromLTWH(left - 4, top - 2, labelWidth + 8, namePainter.height + volumePainter.height + 8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bgRect, const Radius.circular(6)),
        Paint()
          ..color = Colors.black.withOpacity(.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      namePainter.paint(canvas, Offset(left + (labelWidth - namePainter.width) / 2, top));
      volumePainter.paint(canvas, Offset(left + (labelWidth - volumePainter.width) / 2, top + namePainter.height + 2));
    }
  }

  @override
  bool shouldRepaint(covariant _TrainingDnaPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.labels != labels ||
        oldDelegate.volumes != volumes ||
        oldDelegate.color != color ||
        oldDelegate.gridColor != gridColor;
  }
}
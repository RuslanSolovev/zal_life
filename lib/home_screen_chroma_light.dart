// home_screen_chroma_light.dart
// CHROMA LIGHT — instrument-grade visual language for movement, recovery and fuel.
// Полностью самодостаточный вариант главного экрана.
// Переключение стилей — ТОЛЬКО через home_screen_style_selector.dart.
//
// ПРИМЕНЕНЫ ВСЕ УЛУЧШЕНИЯ:
//   · Hero: фото до самого верха, скругление 30 снизу, метрики поверх фото
//   · 01 Сегодня — тренировка + питание в одном общем светлом фоне на всю ширину
//   · 02 Мои цели — разворачиваются на месте (кнопка "Ещё N" / "Свернуть")
//   · 03 Объём и регулярность · 04 Серия + награды (с высококачественной ДНК-диаграммой)
//   · ДНК тренировок: убраны кардио, гибкость, всё тело, пресс и косые (нет весов)
//   · Плавающий навбар из отдельных островов поверх контента (светлая версия)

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
  if (key.contains('weight') || key.contains('mass')) return 'Вес тела';
  if (key.contains('strength') || key.contains('lift')) return 'Сила';
  if (key.contains('workout') || key.contains('training')) return 'Тренировки';
  if (key.contains('run') || key.contains('cardio')) return 'Кардио';
  if (key.contains('body') || key.contains('composition')) return 'Композиция';
  return 'Личная цель';
}

Color _muscleGroupColor(MuscleGroup group) {
  final key = _enumKey(group);
  if (key.contains('chest')) return const Color(0xFFD48C70);
  if (key.contains('back') || key.contains('lat')) return const Color(0xFF6B8CAE);
  if (key.contains('leg') || key.contains('quad') || key.contains('glute')) return const Color(0xFF9B83D8);
  if (key.contains('shoulder') || key.contains('delt')) return const Color(0xFFE8B88A);
  if (key.contains('arm') || key.contains('bicep') || key.contains('tricep')) return const Color(0xFFC48BA8);
  if (key.contains('core') || key.contains('ab')) return const Color(0xFF6B8E6B);
  return _Zal.sageInk;
}

// Фильтр: исключаем «Кардио», «Гибкость», «Всё тело», «Пресс» и «Косые» —
// для них нет весов, и они только зашумят радар ДНК тренировок.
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

// CHROMA — instrument-grade visual language for movement, recovery and fuel.
class _Zal {
  static const background = Color(0xFFF0EFE8);
  static const canvas = Color(0xFF171B1C);
  static const paper = Color(0xFFFAF9F3);
  static const paperAlt = Color(0xFFE7E6DC);
  static const ink = Color(0xFF171B1C);
  static const muted = Color(0xFF777D79);
  static const line = Color(0xFFD8D9D0);
  static const sage = Color(0xFFD8F05B);       // signal chartreuse
  static const sageSoft = Color(0xFFF0F6D5);
  static const sageInk = Color(0xFF6F7A12);    // читаемый sage на светлом
  static const clay = Color(0xFFFF704F);       // signal orange
  static const clayDeep = Color(0xFFD2452B);
  static const claySoft = Color(0xFFFFE6DD);
  static const slate = Color(0xFF315B77);      // electric / ink blue
  static const slateSoft = Color(0xFFDCE9EF);
  static const sand = Color(0xFFE9F66B);
  static const sky = Color(0xFF63C7E8);
  static const iris = Color(0xFF6C5CE7);
  static const irisSoft = Color(0xFFE5E1FB);
  static const shadow = Color(0x160D1716);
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

class HomeScreenChromaLight extends StatefulWidget {
  final VoidCallback? onToggleTheme;
  const HomeScreenChromaLight({super.key, this.onToggleTheme});

  @override
  State<HomeScreenChromaLight> createState() => _HomeScreenChromaLightState();
}

class _HomeScreenChromaLightState extends State<HomeScreenChromaLight> with TickerProviderStateMixin {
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
    const colors = [_Zal.sage, _Zal.clay, _Zal.sand, _Zal.slate, _Zal.iris, _Zal.sky];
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
      backgroundColor: _Zal.background,
      body: Stack(
        children: [
          SafeArea(
            top: false, bottom: false,
            child: RefreshIndicator(
              color: _Zal.sageInk, backgroundColor: _Zal.paper, displacement: 48,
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
    final dateLabel = '${today.day.toString().padLeft(2, '0')} / ${today.month.toString().padLeft(2, '0')}';
    final compact = MediaQuery.sizeOf(context).width < 380;
    final topInset = MediaQuery.paddingOf(context).top;

    Widget metric(String value, String label, Color accent) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(color: Colors.white, fontSize: 21, height: 1, fontWeight: FontWeight.w900, letterSpacing: -1.0,
                    shadows: [Shadow(color: Colors.black.withOpacity(.45), blurRadius: 8)])),
            const SizedBox(height: 7),
            Row(children: [
              Container(width: 5, height: 5, decoration: BoxDecoration(color: accent, shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: accent.withOpacity(.6), blurRadius: 6)])),
              const SizedBox(width: 6),
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(color: Colors.white.withOpacity(.74), fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: .7))),
            ]),
          ]),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        child: GestureDetector(
          onTap: _openProfileScreen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 336),
            child: Stack(children: [
              Positioned.fill(
                child: Transform.scale(
                  scale: 1.08,
                  child: Transform.translate(
                    offset: Offset(_tiltX * 5, _tiltY * 5),
                    child: _AppImage(path: _heroBackground, fit: BoxFit.cover, fallback: const ColoredBox(color: _Zal.canvas)),
                  ),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Color(0xB317152B), Color(0xCC17152B), Color(0xF217152B)],
                      stops: [0.0, 0.5, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(right: -65, top: -75, child: IgnorePointer(child: Container(width: 250, height: 250, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(.10), width: 1))))),
              Positioned(right: -22, top: -31, child: IgnorePointer(child: Container(width: 166, height: 166, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _Zal.sage.withOpacity(.22), width: 1))))),
              Padding(
                padding: EdgeInsets.fromLTRB(18, topInset + 12, 18, 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFBBAAFF), _Zal.sage]),
                        boxShadow: [BoxShadow(color: _Zal.sage.withOpacity(.22), blurRadius: 16, offset: const Offset(0, 6))],
                      ),
                      alignment: Alignment.center,
                      child: Text('Z', style: GoogleFonts.manrope(color: _Zal.canvas, fontSize: 23, fontWeight: FontWeight.w900)),
                    ),
                    const SizedBox(width: 11),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('ZAL LIFE', style: GoogleFonts.manrope(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: -.6)),
                      const SizedBox(height: 2),
                      Text('YOUR PERSONAL PERFORMANCE OS', maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(color: Colors.white.withOpacity(.62), fontSize: 7, fontWeight: FontWeight.w800, letterSpacing: .7)),
                    ])),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(30), border: Border.all(color: Colors.white.withOpacity(.18))),
                      child: Text(dateLabel, style: GoogleFonts.spaceMono(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 7),
                    _glassBtn(Icons.wallpaper_rounded, _chooseHeroBackground),
                    const SizedBox(width: 7),
                    _glassBtn(Icons.tune_rounded, _openSettings),
                  ]),
                  const SizedBox(height: 20),
                  Row(children: [
                    Container(width: 7, height: 7, decoration: const BoxDecoration(color: _Zal.sand, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text('LIVE / DAILY OVERVIEW', style: GoogleFonts.spaceMono(color: Colors.white.withOpacity(.78), fontSize: 8, letterSpacing: 1.0)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => showHomeScreenStyleSelector(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white.withOpacity(.18))),
                        child: Row(children: [
                          const Icon(Icons.auto_awesome, color: _Zal.sand, size: 12),
                          const SizedBox(width: 5),
                          Text('STYLE', style: GoogleFonts.spaceMono(color: Colors.white, fontSize: 7, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_greeting().toUpperCase(), style: GoogleFonts.inter(color: _Zal.sand, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2)),
                      const SizedBox(height: 6),
                      Text(_profileName, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(color: Colors.white, fontSize: compact ? 28 : 33, height: 1, fontWeight: FontWeight.w900, letterSpacing: -1.5)),
                      const SizedBox(height: 7),
                      Text('Сегодня — хорошая возможность\nстать сильнее, чем вчера.',
                          style: GoogleFonts.inter(color: Colors.white.withOpacity(.72), fontSize: 10.5, height: 1.4)),
                    ])),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: compact ? 92 : 104, height: compact ? 92 : 104,
                      child: Stack(alignment: Alignment.center, children: [
                        CustomPaint(size: Size.infinite, painter: _OrbitDialPainter(progress: stepProgress)),
                        Column(mainAxisSize: MainAxisSize.min, children: [
                          Text('${(stepProgress * 100).round()}%', style: GoogleFonts.manrope(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -1)),
                          Text('GOAL', style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 7, letterSpacing: 1.2)),
                        ]),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  // Метрики прямо поверх фотографии.
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(.10),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(.18)),
                    ),
                    child: Row(children: [
                      metric('$weekly/$_weekGoal', 'ТРЕНИРОВКИ', _Zal.sage),
                      Container(width: 1, height: 32, color: Colors.white.withOpacity(.18)),
                      metric('${summary.calories.round()}', 'ККАЛ СЕГОДНЯ', _Zal.clay),
                      Container(width: 1, height: 32, color: Colors.white.withOpacity(.18)),
                      metric(_compactNumber(pedometer.steps), 'ШАГИ', _Zal.sky),
                    ]),
                  ),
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

  Widget _glassBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white.withOpacity(.12),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: SizedBox(width: 40, height: 40, child: Icon(icon, color: Colors.white, size: 17)),
      ),
    );
  }

  Widget _editorialAction(IconData icon, String label, VoidCallback onTap, bool filled) {
    final fg = filled ? _Zal.canvas : _Zal.ink;
    return Material(
      color: filled ? _Zal.sage : _Zal.paper,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: filled ? _Zal.sage : _Zal.line)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 8),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(color: fg, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .65))),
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
  //  01 · СЕГОДНЯ — общий светлый фон на всю ширину экрана
  // ═════════════════════════════════════════════════════════
  Widget _todaySection(FitnessProvider fitness, NutritionProvider nutrition) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 30, 18, 17),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 34, height: 34,
                decoration: BoxDecoration(color: _Zal.sageSoft, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: Text('01', style: GoogleFonts.spaceMono(color: _Zal.sageInk, fontSize: 10, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ТРЕНИРОВКА / ПИТАНИЕ — ОДИН ПЛАН', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w800, letterSpacing: 1.05)),
                    const SizedBox(height: 2),
                    Text('Сегодня', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 22, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -.8)),
                  ],
                ),
              ),
            ],
          ),
        ),
        // Общий фон — светлее и на всю ширину экрана.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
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
        Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: ActiveProgramScreen(program: activeProgram!, isDark: false))));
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
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        if (hasBg)
          Positioned.fill(child: _AppImage(path: targetBg, fit: BoxFit.cover, fallback: const ColoredBox(color: _Zal.slate))),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: hasBg ? null : _Zal.slate,
              gradient: hasBg
                  ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Colors.black.withOpacity(.45), Colors.black.withOpacity(.86)])
                  : null,
            ),
          ),
        ),
        if (!hasBg)
          Positioned(right: -14, top: -38, child: Icon(icon, size: 168, color: Colors.white.withOpacity(.07))),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 33, height: 33, decoration: BoxDecoration(color: Colors.white.withOpacity(.14), borderRadius: BorderRadius.circular(11)),
                  child: Icon(icon, color: _Zal.sand, size: 19)),
              const SizedBox(width: 10),
              Expanded(child: Text(eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(color: Colors.white.withOpacity(.78), fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4))),
              if (session != null)
                Text('${(progress * 100).round()}%', style: GoogleFonts.manrope(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900)),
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
              color: _Zal.sand, borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () { HapticFeedback.selectionClick(); onTap(); },
                child: SizedBox(
                  height: 46,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(icon, size: 18, color: _Zal.canvas),
                    const SizedBox(width: 8),
                    Flexible(child: Text(buttonLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.canvas, fontSize: 12.5, fontWeight: FontWeight.w900))),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 16, color: _Zal.canvas),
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
        color: _Zal.sand, borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () { HapticFeedback.selectionClick(); _openProgramsHub(); },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(width: 46, height: 46, decoration: BoxDecoration(color: _Zal.canvas.withOpacity(.10), borderRadius: BorderRadius.circular(14)),
                  child: const Icon(Icons.restaurant_menu_rounded, color: _Zal.canvas, size: 22)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ПИТАНИЕ БЕЗ ХАОСА', style: GoogleFonts.inter(color: _Zal.canvas.withOpacity(.7), fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
                const SizedBox(height: 3),
                Text('Собери свой рацион', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(color: _Zal.canvas, fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: -.4)),
                const SizedBox(height: 3),
                Text('Настрой цели и следи за балансом дня', maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: _Zal.canvas.withOpacity(.72), fontSize: 10.5, height: 1.3)),
              ])),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, color: _Zal.canvas, size: 18),
            ]),
          ),
        ),
      );
    }

    return Material(
      color: _Zal.sand, borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () { HapticFeedback.selectionClick(); _openPlanTracker(); },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 33, height: 33, decoration: BoxDecoration(color: _Zal.canvas.withOpacity(.10), borderRadius: BorderRadius.circular(11)),
                  child: const Icon(Icons.restaurant_rounded, color: _Zal.canvas, size: 18)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ТВОЙ ПЛАН ПИТАНИЯ', style: GoogleFonts.inter(color: _Zal.canvas.withOpacity(.7), fontSize: 8.5, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                const SizedBox(height: 2),
                Text(program.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(color: _Zal.canvas, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: -.3)),
              ])),
              const Icon(Icons.north_east_rounded, color: _Zal.canvas, size: 16),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${kcal.round()}', style: GoogleFonts.manrope(color: _Zal.canvas, fontSize: 30, height: 1, fontWeight: FontWeight.w900, letterSpacing: -1.4)),
                const SizedBox(height: 4),
                Text('из ${goal.round()} ккал', style: GoogleFonts.inter(color: _Zal.canvas.withOpacity(.72), fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(kcal > goal ? 'Перебор на ${(kcal - goal).round()} ккал' : 'Осталось ${(goal - kcal).round().clamp(0, 999999)} ккал',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: _Zal.canvas, fontSize: 11, fontWeight: FontWeight.w900)),
                const SizedBox(height: 9),
                _ProgressTrack(value: progress, color: _Zal.canvas, trackColor: _Zal.canvas.withOpacity(.16), height: 6),
              ])),
              const SizedBox(width: 16),
              _ProgressRing(value: progress, size: 76, color: _Zal.canvas, track: _Zal.canvas.withOpacity(.16), label: '${(progress * 100).round()}%'),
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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Zal.line),
        boxShadow: [BoxShadow(color: _Zal.shadow, blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Stack(children: [
        Positioned(
          right: -30, top: -40,
          child: IgnorePointer(child: Container(width: 150, height: 150,
              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [_Zal.claySoft, Colors.transparent])))),
        ),
        if (targets.isEmpty)
          _goalsEmpty()
        else
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const _TinyIcon(icon: Icons.flag_rounded, color: _Zal.clayDeep, background: _Zal.claySoft),
              const SizedBox(width: 10),
              Expanded(child: Text('Активных целей: ${targets.length}', maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w800))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(color: _Zal.background, borderRadius: BorderRadius.circular(9), border: Border.all(color: _Zal.line)),
                child: Text('ДО ${(targets.fold<double>(0, (m, t) => math.max(m, _safeProgress(t.progressPercent))) * 100).round()}%',
                    style: GoogleFonts.spaceMono(color: _Zal.clayDeep, fontSize: 9, fontWeight: FontWeight.w800)),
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
                  color: _Zal.background, borderRadius: BorderRadius.circular(11),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(11),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _expandedGoals = !_expandedGoals);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(11), border: Border.all(color: _Zal.line)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(
                          _expandedGoals ? 'Свернуть' : 'Ещё ${targets.length - 3}',
                          style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11, fontWeight: FontWeight.w900),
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
      color: _Zal.sageSoft, borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () { HapticFeedback.selectionClick(); _openTargets(); },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: _Zal.sageInk.withOpacity(.28))),
          child: Column(children: [
            Container(width: 56, height: 56,
                decoration: BoxDecoration(color: _Zal.paper, shape: BoxShape.circle, border: Border.all(color: _Zal.sageInk.withOpacity(.3))),
                child: const Icon(Icons.flag_outlined, color: _Zal.sageInk, size: 26)),
            const SizedBox(height: 12),
            Text('Поставь первую цель', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 16, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text('Жим 100 кг, 12 тренировок за месяц или минус 4 кг — цель превращает усилие в результат',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, height: 1.4)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: _Zal.sage, borderRadius: BorderRadius.circular(100)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.add_rounded, color: _Zal.canvas, size: 16),
                const SizedBox(width: 6),
                Text('Создать цель', style: GoogleFonts.inter(color: _Zal.canvas, fontSize: 12, fontWeight: FontWeight.w900)),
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
      color: accent.withOpacity(.10), borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: FitnessTargetDetailsScreen(target: target, isDark: false))));
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: accent.withOpacity(.45))),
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
                  decoration: const BoxDecoration(color: _Zal.paper, shape: BoxShape.circle),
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
                  decoration: BoxDecoration(color: _Zal.canvas, borderRadius: BorderRadius.circular(6)),
                  child: Text(done ? 'ВЫПОЛНЕНО' : 'ГЛАВНАЯ ЦЕЛЬ',
                      style: GoogleFonts.spaceMono(color: _Zal.sand, fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: .6)),
                ),
                const SizedBox(width: 6),
                Flexible(child: Text(_targetTypeLabel(target.type), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9.5, fontWeight: FontWeight.w700))),
              ]),
              const SizedBox(height: 6),
              Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 15.5, height: 1.15, fontWeight: FontWeight.w900, letterSpacing: -.3)),
              const SizedBox(height: 9),
              Row(children: [
                Expanded(child: _ProgressTrack(value: progress, color: accent, trackColor: _Zal.line, height: 5)),
                const SizedBox(width: 9),
                Text('${(progress * 100).round()}%', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w900)),
              ]),
            ])),
            const SizedBox(width: 4),
            Icon(done ? Icons.verified_rounded : Icons.arrow_outward_rounded, color: done ? _Zal.sageInk : _Zal.muted, size: 16),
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
      color: _Zal.background, borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: FitnessTargetDetailsScreen(target: target, isDark: false))));
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _Zal.line)),
          child: Row(children: [
            Container(
              width: 38, height: 38, clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: accent.withOpacity(.16), borderRadius: BorderRadius.circular(12)),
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
            Text('${(progress * 100).round()}%', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w900)),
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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _Zal.line),
        boxShadow: [BoxShadow(color: _Zal.shadow, blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Stack(children: [
        Positioned(right: -20, top: -20, child: IgnorePointer(child: Container(width: 120, height: 120,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [_Zal.sageSoft, Colors.transparent]))))),
        Positioned(left: -30, bottom: -30, child: IgnorePointer(child: Container(width: 150, height: 150,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [_Zal.slateSoft, Colors.transparent]))))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const _TinyIcon(icon: Icons.query_stats_rounded, color: _Zal.sageInk, background: _Zal.sageSoft),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('НЕДЕЛЬНЫЙ ОТЧЁТ', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
              const SizedBox(height: 2),
              Text('Тоннаж по дням', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 17, fontWeight: FontWeight.w900)),
            ])),
            if (streak > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(color: _Zal.claySoft, borderRadius: BorderRadius.circular(10)),
                child: Text('🔥 $streak', style: GoogleFonts.inter(color: _Zal.clayDeep, fontSize: 11, fontWeight: FontWeight.w900)),
              ),
          ]),
          const SizedBox(height: 17),
          if (!hasData)
            _analyticsEmpty()
          else ...[
            Row(children: [
              Expanded(child: _LightMetric(value: '${_compactVolume(totalVolume)} кг', label: 'ТОННАЖ', icon: '↗', color: _Zal.sageInk)),
              const SizedBox(width: 8),
              Expanded(child: _LightMetric(value: '${_compactVolume(average)} кг', label: 'СРЕДНЕЕ / ДЕНЬ', icon: '∿', color: _Zal.slate)),
              const SizedBox(width: 8),
              Expanded(child: _LightMetric(value: '$activeDays / 7', label: 'АКТИВНЫЕ ДНИ', icon: '◷', color: _Zal.clayDeep)),
            ]),
            const SizedBox(height: 22),
            SizedBox(height: 128, width: double.infinity, child: CustomPaint(painter: _WeeklyChartPainter(week.map((day) => day.volume).toList()))),
            const SizedBox(height: 9),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) => Text(labels[i],
                  style: GoogleFonts.inter(color: i == DateTime.now().weekday - 1 ? _Zal.ink : _Zal.muted, fontSize: 8, fontWeight: FontWeight.w900))),
            ),
            const SizedBox(height: 15),
            Container(height: 1, color: _Zal.line),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.emoji_events_rounded, color: _Zal.clayDeep, size: 16),
              const SizedBox(width: 7),
              Expanded(child: Text(
                bestIndex >= 0 ? 'Лучший день: ${labels[bestIndex]} · ${_compactVolume(bestVolume)} кг' : 'Продолжай — здесь появится твой лучший день',
                style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10, fontWeight: FontWeight.w700),
              )),
              Text('$streak дн. серия', style: GoogleFonts.inter(color: _Zal.clayDeep, fontSize: 9, fontWeight: FontWeight.w900)),
            ]),
          ],
        ]),
      ]),
    );
  }

  Widget _analyticsEmpty() {
    return Container(
      width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 15),
      decoration: BoxDecoration(color: _Zal.sageSoft, borderRadius: BorderRadius.circular(18), border: Border.all(color: _Zal.line)),
      child: Column(children: [
        const Icon(Icons.insights_rounded, color: _Zal.sageInk, size: 27),
        const SizedBox(height: 8),
        Text('Пока нет данных для графика', style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Проведи первую тренировку — и мы покажем динамику', textAlign: TextAlign.center,
            style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10, height: 1.4)),
      ]),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  04 · СЕРИЯ + НАГРАДЫ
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
      _Zal.sageInk,
      _Zal.slate,
      _Zal.iris,
      _Zal.sky,
      const Color(0xFFFFD18B),
    ];
    Color muscleColor(int index) => muscleColors[index % muscleColors.length];

    return _PressCard(
      onTap: _openProgress,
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
                  child: const Icon(Icons.biotech_rounded, color: _Zal.clayDeep, size: 20),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TRAINING DNA', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 2, color: _Zal.muted)),
                      const SizedBox(height: 3),
                      Text('ДНК тренировок', style: GoogleFonts.manrope(fontSize: 19, fontWeight: FontWeight.w800, color: _Zal.ink)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(color: _Zal.claySoft, borderRadius: BorderRadius.circular(30)),
                  child: Text('${allMuscles.length} ГРУПП', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1, color: _Zal.clayDeep)),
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
                      Text('MUSCLE INTELLIGENCE', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.8, color: _Zal.muted)),
                      const SizedBox(height: 5),
                      Text('Карта мышечной нагрузки', style: GoogleFonts.manrope(fontSize: 15, fontWeight: FontWeight.w800, color: _Zal.ink)),
                    ],
                  ),
                ),
                Text('LIFETIME', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: _Zal.muted.withOpacity(.7))),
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
                  gridColor: _Zal.muted.withOpacity(.16),
                  textColor: _Zal.ink,
                  mutedColor: _Zal.muted,
                ),
              ),
            )
          else
            const SizedBox(height: 220, child: Center(child: Text('Пока нет данных о мышечных группах'))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
            child: Row(
              children: [
                Container(width: 7, height: 7, decoration: const BoxDecoration(color: _Zal.clay, shape: BoxShape.circle)),
                const SizedBox(width: 7),
                Text('ОТНОСИТЕЛЬНЫЙ ТОННАЖ', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1, color: _Zal.muted)),
                const Spacer(),
                Text('МАКСИМУМ = 100%', style: GoogleFonts.inter(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: .7, color: _Zal.muted.withOpacity(.65))),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
              decoration: BoxDecoration(color: _Zal.background, borderRadius: BorderRadius.circular(17), border: Border.all(color: _Zal.muted.withOpacity(.10))),
              child: Row(
                children: [
                  Expanded(child: _DnaMetric(label: 'ГРУППЫ', value: '${activeMuscles.length}/${allMuscles.length}', icon: Icons.bubble_chart_rounded)),
                  Container(width: 1, height: 34, color: _Zal.muted.withOpacity(.15)),
                  Expanded(child: _DnaMetric(label: 'ОБЩИЙ ОБЪЁМ', value: formatVolume(totalVolume), icon: Icons.monitor_weight_outlined)),
                  Container(width: 1, height: 34, color: _Zal.muted.withOpacity(.15)),
                  Expanded(child: _DnaMetric(label: 'ЛИДЕР', value: strongestMuscle, icon: Icons.trending_up_rounded)),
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
              iconColor: _Zal.clayDeep,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              collapsedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text('ПОДРОБНАЯ АНАЛИТИКА', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5, color: _Zal.ink)),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Мышцы, тоннаж и тренировочная активность', style: GoogleFonts.inter(fontSize: 10, color: _Zal.muted)),
              ),
              children: [
                Row(
                  children: [
                    Text('МЫШЕЧНЫЕ ГРУППЫ', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: _Zal.muted)),
                    const Spacer(),
                    Text('${activeMuscles.length} АКТИВНЫХ', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700, color: _Zal.clayDeep)),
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
                              Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                              const SizedBox(width: 9),
                              Expanded(child: Text(group.displayName, style: GoogleFonts.manrope(fontSize: 12, fontWeight: FontWeight.w800, color: _Zal.ink))),
                              Text(formatVolume(volume), style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w800, color: _Zal.ink, fontFeatures: const [FontFeature.tabularFigures()])),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Stack(
                              children: [
                                Container(height: 5, width: double.infinity, color: _Zal.muted.withOpacity(.10)),
                                FractionallySizedBox(
                                  widthFactor: ratio.toDouble(),
                                  child: Container(
                                    height: 5,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      gradient: LinearGradient(colors: [color.withOpacity(.55), color]),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Text('$sets подходов', style: GoogleFonts.inter(fontSize: 9, color: _Zal.muted)),
                              const Spacer(),
                              Text('${(ratio * 100).round()}% от максимума', style: GoogleFonts.inter(fontSize: 9, color: _Zal.muted)),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 5),
                Divider(color: _Zal.muted.withOpacity(.14), height: 25),
                Row(
                  children: [
                    Text('НЕДЕЛЬНАЯ АКТИВНОСТЬ', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4, color: _Zal.muted)),
                    const Spacer(),
                    Text('$activeDays / 7 ДНЕЙ', style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w800, color: _Zal.clayDeep)),
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(child: _DnaMetric(label: 'ТРЕНИРОВКИ', value: '$workouts', icon: Icons.fitness_center_rounded)),
                    Expanded(child: _DnaMetric(label: 'АКТИВНЫЕ ДНИ', value: '$activeDays', icon: Icons.calendar_month_rounded)),
                    Expanded(child: _DnaMetric(label: 'СЕРИЯ', value: '$streak', icon: Icons.local_fire_department_rounded)),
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
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 250),
                                  height: isActive ? 30 : 12,
                                  decoration: BoxDecoration(
                                    color: isActive ? _Zal.clay : _Zal.muted.withOpacity(.13),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(weekLabels[index % weekLabels.length], style: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w700, color: isActive ? _Zal.ink : _Zal.muted)),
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
                  decoration: BoxDecoration(color: _Zal.claySoft, borderRadius: BorderRadius.circular(14), border: Border.all(color: _Zal.clay.withOpacity(.15))),
                  child: Row(
                    children: [
                      const Icon(Icons.layers_rounded, color: _Zal.clayDeep, size: 19),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Всего подходов по активным группам', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w600, color: _Zal.ink))),
                      Text('$totalSets', style: GoogleFonts.manrope(fontSize: 19, fontWeight: FontWeight.w900, color: _Zal.clayDeep)),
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
    if (workouts >= 10) result.add(const _AchievementData('💪', 'Десятка', '10 тренировок', _Zal.sageInk));
    if (volume >= 1000) result.add(const _AchievementData('⚡', 'Тонна', '1 000 кг объёма', _Zal.slate));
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
          child: Text(title, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4))),
      SizedBox(
        height: 83,
        child: ListView.separated(
          scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final item = items[index];
            if (item is _AchievementData) {
              return Container(
                width: 142, padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.circular(18), border: Border.all(color: _Zal.line)),
                child: Row(children: [
                  Text(item.emoji, style: const TextStyle(fontSize: 23)),
                  const SizedBox(width: 8),
                  Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, height: 1.25)),
                  ])),
                ]),
              );
            }
            final record = item as _RecordData;
            return Container(
              width: 142, padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.circular(18), border: Border.all(color: _Zal.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(children: [
                  Text(record.emoji, style: const TextStyle(fontSize: 15)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(record.value, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 17, fontWeight: FontWeight.w900))),
                ]),
                const SizedBox(height: 3),
                Text(record.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w700)),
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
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
      _QuickActionData(Icons.bolt_rounded, 'Тренировка', _Zal.sageInk, () => _quickStartWorkout(fitness)),
      _QuickActionData(Icons.history_rounded, 'Журнал', _Zal.clayDeep, _openWorkoutLog),
      _QuickActionData(Icons.fitness_center_rounded, 'Упражнения', _Zal.slate, _openExerciseLibrary),
      _QuickActionData(Icons.spa_rounded, 'Самочувствие', _Zal.sageInk, _openWellbeing),
      _QuickActionData(Icons.flag_rounded, 'Цели', _Zal.iris, _openTargets),
    ];
    return _StudioSection(
      number: '06', title: 'Инструменты', caption: 'ВСЁ НУЖНОЕ — В ОДНОМ МЕСТЕ',
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.circular(20), border: Border.all(color: _Zal.line)),
        child: Column(children: actions.asMap().entries.map((entry) {
          final i = entry.key; final action = entry.value;
          return Column(children: [
            InkWell(
              onTap: () { HapticFeedback.selectionClick(); action.onTap(); },
              borderRadius: BorderRadius.circular(15),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
                child: Row(children: [
                  Text('0${i + 1}', style: GoogleFonts.spaceMono(color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 15),
                  Container(width: 36, height: 36, decoration: BoxDecoration(color: action.color.withOpacity(.14), borderRadius: BorderRadius.circular(12)),
                      child: Icon(action.icon, color: action.color, size: 18)),
                  const SizedBox(width: 13),
                  Expanded(child: Text(action.label, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w900))),
                  const Icon(Icons.arrow_outward_rounded, color: _Zal.ink, size: 17),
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
              decoration: const BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 11, 18, 12),
                  child: Column(children: [
                    Container(width: 38, height: 4, decoration: BoxDecoration(color: _Zal.line, borderRadius: BorderRadius.circular(5))),
                    const SizedBox(height: 17),
                    Row(children: [
                      Container(width: 43, height: 43, decoration: BoxDecoration(color: _Zal.sageSoft, borderRadius: BorderRadius.circular(14)),
                          child: const Icon(Icons.bolt_rounded, color: _Zal.sageInk, size: 23)),
                      const SizedBox(width: 11),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Быстрая тренировка', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 18, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text('Выбери упражнения для своей сессии', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                      ])),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(color: _Zal.sageSoft, borderRadius: BorderRadius.circular(20)),
                        child: Text('${selectedExercises.length} выбрано', style: GoogleFonts.inter(color: _Zal.sageInk, fontSize: 10, fontWeight: FontWeight.w900)),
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
                        filled: true, fillColor: _Zal.background, contentPadding: const EdgeInsets.symmetric(vertical: 13),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: _Zal.line)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: _Zal.sageInk, width: 1.3)),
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
                          final muscleColor = exercise.muscleGroups.isNotEmpty ? _muscleGroupColor(exercise.muscleGroups.first) : _Zal.sageInk;
                          final imagePath = exercise.imageUrl;
                          return Material(
                            color: _Zal.paper, borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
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
                                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: isSelected ? _Zal.sageInk : _Zal.line, width: isSelected ? 1.3 : 0.8)),
                                child: Row(children: [
                                  Container(
                                    width: 46, height: 46, clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(color: muscleColor.withOpacity(0.12), borderRadius: BorderRadius.circular(13)),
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
                                    decoration: BoxDecoration(color: isSelected ? _Zal.sage : _Zal.paperAlt, shape: BoxShape.circle),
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
                          Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: provider, child: WorkoutExecutionScreen(day: quickDay, isDark: false))));
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _Zal.sage, disabledBackgroundColor: _Zal.paperAlt,
                          foregroundColor: _Zal.canvas, disabledForegroundColor: _Zal.muted,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.play_arrow_rounded, size: 20),
                          const SizedBox(width: 7),
                          Text(selectedExercises.isEmpty ? 'Добавь упражнения' : 'НАЧАТЬ · ${selectedExercises.length}',
                              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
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

  void _openWorkoutLog() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const WorkoutLogScreen(isDark: false))));
  void _openTargets() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const FitnessTargetsScreen(isDark: false))));
  void _openExerciseLibrary() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const ExerciseLibraryScreen(isDark: false))));
  void _openWellbeing() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const WellbeingScreen(isDark: false))));
  void _openProgress() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const ProgressScreen(isDark: false))));
  void _openProgramsHub() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<NutritionProvider>(), child: const ProgramsHubScreen())));
  void _openPlanTracker() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<NutritionProvider>(), child: const PlanTrackerScreen())));
}

// ═══════════════════════════════════════════════════════════════════
//  ПЛАВАЮЩИЙ НАВБАР — отдельные острова, светлая версия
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
  _NavTab('Главная', Icons.cottage_rounded, _Zal.sage, _Zal.sageInk, _Zal.canvas),
  _NavTab('Фитнес', Icons.fitness_center_rounded, _Zal.clay, _Zal.clayDeep, Colors.white),
  _NavTab('Питание', Icons.restaurant_rounded, _Zal.slate, _Zal.slate, Colors.white),
  _NavTab('Шагомер', Icons.directions_walk_rounded, _Zal.iris, _Zal.iris, Colors.white),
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
                  colors: [_Zal.background.withOpacity(0.0), _Zal.background.withOpacity(0.94)],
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

  TextStyle get _labelStyle => GoogleFonts.inter(fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 1.0, color: widget.meta.onAccent);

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
      widget.onTap();
    } else {
      setState(() => _preview = false);
      widget.onTap();
    }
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
        duration: widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 160),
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
              borderRadius: BorderRadius.circular(26),
              color: active ? meta.accent : _Zal.paper,
              border: Border.all(color: active ? meta.accent : _Zal.line, width: 1),
              boxShadow: [
                BoxShadow(color: _Zal.shadow, blurRadius: 16, offset: const Offset(0, 6)),
                BoxShadow(color: meta.accent.withOpacity(active ? 0.34 : 0.0), blurRadius: active ? 20 : 0, offset: const Offset(0, 6)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: Stack(children: [
                if (!active && progress != null)
                  Positioned.fill(child: CustomPaint(painter: _NavRingPainter(progress: progress, color: meta.deep))),
                Row(children: [
                  SizedBox(
                    width: 52,
                    child: Center(
                      child: TweenAnimationBuilder<Color?>(
                        tween: ColorTween(end: active ? meta.onAccent : meta.deep),
                        duration: widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 280),
                        builder: (_, color, __) => Icon(meta.icon, size: 21, color: color),
                      ),
                    ),
                  ),
                  Flexible(
                    child: ClipRect(
                      child: AnimatedOpacity(
                        opacity: active ? 1 : 0,
                        duration: widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 240),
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
                                      color: meta.onAccent.withOpacity(.85),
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
                    top: 9, right: 9,
                    child: Container(
                      width: 9, height: 9,
                      decoration: BoxDecoration(
                        color: _Zal.clay, shape: BoxShape.circle,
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
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _Zal.canvas,
                        borderRadius: BorderRadius.circular(100),
                        boxShadow: [BoxShadow(color: _Zal.shadow, blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(width: 4, height: 4, decoration: BoxDecoration(color: meta.accent, shape: BoxShape.circle)),
                        const SizedBox(width: 5),
                        Text(meta.label, style: GoogleFonts.inter(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .6)),
                      ]),
                    )
                        : AnimatedScale(
                      scale: active ? 1 : 0,
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                      child: Container(
                        width: 6, height: 6,
                        decoration: BoxDecoration(
                          color: meta.deep, shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: meta.accent.withOpacity(.8), blurRadius: 8, spreadRadius: 1)],
                        ),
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
  final String number;
  final String title;
  final String caption;
  final String? action;
  final VoidCallback? onAction;
  final Widget child;
  const _StudioSection({required this.number, required this.title, required this.caption, this.action, this.onAction, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 28, 18, 7),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Container(width: 34, height: 34, decoration: BoxDecoration(color: _Zal.sageSoft, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center, child: Text(number, style: GoogleFonts.spaceMono(color: _Zal.sageInk, fontSize: 10, fontWeight: FontWeight.w900))),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w800, letterSpacing: 1.05)),
          const SizedBox(height: 2),
          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 22, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -.8)),
        ])),
        if (action != null)
          Material(
            color: _Zal.paper, borderRadius: BorderRadius.circular(22),
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () { HapticFeedback.selectionClick(); onAction?.call(); },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: _Zal.line)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(action!, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 8, fontWeight: FontWeight.w900)),
                  const SizedBox(width: 5),
                  const Icon(Icons.arrow_outward_rounded, color: _Zal.sageInk, size: 12),
                ]),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 15),
      child,
    ]),
  );
}

class _PressCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color color;
  final EdgeInsets padding;
  const _PressCard({required this.child, this.onTap, this.color = _Zal.paper, this.padding = const EdgeInsets.all(14)});

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap == null ? null : () { HapticFeedback.selectionClick(); onTap!(); },
      borderRadius: BorderRadius.circular(22),
      child: Ink(
        padding: padding,
        decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _Zal.line),
          boxShadow: [BoxShadow(color: _Zal.shadow, blurRadius: 20, offset: const Offset(0, 8))],
        ),
        child: child,
      ),
    ),
  );
}

class _ProgressTrack extends StatelessWidget {
  final double value;
  final Color color;
  final Color trackColor;
  final double height;
  const _ProgressTrack({required this.value, required this.color, required this.trackColor, this.height = 6});

  @override
  Widget build(BuildContext context) {
    final progress = _safeProgress(value);
    return LayoutBuilder(builder: (context, constraints) {
      const count = 18;
      const gap = 3.0;
      final segmentWidth = math.max(0.0, (constraints.maxWidth - gap * (count - 1)) / count).toDouble();
      final active = (progress * count).ceil();
      return Row(children: List.generate(count, (i) => Container(
        width: segmentWidth,
        height: height,
        margin: EdgeInsets.only(right: i == count - 1 ? 0 : gap),
        color: i < active ? color : trackColor,
      )));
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
              value: animated, strokeWidth: 5, strokeCap: StrokeCap.butt,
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
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(11), border: Border.all(color: _Zal.line)),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

class _LightMetric extends StatelessWidget {
  final String value; final String label; final String icon; final Color color;
  const _LightMetric({required this.value, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 11, 9, 10),
    decoration: BoxDecoration(
      color: _Zal.background, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _Zal.line),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(width: 22, height: 22, decoration: BoxDecoration(color: color.withOpacity(.12), shape: BoxShape.circle),
            alignment: Alignment.center, child: Text(icon, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w900))),
        const Spacer(),
        Container(width: 5, height: 5, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      ]),
      const SizedBox(height: 8),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(value, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -.7))),
      const SizedBox(height: 2),
      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w800, letterSpacing: .45)),
    ]),
  );
}

class _OrbitDialPainter extends CustomPainter {
  final double progress;
  const _OrbitDialPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 9;
    final p = _safeProgress(progress);
    final track = Paint()..color = Colors.white.withOpacity(.22)..style = PaintingStyle.stroke..strokeWidth = 2;
    canvas.drawCircle(center, radius, track);
    final arc = Paint()..color = _Zal.sand..style = PaintingStyle.stroke..strokeWidth = 4..strokeCap = StrokeCap.square;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -math.pi / 2, math.pi * 2 * p, false, arc);
    final ticks = Paint()..color = Colors.white.withOpacity(.45)..strokeWidth = 1;
    for (var i = 0; i < 48; i++) {
      final a = (math.pi * 2 * i / 48) - math.pi / 2;
      final major = i % 4 == 0;
      final inner = radius + (major ? 5 : 7);
      final outer = radius + (major ? 12 : 9);
      canvas.drawLine(Offset(center.dx + math.cos(a) * inner, center.dy + math.sin(a) * inner),
          Offset(center.dx + math.cos(a) * outer, center.dy + math.sin(a) * outer), ticks);
    }
    final dotAngle = -math.pi / 2 + math.pi * 2 * p;
    final dot = Offset(center.dx + math.cos(dotAngle) * radius, center.dy + math.sin(dotAngle) * radius);
    canvas.drawCircle(dot, 4, Paint()..color = _Zal.clay);
  }

  @override
  bool shouldRepaint(covariant _OrbitDialPainter oldDelegate) => oldDelegate.progress != progress;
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
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: particle.width, height: particle.height), const Radius.circular(2)), paint);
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
      final color = value <= 0 ? _Zal.paperAlt : (i == DateTime.now().weekday - 1 ? _Zal.clay : (value == maxValue ? _Zal.sage : _Zal.slate));
      final paint = Paint()..color = color;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(7)), paint);
      if (value > 0) {
        final dotPaint = Paint()..color = _Zal.muted;
        canvas.drawCircle(Offset(x + barWidth / 2, baseline - barHeight - 6), 2, dotPaint);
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
        Text('Настроить Zal Life', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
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
        Text('Фон главного экрана', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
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
                borderRadius: BorderRadius.circular(15),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(15),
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
                    if (isSelected)
                      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: _Zal.sage, width: 3), borderRadius: BorderRadius.circular(15)))),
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
      decoration: const BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      child: SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(19, 10, 19, 10), child: child)),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: _Zal.line, borderRadius: BorderRadius.circular(5))));
}

class _SettingsAction extends StatelessWidget {
  final IconData icon; final String title; final String subtitle; final VoidCallback onTap;
  const _SettingsAction({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Zal.paper, borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _Zal.line)),
          child: Row(children: [
            Container(width: 39, height: 39, decoration: BoxDecoration(color: _Zal.sageSoft, borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: _Zal.sageInk, size: 19)),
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

class _DnaMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _DnaMetric({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 14, color: _Zal.clayDeep),
        const SizedBox(height: 6),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(fontSize: 13, fontWeight: FontWeight.w900, color: _Zal.ink)),
        const SizedBox(height: 3),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: .5, color: _Zal.muted)),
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
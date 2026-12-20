// home_screen.dart
// ZAL LIFE — HOME / LIGHT EDITORIAL REDESIGN
//
// СТРУКТУРА:
//   · Hero — editorial фото + девиз «Stärke durch Disziplin» (готика)
//   · Quick actions — покупки и кладовая
//   · Фокус-пара — Тренировка ⇄ Питание
//   · 01 · Мои цели — МИССИИ-МАРШРУТЫ (v18):
//       фото-циферблат (всегда идеальный круг) с кольцом прогресса
//       и меткой плана, маршрут-шкала: старт → чекпоинты → финишный флаг,
//       статус «в графике / опережаем / отстаём», темп, финиш.
//   · 02 · Нагрузка на мышцы — MUSCLE DONUT
//   · 03 · Трофеи
//   · 04 · Забота · SeasonVine
//   · 05 · Док действий
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zal_life/features/fitness/database/ui/screens/active_program_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/exercise_library_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/fitness_target_details_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/fitness_targets_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/progress_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/wellbeing_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/workout_execution_screen.dart';
import 'package:zal_life/features/fitness/database/ui/screens/workout_log_screen.dart';
import 'package:zal_life/features/fitness/models/fitness_models.dart';
import 'package:zal_life/features/fitness/models/fitness_plan.dart'; // 🆕 v18
import 'package:zal_life/features/fitness/providers/fitness_provider.dart';
import 'package:zal_life/features/fitness/providers/pedometer_provider.dart';
import 'package:zal_life/features/nutrition/providers/nutrition_provider.dart';
import 'package:zal_life/features/nutrition/providers/wellness_provider.dart';
import 'package:zal_life/features/nutrition/ui/screens/add_pantry_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/knowledge_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/plan_tracker_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/profile_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/programs_hub_screen.dart';
import 'package:zal_life/features/nutrition/ui/screens/shopping_mode_screen.dart';
import 'package:zal_life/features/nutrition/ui/widgets/season_vine_card.dart';
import 'features/day_feed/providers/day_feed_provider.dart';
import 'features/fitness/models/enums.dart';
import 'home_screen_light.dart';
import 'home_screen_style_selector.dart';

const int _weekGoal = 7;

String _enumKey(Object value) =>
    value.toString().split('.').last.toLowerCase();

double _safeProgress(num? value) {
  if (value == null) return 0;
  final v = value.toDouble();
  if (v.isNaN || v.isInfinite) return 0;
  return v.clamp(0.0, 1.0).toDouble();
}

String _exerciseEmoji(ExerciseType type) {
  final key = _enumKey(type);
  if (key.contains('strength')) return '🏋️';
  if (key.contains('cardio')) return '🏃';
  if (key.contains('bodyweight')) return '🤸';
  if (key.contains('boxing')) return '🥊';
  if (key.contains('yoga')) return '🧘';
  return '💪';
}

String _targetEmoji(FitnessTargetType type) {
  final key = _enumKey(type);
  if (key.contains('bodyweight')) return '⚖️';
  if (key.contains('strength')) return '🏋️';
  if (key.contains('cardio')) return '🏃';
  if (key.contains('volume')) return '📊';
  if (key.contains('boxing')) return '🥊';
  if (key.contains('hold')) return '🧘';
  return '🎯';
}

String _targetTypeLabel(FitnessTargetType type) {
  final key = _enumKey(type);
  if (key.contains('strength')) return 'Сила';
  if (key.contains('cardio')) return 'Кардио';
  if (key.contains('bodyweight') && key.contains('reps')) return 'Свой вес';
  if (key.contains('body')) return 'Тело';
  if (key.contains('volume')) return 'Объём';
  if (key.contains('boxing')) return 'Бокс';
  if (key.contains('hold')) return 'Статика';
  if (key.contains('endurance')) return 'Выносливость';
  return 'Личная цель';
}

Color _muscleGroupColor(MuscleGroup group) {
  final key = _enumKey(group);
  if (key.contains('chest')) return const Color(0xFFE87979);
  if (key.contains('back') || key.contains('lat')) return const Color(0xFF6E9FE8);
  if (key.contains('quad') || key.contains('glute')) return const Color(0xFF9B83D8);
  if (key.contains('shoulder') || key.contains('delt')) return const Color(0xFFE5A45F);
  if (key.contains('bicep') || key.contains('tricep')) return const Color(0xFFDB83B5);
  if (key.contains('ab') || key.contains('oblique')) return const Color(0xFF62B9A0);
  return _Zal.sage;
}

// ═════════════════════════════════════════════════════════
//  МАКРОГРУППЫ — 8 осей
// ═════════════════════════════════════════════════════════

class _MacroMuscle {
  final String name;
  final String shortName;
  final List<String> keys;
  const _MacroMuscle(this.name, this.shortName, this.keys);
}

const List<_MacroMuscle> _macroMuscles = [
  _MacroMuscle('Грудь', 'ГРУДЬ', ['chest']),
  _MacroMuscle('Спина', 'СПИНА', ['back', 'lat', 'traps', 'lowerback']),
  _MacroMuscle('Плечи', 'ПЛЕЧИ', ['shoulder', 'delt', 'anterior', 'posterior']),
  _MacroMuscle('Руки', 'РУКИ', ['biceps', 'triceps', 'forearms']),
  _MacroMuscle('Пресс', 'ПРЕСС', ['abs', 'obliques']),
  _MacroMuscle('Ягодицы', 'ЯГОДИЦЫ', ['glutes']),
  _MacroMuscle('Бёдра', 'БЁДРА', ['quadriceps', 'hamstrings']),
  _MacroMuscle('Икры', 'ИКРЫ', ['calves']),
];

// ═════════════════════════════════════════════════════════
//  LIGHT EDITORIAL PALETTE
// ═════════════════════════════════════════════════════════

class _Zal {
  static const canvas = Color(0xFFF5F5F0);
  static const paper = Color(0xFFFFFFFF);
  static const paperAlt = Color(0xFFEEF0E9);
  static const ink = Color(0xFF202720);
  static const muted = Color(0xFF858D83);
  static const line = Color(0xFFE2E6DE);
  static const forest = Color(0xFF24382B);
  static const forest2 = Color(0xFF2F4A38);
  static const lime = Color(0xFFD8F29A);
  static const limeDark = Color(0xFF9BC95C);
  static const rose = Color(0xFFD77D82);
  static const roseSoft = Color(0xFFF5E8E9);
  static const sage = Color(0xFF5C9975);
  static const sageSoft = Color(0xFFE8F0E8);
  static const peach = Color(0xFFC98760);
  static const peachSoft = Color(0xFFF5ECE6);
  static const blue = Color(0xFF7296C6);
  static const blueSoft = Color(0xFFE8EEF6);
  static const yellow = Color(0xFFC49B42);
  static const yellowSoft = Color(0xFFF5EFE0);
  static const dark = Color(0xFF202720);
  static const track = Color(0xFFE9ECE6);
  static const gold = Color(0xFFB98A3E);
  static const paperLight = Color(0xFFEEF0E9);
  static const paperSoft = Color(0xFFEEF0E9);
}

const List<String> _heroBackgrounds = [
  'assets/images/nature_hero.jpg',
  'assets/images/nature_hero2.jpg',
  'assets/images/nature_hero3.jpg',
  'assets/images/nature_hero4.jpg',
  'assets/images/nature_hero5.jpg',
  'assets/images/nature_hero6.jpg',
  'assets/images/nature_hero7.jpg',
  'assets/images/nature_hero8.jpg',
  'assets/images/nature_hero9.jpg',
  'assets/images/nature_hero10.jpg',
  'assets/images/nature_hero11.jpg',
  'assets/images/nature_hero12.jpg',
  'assets/images/nature_hero13.jpg',
  'assets/images/nature_hero14.jpg',
  'assets/images/nature_hero15.jpg',
  'assets/images/nature_hero16.jpg',
  'assets/images/nature_hero17.jpg',
  'assets/images/nature_hero18.jpg',
  'assets/images/nature_hero19.jpg',
  'assets/images/nature_hero20.jpg',
  'assets/images/nature_hero21.jpg',
  'assets/images/doroga.jpg',
  'assets/images/doroga2.jpg',
  'assets/images/doroga3.jpg',
  'assets/images/doroga4.jpg',
  'assets/images/doroga5.jpg',
  'assets/images/doroga6.jpg',
  'assets/images/doroga7.jpg',
  'assets/images/doroga8.jpg',
  'assets/images/doroga9.jpg',
  'assets/images/doroga10.jpg',
  'assets/images/doroga11.jpg',
  'assets/images/doroga12.jpg',
  'assets/images/doroga13.jpg',
  'assets/images/doroga14.jpg',
  'assets/images/doroga15.jpg',
  'assets/images/doroga16.jpg',
  'assets/images/doroga17.jpg',
];

const List<String> _backgroundNames = [
  'Тропа', 'Закат 1', 'Закат 2', 'Закат 3',
  'Лес', 'Горы', 'Закат 4', 'Рассвет',
  'Поле', 'Река', 'Озеро', 'Море',
  'Пляж', 'Пустыня', 'Водопад', 'Каньон',
  'Степь', 'Тайга', 'Луг', 'Дюны', 'Утёс',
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

String _formatVolume(double value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)} млн';
  if (value >= 10000) return '${(value / 1000).toStringAsFixed(1)} т';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(2)} т';
  return '${value.toStringAsFixed(0)} кг';
}

String _formatWaterMl(int ml) {
  if (ml >= 1000) return '${(ml / 1000).toStringAsFixed(1)} л';
  return '$ml мл';
}

// ═════════════════════════════════════════════════════════
//  ЭКРАН
// ═════════════════════════════════════════════════════════

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _confettiController;
  late final ScrollController _scrollController;
  late final List<_ConfettiParticle> _confettiParticles;
  bool? _weekGoalWasReached;
  String _profileName = 'Спортсмен';
  String? _avatarImagePath;
  String _heroBackground = _heroBackgrounds[1];
  bool _expandedGoals = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..forward();
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _scrollController = ScrollController();
    _confettiParticles = _makeConfetti();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedAvatar = prefs.getString('avatar_image_path');
      String? validAvatar = storedAvatar;
      if (storedAvatar != null &&
          storedAvatar.isNotEmpty &&
          !storedAvatar.startsWith('http://') &&
          !storedAvatar.startsWith('https://') &&
          !storedAvatar.startsWith('assets/')) {
        final file = File(storedAvatar);
        if (!await file.exists() || await file.length() == 0) {
          validAvatar = null;
          await prefs.remove('avatar_image_path');
        }
      }
      if (!mounted) return;
      setState(() {
        _profileName = prefs.getString('profile_name') ?? 'Спортсмен';
        _avatarImagePath = validAvatar;
        _heroBackground = prefs.getString('hero_bg_image') ?? _heroBackgrounds[1];
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _confettiController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<_ConfettiParticle> _makeConfetti() {
    final random = math.Random(73);
    const colors = [
      _Zal.limeDark, _Zal.peach, _Zal.rose,
      _Zal.blue, _Zal.yellow, _Zal.sage,
    ];
    return List.generate(
      70,
          (_) => _ConfettiParticle(
        x: random.nextDouble(),
        y: -random.nextDouble() * 0.7,
        drift: (random.nextDouble() - 0.5) * 330,
        speed: 0.65 + random.nextDouble() * 0.75,
        rotation: random.nextDouble() * math.pi * 2,
        spin: (random.nextDouble() - 0.5) * 10,
        width: 3 + random.nextDouble() * 6,
        height: 5 + random.nextDouble() * 9,
        color: colors[random.nextInt(colors.length)],
      ),
    );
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
    final weeklyWorkouts = _workoutsThisWeek(fitness, now);
    _checkWeekGoal(weeklyWorkouts);

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: Stack(
        children: [
          SafeArea(
            top: false,
            bottom: false,
            child: RefreshIndicator(
              color: _Zal.sage,
              backgroundColor: _Zal.paper,
              displacement: 48,
              onRefresh: _refresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: _heroHeader(fitness, nutrition, pedometer)),
                  SliverToBoxAdapter(child: _appear(0.10, _quickActionsRow(nutrition))),
                  SliverToBoxAdapter(child: _appear(0.18, _todayPairSection(fitness, nutrition))),
                  SliverToBoxAdapter(child: _appear(0.32, _goalsSection(fitness))),
                  SliverToBoxAdapter(child: _appear(0.46, _bodyReportSection(fitness))),
                  SliverToBoxAdapter(child: _appear(0.58, _trophiesSection(fitness))),
                  SliverToBoxAdapter(child: _appear(0.70, _wellnessSection(wellness, nutrition))),
                  SliverToBoxAdapter(child: _appear(0.80, _quickDocSection(fitness))),
                  const SliverToBoxAdapter(child: SizedBox(height: 132)),
                ],
              ),
            ),
          ),
          Positioned.fill(child: IgnorePointer(child: _confettiLayer())),
        ],
      ),
    );
  }

  Widget _appear(double delay, Widget child) {
    return AnimatedBuilder(
      animation: _entranceController,
      child: child,
      builder: (context, content) {
        final t = ((_entranceController.value - delay) / (1 - delay))
            .clamp(0.0, 1.0)
            .toDouble();
        final eased = Curves.easeOutCubic.transform(t);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, 25 * (1 - eased)),
            child: content,
          ),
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
        return CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(progress, _confettiParticles),
        );
      },
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HERO — фото без скругления + плавный переход в canvas
  // ═════════════════════════════════════════════════════════

  Widget _heroHeader(
      FitnessProvider fitness,
      NutritionProvider nutrition,
      PedometerProvider pedometer,
      ) {
    final now = DateTime.now();
    final summary = nutrition.getSummaryForDate(now);
    final weekly = _workoutsThisWeek(fitness, now);
    final targets = fitness.activeTargets;
    final totalVolumeWeek =
    _weekDays(fitness, now).fold<double>(0, (sum, d) => sum + d.volume);
    final topInset = MediaQuery.paddingOf(context).top;

    return GestureDetector(
      onTap: _openProfileScreen,
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: _AppImage(
                path: _heroBackground,
                fit: BoxFit.cover,
                fallback: const ColoredBox(color: _Zal.sageSoft),
              ),
            ),
            // Градиент: затемнение сверху для читаемости текста,
            // переход в canvas начинается низко (с 72%)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(.42),
                      Colors.black.withOpacity(.18),
                      Colors.black.withOpacity(.04),
                      _Zal.canvas.withOpacity(.0),
                      _Zal.canvas.withOpacity(.55),
                      _Zal.canvas.withOpacity(.92),
                      _Zal.canvas,
                    ],
                    stops: const [0, .18, .40, .62, .78, .90, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              right: -65,
              top: 100,
              child: IgnorePointer(
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        _Zal.limeDark.withOpacity(.14),
                        _Zal.limeDark.withOpacity(0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, topInset + 12, 20, 25),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Zal Life',
                        style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.6,
                          shadows: [
                            Shadow(
                              color: Colors.black.withOpacity(.6),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: _Zal.lime,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const Spacer(),
                      Material(
                        color: Colors.black.withOpacity(.35),
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _openSettings,
                          child: const Padding(
                            padding: EdgeInsets.all(11),
                            child: Icon(Icons.tune_rounded, color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 46),
                  Center(
                    child: Text(
                      'Stärke durch Disziplin',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.grenzeGotisch(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.1,
                        height: 1.02,
                        shadows: [
                          Shadow(
                            color: Colors.black.withOpacity(.7),
                            blurRadius: 20,
                          ),
                          Shadow(
                            color: Colors.black.withOpacity(.4),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _heroEditorialMetric(
                        value: _compactNumber(pedometer.steps),
                        label: 'ШАГОВ',
                        accent: _Zal.blue,
                      ),
                      _heroMetricDivider(),
                      _heroEditorialMetric(
                        value: '${summary.calories.round()}',
                        label: 'ККАЛ',
                        accent: _Zal.rose,
                      ),
                      _heroMetricDivider(),
                      _heroEditorialMetric(
                        value: '$weekly/$_weekGoal',
                        label: 'ТРЕНИРОВОК',
                        accent: _Zal.limeDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(height: 1, color: Colors.white.withOpacity(.25)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _heroBottomMetric(Icons.water_drop_outlined,
                          _formatWaterMl(summary.waterMl), 'ВОДА', _Zal.sage),
                      const SizedBox(width: 18),
                      _heroBottomMetric(Icons.flag_outlined,
                          '${targets.length}', 'ЦЕЛИ', _Zal.peach),
                      const SizedBox(width: 18),
                      _heroBottomMetric(Icons.fitness_center_rounded,
                          _compactVolume(totalVolumeWeek), 'КГ ЗА НЕДЕЛЮ', _Zal.yellow),
                      const Spacer(),
                      Icon(Icons.arrow_outward_rounded,
                          color: Colors.white.withOpacity(.6), size: 17),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroEditorialMetric({
    required String value,
    required String label,
    required Color accent,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              color: Colors.white,
              fontSize: 27,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(.5),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(.82),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    shadows: [
                      Shadow(
                        color: Colors.black.withOpacity(.4),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMetricDivider() => Container(
    width: 1,
    height: 38,
    margin: const EdgeInsets.only(right: 17),
    color: Colors.white.withOpacity(.28),
  );

  Widget _heroBottomMetric(IconData icon, String value, String label, Color accent) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: accent),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: GoogleFonts.manrope(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  shadows: [
                    Shadow(color: Colors.black.withOpacity(.4), blurRadius: 4),
                  ],
                )),
            Text(label,
                style: GoogleFonts.inter(
                  color: Colors.white.withOpacity(.65),
                  fontSize: 6.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .6,
                  shadows: [
                    Shadow(color: Colors.black.withOpacity(.3), blurRadius: 3),
                  ],
                )),
          ],
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  ПОКУПКИ / КЛАДОВАЯ
  // ═════════════════════════════════════════════════════════

  Widget _quickActionsRow(NutritionProvider nutrition) {
    final shoppingCount = nutrition.activeShoppingList.length;
    final expiringCount = nutrition.expiringSoonItems.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: _actionTile(
              icon: Icons.shopping_bag_outlined,
              title: 'Покупки',
              subtitle: shoppingCount > 0 ? '$shoppingCount позиций' : 'Список пуст',
              badge: shoppingCount > 0 ? '$shoppingCount' : null,
              tint: _Zal.limeDark,
              onTap: () => _openShoppingMode(nutrition),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _actionTile(
              icon: Icons.kitchen_outlined,
              title: 'Кладовая',
              subtitle: expiringCount > 0 ? '$expiringCount скоро истекают' : 'Запасы в порядке',
              badge: expiringCount > 0 ? '$expiringCount' : null,
              tint: expiringCount > 0 ? _Zal.peach : _Zal.sage,
              onTap: () => _openAddPantry(nutrition),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String? badge,
    required Color tint,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 76),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: _Zal.line),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF344333).withOpacity(.035),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: tint.withOpacity(.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: tint, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(title,
                        style: GoogleFonts.manrope(
                            color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: _Zal.muted, fontSize: 8.5, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              if (badge != null)
                Text(badge,
                    style: GoogleFonts.manrope(
                        color: tint, fontSize: 12, fontWeight: FontWeight.w900))
              else
                Icon(Icons.arrow_outward_rounded, color: _Zal.muted, size: 14),
            ],
          ),
        ),
      ),
    );
  }

  Widget _todayPairSection(FitnessProvider fitness, NutritionProvider nutrition) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 28, 2, 0),
      child: _TodayPair(
        fitness: fitness,
        nutrition: nutrition,
        onOpenWellbeing: _openWellbeing,
        onOpenPlanTracker: _openPlanTracker,
        onOpenProgramsHub: _openProgramsHub,
        onQuickStartWorkout: () => _quickStartWorkout(fitness),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  01 · МОИ ЦЕЛИ — МИССИИ-МАРШРУТЫ (v18)
  // ═════════════════════════════════════════════════════════

  Widget _goalsSection(FitnessProvider fitness) {
    final targets = List<FitnessTarget>.from(fitness.activeTargets);
    final completedCount = fitness.completedTargets.length;
    final planned = targets.where((t) => t.hasPlan).toList();
    final onTrackCount = planned
        .where((t) =>
    t.planStatus == TargetPlanStatus.onTrack ||
        t.planStatus == TargetPlanStatus.ahead)
        .length;
    final behindCount =
        planned.where((t) => t.planStatus == TargetPlanStatus.behind).length;
    final noPlanCount = targets.length - planned.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 34, 18, 16),
          child: _sectionHeaderRow(
            number: '01',
            title: 'Мои цели',
            subtitle: targets.isEmpty
                ? 'Выбери следующую вершину'
                : '${targets.length} активных миссий · маршрут к каждой',
            accent: _Zal.limeDark,
            action: targets.isEmpty ? 'Создать цель' : 'Все цели',
            onAction: _openTargets,
          ),
        ),
        if (targets.isEmpty)
          _goalsEmptyBanner()
        else ...[
          if (planned.isNotEmpty || noPlanCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [
                  if (onTrackCount > 0)
                    _goalOverviewChip('● $onTrackCount В ГРАФИКЕ', _Zal.sage),
                  if (behindCount > 0)
                    _goalOverviewChip('● $behindCount ОТСТАЮТ', _Zal.rose),
                  if (noPlanCount > 0)
                    _goalOverviewChip('○ $noPlanCount БЕЗ ПЛАНА', _Zal.muted),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(left: 18),
            child: Column(
              children: [
                for (var i = 0;
                i < (_expandedGoals ? targets.length : math.min(targets.length, 2));
                i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _goalMissionTile(targets[i], fitness),
                ],
              ],
            ),
          ),
          if (targets.length > 2)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _expandedGoals = !_expandedGoals);
                  },
                  icon: Icon(
                    _expandedGoals
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _Zal.sage,
                    size: 18,
                  ),
                  label: Text(
                    _expandedGoals ? 'Свернуть' : 'Ещё ${targets.length - 2} цели',
                    style: GoogleFonts.inter(
                        color: _Zal.sage, fontSize: 11, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
        ],
        if (completedCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _openTargets,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events_outlined, color: _Zal.gold, size: 17),
                    const SizedBox(width: 8),
                    Text('Достигнуто целей: $completedCount',
                        style: GoogleFonts.inter(
                            color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w700)),
                    const Spacer(),
                    const Icon(Icons.arrow_forward_rounded, color: _Zal.muted, size: 15),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _goalOverviewChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(.30)),
      ),
      child: Text(label,
          style: GoogleFonts.inter(
              color: color, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .6)),
    );
  }

  void _openMissionDetails(FitnessTarget target, FitnessProvider fitness) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: fitness,
          child: FitnessTargetDetailsScreen(target: target, isDark: false),
        ),
      ),
    );
  }

  double _goalProgress(FitnessTarget t) {
    final span = (t.targetValue - t.startValue).abs();
    if (span <= 0) {
      if (t.targetValue <= 0) return 0;
      return _safeProgress(t.currentValue / t.targetValue);
    }
    if (!t.isAscending && t.currentValue <= 0) return 0;
    final done = t.isAscending
        ? t.currentValue - t.startValue
        : t.startValue - t.currentValue;
    return _safeProgress(done / span);
  }

  double _goalPosOf(FitnessTarget t, double value) {
    final span = (t.targetValue - t.startValue).abs();
    if (span <= 0) return 1;
    final d = t.isAscending ? value - t.startValue : t.startValue - value;
    return (d / span).clamp(0.0, 1.0).toDouble();
  }

  (String, Color, IconData) _planStatusInfo(FitnessTarget t) {
    switch (t.planStatus) {
      case TargetPlanStatus.ahead:
        return (
        'Опережение +${_goalNumber(t.planDelta ?? 0)}',
        _Zal.sage,
        Icons.trending_up_rounded
        );
      case TargetPlanStatus.onTrack:
        return ('В графике', _Zal.sage, Icons.check_circle_rounded);
      case TargetPlanStatus.behind:
        return (
        'Отставание −${_goalNumber((t.planDelta ?? 0).abs())}',
        _Zal.rose,
        Icons.trending_down_rounded
        );
      case TargetPlanStatus.completed:
        return ('Достигнуто', _Zal.gold, Icons.emoji_events_rounded);
      case TargetPlanStatus.noPlan:
        return ('', _Zal.muted, Icons.route_rounded);
    }
  }

  String _goalDate(DateTime d) {
    const m = ['янв', 'фев', 'мар', 'апр', 'мая', 'июн', 'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'];
    return '${d.day} ${m[d.month - 1]}';
  }

  Widget _goalMissionTile(FitnessTarget target, FitnessProvider fitness) {
    final progress = _goalProgress(target);
    final accent = target.accentColor;
    final done = progress >= .999;
    final hasPlan = target.hasPlan;
    final showPlanMarks = hasPlan && !done;

    Exercise? exercise;
    final exerciseId = target.exerciseId;
    if (exerciseId != null && exerciseId.isNotEmpty) {
      for (final item in fitness.exercises) {
        if (item.id == exerciseId) {
          exercise = item;
          break;
        }
      }
    }

    final imagePath = exercise?.imageUrl;
    final emoji = exercise != null
        ? _exerciseEmoji(exercise.exerciseType)
        : _targetEmoji(target.type);

    final remaining = target.isAscending
        ? (target.targetValue - target.currentValue).clamp(0.0, double.infinity).toDouble()
        : (target.currentValue - target.targetValue).clamp(0.0, double.infinity).toDouble();

    final tileHeight = hasPlan ? 168.0 : 140.0;
    final (statusLabel, statusColor, statusIcon) =
    hasPlan ? _planStatusInfo(target) : ('', _Zal.muted, Icons.route_rounded);

    final borderColor = done
        ? _Zal.sage.withOpacity(.45)
        : hasPlan
        ? statusColor.withOpacity(.35)
        : accent.withOpacity(.25);

    final paceText = hasPlan
        ? '${target.isAscending ? '+' : '−'}${_goalNumber(target.planPace ?? 0)} ${target.unit}/${target.planPeriod.short}'
        : '';

    final planValue =
    showPlanMarks ? target.plannedValueAt(DateTime.now()) : null;
    final planPos = planValue != null ? _goalPosOf(target, planValue) : null;

    final finish = hasPlan && !done
        ? FitnessPlan.simulateFinish(target, target.planPacePerWeek)
        : null;
    final meets = target.planMeetsDeadline;

    final milestones = <(double, bool)>[
      if (showPlanMarks)
        for (final m in FitnessPlan.milestones(target))
          if (_goalPosOf(target, m.value) < .97)
            (_goalPosOf(target, m.value), m.reached),
    ];

    final days = target.daysUntilDeadline;
    final (deadlineLabel, deadlineColor) = target.deadline == null
        ? ('БЕЗ СРОКА', _Zal.muted)
        : target.isOverdue
        ? ('ПРОСРОЧЕНО', _Zal.rose)
        : days == 0
        ? ('СЕГОДНЯ', _Zal.peach)
        : ('$days ДН', days != null && days <= 7 ? _Zal.peach : _Zal.muted);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openMissionDetails(target, fitness),
        borderRadius: BorderRadius.horizontal(left: Radius.circular(tileHeight / 2)),
        child: Ink(
          height: tileHeight,
          decoration: BoxDecoration(
            color: _Zal.paper,
            borderRadius: BorderRadius.horizontal(left: Radius.circular(tileHeight / 2)),
            border: Border.all(color: borderColor),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF344333).withOpacity(.035),
                blurRadius: 18,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                height: tileHeight,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: ClipOval(
                            child: ColoredBox(
                              color: accent.withOpacity(.12),
                              child: imagePath != null && imagePath.isNotEmpty
                                  ? _AppImage(
                                path: imagePath,
                                fit: BoxFit.cover,
                                fallback: Center(
                                  child: Text(emoji,
                                      style: const TextStyle(fontSize: 32)),
                                ),
                              )
                                  : Center(
                                child: Text(emoji,
                                    style: const TextStyle(fontSize: 32)),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _GoalRingPainter(
                            progress: progress,
                            planProgress: planPos,
                            accent: done ? _Zal.sage : accent,
                          ),
                        ),
                      ),
                      if (hasPlan)
                        Positioned(
                          bottom: 4,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: _Zal.paper,
                              shape: BoxShape.circle,
                              border: Border.all(color: statusColor, width: 1.6),
                              boxShadow: [
                                BoxShadow(
                                    color: statusColor.withOpacity(.3),
                                    blurRadius: 8),
                              ],
                            ),
                            child: Icon(statusIcon, color: statusColor, size: 13),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              done
                                  ? 'ВЫПОЛНЕНО'
                                  : _targetTypeLabel(target.type).toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                color: done ? _Zal.sage : accent,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .75,
                              ),
                            ),
                          ),
                          Text(deadlineLabel,
                              style: GoogleFonts.inter(
                                  color: deadlineColor,
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .5)),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        target.name.trim().isEmpty ? 'Личная цель' : target.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(
                            color: _Zal.ink, fontSize: 14, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(_goalNumber(target.currentValue),
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 22,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.8)),
                          const SizedBox(width: 5),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              '→ ${_goalNumber(target.targetValue)} ${target.unit}',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          const Spacer(),
                          Text('${(progress * 100).round()}%',
                              style: GoogleFonts.manrope(
                                  color: done ? _Zal.sage : accent,
                                  fontSize: 17,
                                  height: 1,
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 14,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _GoalRoutePainter(
                            progress: progress,
                            planProgress: planPos,
                            milestones: milestones,
                            accent: done ? _Zal.sage : accent,
                            done: done,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text('СТАРТ ${_goalNumber(target.startValue)}',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted.withOpacity(.8),
                                  fontSize: 7,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .5)),
                          const Spacer(),
                          Flexible(
                            child: Text(
                              done
                                  ? 'МИССИЯ ЗАВЕРШЕНА'
                                  : showPlanMarks
                                  ? 'план сегодня ${_goalNumber(planValue!)}'
                                  : 'осталось ${_goalNumber(remaining)} ${target.unit}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                  color: done
                                      ? _Zal.sage
                                      : showPlanMarks
                                      ? _Zal.ink.withOpacity(.7)
                                      : _Zal.muted,
                                  fontSize: 7.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .3),
                            ),
                          ),
                          const Spacer(),
                          Text('ЦЕЛЬ ${_goalNumber(target.targetValue)}',
                              style: GoogleFonts.inter(
                                  color: _Zal.sage.withOpacity(.85),
                                  fontSize: 7,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .5)),
                        ],
                      ),
                      if (hasPlan) ...[
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            Container(
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                color: statusColor,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: statusColor.withOpacity(.5),
                                      blurRadius: 5),
                                ],
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(statusLabel.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                      color: statusColor,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: .5)),
                            ),
                            const Spacer(),
                            Text(paceText,
                                style: GoogleFonts.inter(
                                    color: _Zal.muted,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.flag_rounded,
                                size: 9, color: _Zal.muted.withOpacity(.8)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                done
                                    ? 'Цель достигнута 🏆'
                                    : finish != null
                                    ? 'финиш по плану: ${_goalDate(finish)}'
                                    : 'финиш: —',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                    color: _Zal.muted,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (!done && meets == false)
                              Text('НЕ УСПЕВАЕМ',
                                  style: GoogleFonts.inter(
                                      color: _Zal.rose,
                                      fontSize: 7.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: .4))
                            else if (!done)
                              Text('осталось ${_goalNumber(remaining)} ${target.unit}',
                                  style: GoogleFonts.inter(
                                      color: _Zal.muted,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ] else if (!done) ...[
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            Icon(Icons.route_rounded,
                                size: 10, color: _Zal.peach.withOpacity(.8)),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                'Темп не задан · открой миссию и настрой маршрут',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                    color: _Zal.peach.withOpacity(.75),
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
            ],
          ),
        ),
      ),
    );
  }

  String _goalNumber(double value) {
    if (!value.isFinite) return '0';
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
  }

  Widget _goalsEmptyBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
      child: Material(
        color: _Zal.peachSoft,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            HapticFeedback.selectionClick();
            _openTargets();
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: _Zal.peach.withOpacity(.25)),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _Zal.peach.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.flag_rounded, color: _Zal.peach, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Поставь первую цель',
                          style: GoogleFonts.manrope(
                              color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text('Жим 100 кг или минус 4 кг',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                              color: _Zal.muted, fontSize: 11, height: 1.35)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_rounded, color: _Zal.peach, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  02 · ОТЧЁТ ТЕЛА
  // ═════════════════════════════════════════════════════════

  Widget _bodyReportSection(FitnessProvider fitness) {
    final now = DateTime.now();
    final week = _weekDays(fitness, now);
    final muscleData = fitness.getTonnageByMuscle();
    final volumes = <double>[];
    final sets = <double>[];
    final exerciseEntries = <double>[];

    for (final macro in _macroMuscles) {
      var volume = 0.0;
      var setCount = 0.0;
      var workoutCount = 0.0;
      muscleData.forEach((group, info) {
        final key = _enumKey(group).replaceAll('_', '').replaceAll('-', '');
        if (macro.keys.any((part) => key.contains(part))) {
          volume += info.totalVolume;
          setCount += info.totalSets;
          workoutCount += info.totalWorkouts;
        }
      });
      volumes.add(volume);
      sets.add(setCount);
      exerciseEntries.add(workoutCount);
    }

    final totalVolumeWeek = week.fold<double>(0, (sum, day) => sum + day.volume);
    final activeDaysWeek = week.where((day) => day.workouts > 0).length;

    return Padding(
      padding: const EdgeInsets.only(top: 38),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: _sectionHeaderRow(
              number: '02',
              title: 'Нагрузка на мышцы',
              subtitle: 'Объём, подходы и количество упражнений',
              accent: _Zal.sage,
              action: 'Журнал',
              onAction: _openWorkoutLog,
            ),
          ),
          const SizedBox(height: 12),
          _BodyReportCard(
            week: week,
            muscleVolumes: volumes,
            muscleSets: sets,
            muscleExerciseEntries: exerciseEntries,
            totalVolumeWeek: totalVolumeWeek,
            activeDaysWeek: activeDaysWeek,
            onTapProgress: _openProgress,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ДАННЫЕ — бейджи и личные рекорды
  // ═══════════════════════════════════════════════════════════

  List<_AchievementData> _earnedBadges(Map<String, dynamic> stats) {
    final workouts = _statInt(stats, 'totalWorkouts');
    final streak = _statInt(stats, 'currentStreak');
    final volume = _statDouble(stats, 'totalVolume');
    final result = <_AchievementData>[];
    if (workouts >= 1) {
      result.add(const _AchievementData('🏅', 'Первый шаг', 'Первая тренировка', _Zal.peach));
    }
    if (streak >= 7) {
      result.add(const _AchievementData('🔥', 'Неделя', '7 дней подряд', _Zal.rose));
    }
    if (workouts >= 10) {
      result.add(const _AchievementData('💪', 'Десятка', '10 тренировок', _Zal.limeDark));
    }
    if (volume >= 1000) {
      result.add(const _AchievementData('⚡', 'Тонна', '1 000 кг объёма', _Zal.yellow));
    }
    if (streak >= 30) {
      result.add(const _AchievementData('👑', 'Месяц', '30 дней подряд', _Zal.sage));
    }
    return result;
  }

  _NextPendingBadge? _nextPendingBadge(Map<String, dynamic> stats) {
    final workouts = _statInt(stats, 'totalWorkouts');
    final streak = _statInt(stats, 'currentStreak');
    final volume = _statDouble(stats, 'totalVolume');
    final milestones = [
      if (workouts < 1) _NextPendingBadge('🏅', 'Первый шаг', workouts / 1),
      if (streak < 7) _NextPendingBadge('🔥', 'Неделя', streak / 7),
      if (workouts < 10) _NextPendingBadge('💪', 'Десятка', workouts / 10),
      if (volume < 1000) _NextPendingBadge('⚡', 'Тонна', volume / 1000),
      if (streak < 30) _NextPendingBadge('👑', 'Месяц', streak / 30),
    ];
    if (milestones.isEmpty) return null;
    milestones.sort((a, b) => b.progress.compareTo(a.progress));
    return milestones.first;
  }

  List<_RecordData> _personalRecords(
      FitnessProvider fitness, Map<String, dynamic> stats) {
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
    if (maxWorkoutVolume > 0) {
      records.add(_RecordData('⚡', _compactVolume(maxWorkoutVolume), 'кг за трен.'));
    }
    if (byDay.isNotEmpty) {
      final maxPerDay = byDay.values.reduce((a, b) => a > b ? a : b);
      if (maxPerDay > 0) records.add(_RecordData('🏋️', '$maxPerDay', 'за день'));
    }
    final totalWorkouts = _statInt(stats, 'totalWorkouts');
    final totalVolume = _statDouble(stats, 'totalVolume');
    if (totalWorkouts > 0) {
      records.add(_RecordData('🎯', _compactNumber(totalWorkouts), 'всего'));
    }
    if (totalVolume > 0) {
      records.add(_RecordData('🔥', '${_compactVolume(totalVolume)} кг', 'общий'));
    }
    return records;
  }

  // ═════════════════════════════════════════════════════════
  //  03 · ПОЛКА ТРОФЕЕВ
  // ═════════════════════════════════════════════════════════

  Widget _trophiesSection(FitnessProvider fitness) {
    final stats = fitness.getStats();
    final streak = _statInt(stats, 'currentStreak');
    final badges = _earnedBadges(stats);
    final records = _personalRecords(fitness, stats);
    final nextBadge = _nextPendingBadge(stats);
    final totalItems = (streak > 0 ? 1 : 0) +
        badges.length + records.length + (nextBadge != null ? 1 : 0);
    if (totalItems == 0) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 34, 18, 17),
          child: _sectionHeaderRow(
            number: '03',
            title: 'Полка трофеев',
            subtitle: 'То, что уже твоё',
            accent: _Zal.gold,
            action: 'Прогресс',
            onAction: _openProgress,
          ),
        ),
        SizedBox(
          height: 112,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            children: [
              if (streak > 0)
                _trophyTile(value: '$streak', label: 'ДНЕЙ ПОДРЯД', emoji: '🔥', accent: _Zal.peach),
              for (final b in badges)
                _trophyMedal(emoji: b.emoji, name: b.title, accent: b.color),
              for (final r in records)
                _trophyPill(emoji: r.emoji, value: r.value, label: r.label),
              if (nextBadge != null)
                _trophyNext(emoji: nextBadge.emoji, label: nextBadge.title, progress: nextBadge.progress),
            ],
          ),
        ),
      ],
    );
  }

  Widget _trophyTile({
    required String value,
    required String label,
    required String emoji,
    required Color accent,
  }) {
    return Container(
      width: 134,
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withOpacity(.30)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF344333).withOpacity(.035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const Spacer(),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: accent.withOpacity(0.7), blurRadius: 6)],
                ),
              ),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: GoogleFonts.manrope(
                    color: _Zal.ink, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -.5)),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: GoogleFonts.inter(
                  color: accent, fontSize: 7.5, fontWeight: FontWeight.w800, letterSpacing: 1)),
        ],
      ),
    );
  }

  Widget _trophyMedal({required String emoji, required String name, required Color accent}) {
    return Container(
      width: 86,
      margin: const EdgeInsets.only(right: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: accent.withOpacity(0.38), width: 1.5),
              boxShadow: [
                BoxShadow(
                    color: accent.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Center(child: Text(emoji, style: const TextStyle(fontSize: 28))),
          ),
          const SizedBox(height: 8),
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  color: _Zal.ink, fontSize: 9, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _trophyPill({required String emoji, required String value, required String label}) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF344333).withOpacity(.035),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: GoogleFonts.manrope(
                      color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: -.3)),
              const SizedBox(height: 1),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _trophyNext({required String emoji, required String label, required double progress}) {
    return Container(
      width: 96,
      margin: const EdgeInsets.only(right: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 62,
            height: 62,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => CircularProgressIndicator(
                      value: v,
                      strokeWidth: 2.5,
                      strokeCap: StrokeCap.round,
                      backgroundColor: _Zal.track,
                      valueColor: const AlwaysStoppedAnimation(_Zal.muted),
                    ),
                  ),
                ),
                Opacity(
                  opacity: 0.32,
                  child: Text(emoji, style: const TextStyle(fontSize: 26)),
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(color: _Zal.muted, shape: BoxShape.circle),
                    child: const Icon(Icons.lock_rounded, color: _Zal.canvas, size: 9),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  04 · ЗАБОТА · SeasonVine
  // ═════════════════════════════════════════════════════════

  Widget _wellnessSection(WellnessProvider wellness, NutritionProvider nutrition) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 34, 18, 17),
          child: _sectionHeaderRow(
            number: '04',
            title: 'Забота',
            subtitle: 'Тонус, сон и вода',
            accent: _Zal.sage,
            action: 'База знаний',
            onAction: _openKnowledge,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SeasonVineCard(
              wellness: wellness,
              nutrition: nutrition,
              scale: (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2).toDouble(),
              onOpenKnowledge: _openKnowledge,
            ),
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  05 · ДОК ДЕЙСТВИЙ
  // ═════════════════════════════════════════════════════════

  Widget _quickDocSection(FitnessProvider fitness) {
    final actions = <_HomeQuickAction>[
      _HomeQuickAction(Icons.bolt_rounded, 'Старт', 'Начать тренировку', _Zal.limeDark, () => _quickStartWorkout(fitness)),
      _HomeQuickAction(Icons.history_rounded, 'История', 'Журнал тренировок', _Zal.peach, _openWorkoutLog),
      _HomeQuickAction(Icons.fitness_center_rounded, 'Упражнения', 'Открыть базу', _Zal.sage, _openExerciseLibrary),
      _HomeQuickAction(Icons.spa_rounded, 'Баланс', 'Самочувствие', _Zal.rose, _openWellbeing),
      _HomeQuickAction(Icons.flag_rounded, 'Цели', 'Настроить ориентиры', _Zal.yellow, _openTargets),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 34, 0, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 14, bottom: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ДЕЙСТВУЙ',
                          style: GoogleFonts.inter(
                              color: _Zal.peach, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                      const SizedBox(height: 4),
                      Text('Твои быстрые маршруты',
                          style: GoogleFonts.manrope(
                              color: _Zal.ink, fontSize: 20, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                Text('ЛИСТАЙ  →',
                    style: GoogleFonts.inter(
                        color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1)),
              ],
            ),
          ),
          SizedBox(
            height: 148,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: actions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 11),
              itemBuilder: (context, index) {
                final action = actions[index];
                final featured = index == 0;
                return Material(
                  color: featured ? action.color : _Zal.paper,
                  borderRadius: BorderRadius.circular(30),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      action.onTap();
                    },
                    child: Container(
                      width: featured ? 190 : 164,
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                            color: featured ? action.color : action.color.withOpacity(.28)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF344333).withOpacity(.05),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -9,
                            top: -12,
                            child: Icon(action.icon,
                                size: 78,
                                color: (featured ? Colors.white : action.color).withOpacity(.11)),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                    color: featured
                                        ? Colors.white.withOpacity(.22)
                                        : action.color.withOpacity(.12),
                                    shape: BoxShape.circle),
                                child: Icon(action.icon,
                                    color: featured ? _Zal.forest : action.color,
                                    size: 21),
                              ),
                              const Spacer(),
                              Text(action.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.manrope(
                                      color: featured ? _Zal.forest : _Zal.ink,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(height: 3),
                              Text(action.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                      color: featured
                                          ? _Zal.forest.withOpacity(.72)
                                          : _Zal.muted,
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  ВСПОМОГАТЕЛЬНЫЕ ВИДЖЕТЫ
  // ═════════════════════════════════════════════════════════

  Widget _sectionHeaderRow({
    required String number,
    required String title,
    required String subtitle,
    required Color accent,
    String? action,
    VoidCallback? onAction,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(number,
                      style: GoogleFonts.inter(
                          color: accent, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                  const SizedBox(width: 8),
                  Container(width: 22, height: 1, color: accent.withOpacity(.55)),
                  const SizedBox(width: 8),
                  Text('ZAL / INSIGHTS',
                      style: GoogleFonts.inter(
                          color: _Zal.muted.withOpacity(.8),
                          fontSize: 7,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.25)),
                ],
              ),
              const SizedBox(height: 7),
              Text(title,
                  style: GoogleFonts.manrope(
                      color: _Zal.ink, fontSize: 25, height: 1, fontWeight: FontWeight.w900, letterSpacing: -1)),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10, height: 1.3)),
            ],
          ),
        ),
        if (onAction != null && action != null)
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                HapticFeedback.selectionClick();
                onAction();
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 3),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(action,
                        style: GoogleFonts.inter(
                            color: accent, fontSize: 9, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_outward_rounded, color: accent, size: 12),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  НАВИГАЦИЯ
  // ═════════════════════════════════════════════════════════

  Future<void> _openSettings() async {
    HapticFeedback.mediumImpact();
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _SettingsSheet(
        backgroundName: _backgroundNames[
        _heroBackgrounds.indexOf(_heroBackground).clamp(0, 20).toInt()],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'theme':
        showHomeScreenStyleSelector(context);
        break;
      case 'background':
        await _chooseHeroBackground();
        break;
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
          initialImagePath: _avatarImagePath,
          level: 1 + (_statInt(stats, 'totalWorkouts') ~/ 3),
          streak: _statInt(stats, 'currentStreak'),
          totalWorkouts: _statInt(stats, 'totalWorkouts'),
          totalVolume: _statDouble(stats, 'totalVolume'),
        ),
      ),
    );
    if (!mounted || result == null) return;
    String? validAvatar = result.imagePath;
    if (validAvatar != null && validAvatar.isNotEmpty) {
      final file = File(validAvatar);
      if (!await file.exists() || await file.length() == 0) validAvatar = null;
    }
    setState(() {
      _profileName = result.name;
      _avatarImagePath = validAvatar;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', result.name);
    if (validAvatar == null) {
      await prefs.remove('avatar_image_path');
    } else {
      await prefs.setString('avatar_image_path', validAvatar);
    }
    HapticFeedback.lightImpact();
  }

  Future<void> _chooseHeroBackground() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _BackgroundPickerSheet(
        selected: _heroBackground,
        backgrounds: _heroBackgrounds,
        labels: _backgroundNames,
      ),
    );
    if (!mounted || selected == null || selected == _heroBackground) return;
    setState(() => _heroBackground = selected);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('hero_bg_image', selected);
    HapticFeedback.lightImpact();
  }

  void _openKnowledge() {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: context.read<WellnessProvider>()),
            ChangeNotifierProvider.value(value: context.read<NutritionProvider>()),
          ],
          child: const KnowledgeScreen(),
        ),
      ),
    );
  }

  void _openShoppingMode(NutritionProvider nutrition) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: nutrition,
          child: const ShoppingModeScreen(),
        ),
      ),
    );
  }

  void _openAddPantry(NutritionProvider nutrition) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: nutrition,
          child: const AddPantryScreen(),
        ),
      ),
    );
  }

  void _openWorkoutLog() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const WorkoutLogScreen(isDark: false),
      ),
    ),
  );

  void _openTargets() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const FitnessTargetsScreen(isDark: false),
      ),
    ),
  );

  void _openExerciseLibrary() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const ExerciseLibraryScreen(isDark: false),
      ),
    ),
  );

  void _openWellbeing() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const WellbeingScreen(isDark: false),
      ),
    ),
  );

  void _openProgress() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const ProgressScreen(isDark: false),
      ),
    ),
  );

  void _openProgramsHub() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<NutritionProvider>(),
        child: const ProgramsHubScreen(),
      ),
    ),
  );

  void _openPlanTracker() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<NutritionProvider>(),
        child: const PlanTrackerScreen(),
      ),
    ),
  );

  Future<void> _quickStartWorkout(FitnessProvider provider) async {
    HapticFeedback.mediumImpact();
    final searchController = TextEditingController();
    final selectedExercises = <Exercise>[];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final query = searchController.text.trim().toLowerCase();
            final filtered = provider.exercises
                .where((exercise) =>
            query.isEmpty || exercise.name.toLowerCase().contains(query))
                .toList();

            return Container(
              height: MediaQuery.sizeOf(sheetContext).height * 0.86,
              decoration: const BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 11, 18, 12),
                  child: Column(
                    children: [
                      Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                            color: _Zal.line, borderRadius: BorderRadius.circular(5)),
                      ),
                      const SizedBox(height: 17),
                      Row(
                        children: [
                          Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                              color: _Zal.limeDark.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.bolt_rounded, color: _Zal.limeDark, size: 23),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Быстрая тренировка',
                                    style: GoogleFonts.manrope(
                                        color: _Zal.ink, fontSize: 18, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text('Выбери упражнения для своей сессии',
                                    style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: _Zal.line)),
                            child: Text('${selectedExercises.length} выбрано',
                                style: GoogleFonts.inter(
                                    color: _Zal.limeDark, fontSize: 10, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: searchController,
                        onChanged: (_) => setSheetState(() {}),
                        style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Найти упражнение…',
                          hintStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: 12),
                          prefixIcon: const Icon(Icons.search_rounded, color: _Zal.muted, size: 20),
                          suffixIcon: searchController.text.isEmpty
                              ? null
                              : IconButton(
                            tooltip: 'Очистить поиск',
                            onPressed: () {
                              searchController.clear();
                              setSheetState(() {});
                              HapticFeedback.selectionClick();
                            },
                            icon: const Icon(Icons.close_rounded, color: _Zal.muted, size: 18),
                          ),
                          filled: true,
                          fillColor: _Zal.paper,
                          contentPadding: const EdgeInsets.symmetric(vertical: 13),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(color: _Zal.line)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(color: _Zal.limeDark, width: 1.3)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                          child: Text('Упражнения не найдены',
                              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12)),
                        )
                            : ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 105),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 7),
                          itemBuilder: (context, index) {
                            final exercise = filtered[index];
                            final isSelected =
                            selectedExercises.any((item) => item.id == exercise.id);
                            final muscleColor = exercise.muscleGroups.isNotEmpty
                                ? _muscleGroupColor(exercise.muscleGroups.first)
                                : _Zal.limeDark;
                            final imagePath = exercise.imageUrl;
                            return Material(
                              color: _Zal.paper,
                              borderRadius: BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setSheetState(() {
                                    if (isSelected) {
                                      selectedExercises
                                          .removeWhere((item) => item.id == exercise.id);
                                    } else {
                                      selectedExercises.add(exercise);
                                    }
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: isSelected
                                            ? _Zal.limeDark.withOpacity(0.6)
                                            : _Zal.line,
                                        width: isSelected ? 1.3 : 0.8),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: muscleColor.withOpacity(0.10),
                                          borderRadius: BorderRadius.circular(13),
                                        ),
                                        child: imagePath != null && imagePath.isNotEmpty
                                            ? _AppImage(
                                          path: imagePath,
                                          fit: BoxFit.cover,
                                          fallback: Center(
                                            child: Text(
                                                _exerciseEmoji(exercise.exerciseType),
                                                style: const TextStyle(fontSize: 21)),
                                          ),
                                        )
                                            : Center(
                                          child: Text(
                                              _exerciseEmoji(exercise.exerciseType),
                                              style: const TextStyle(fontSize: 21)),
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Text(exercise.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                                color: _Zal.ink,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: isSelected ? _Zal.limeDark : _Zal.track,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          isSelected ? Icons.check_rounded : Icons.add_rounded,
                                          color: isSelected ? _Zal.forest : _Zal.muted,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 9),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton(
                          onPressed: selectedExercises.isEmpty
                              ? null
                              : () {
                            final timestamp = DateTime.now().millisecondsSinceEpoch;
                            final quickDay = WorkoutDay(
                              id: 'quick_$timestamp',
                              programId: 'quick',
                              dayNumber: 1,
                              exercises: List.generate(selectedExercises.length, (index) {
                                final exercise = selectedExercises[index];
                                return WorkoutExercise(
                                  id: 'quick_ex_${timestamp}_$index',
                                  exerciseId: exercise.id,
                                  order: index,
                                  sets: [ExerciseSet(setNumber: 1, reps: 10, weight: 0)],
                                );
                              }),
                            );
                            Navigator.pop(sheetContext);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChangeNotifierProvider.value(
                                  value: provider,
                                  child: WorkoutExecutionScreen(day: quickDay, isDark: false),
                                ),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.limeDark,
                            disabledBackgroundColor: _Zal.track,
                            foregroundColor: _Zal.forest,
                            disabledForegroundColor: _Zal.muted,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.play_arrow_rounded, size: 20),
                              const SizedBox(width: 7),
                              Text(
                                selectedExercises.isEmpty
                                    ? 'Добавь упражнения'
                                    : 'НАЧАТЬ · ${selectedExercises.length}',
                                style: GoogleFonts.inter(
                                    fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 0.7),
                              ),
                            ],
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
      },
    );
    searchController.dispose();
  }
}

// ═════════════════════════════════════════════════════════
//  ФОТО-ЦИФЕРБЛАТ — кольцо прогресса вокруг круглого фото
// ═════════════════════════════════════════════════════════

class _GoalRingPainter extends CustomPainter {
  final double progress;
  final double? planProgress;
  final Color accent;

  const _GoalRingPainter({
    required this.progress,
    required this.planProgress,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = _Zal.track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    if (progress > 0.001) {
      final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = accent.withOpacity(.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    }

    final pp = planProgress;
    if (pp != null) {
      final angle = -math.pi / 2 + math.pi * 2 * pp.clamp(0.0, 1.0);
      final dir = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + dir * (radius - 4.5),
        center + dir * (radius + 4.5),
        Paint()
          ..color = _Zal.ink.withOpacity(.7)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GoalRingPainter old) =>
      old.progress != progress ||
          old.planProgress != planProgress ||
          old.accent != accent;
}

// ═════════════════════════════════════════════════════════
//  МАРШРУТ — старт → чекпоинты → финишный флаг
// ═════════════════════════════════════════════════════════

class _GoalRoutePainter extends CustomPainter {
  final double progress;
  final double? planProgress;
  final List<(double, bool)> milestones;
  final Color accent;
  final bool done;

  const _GoalRoutePainter({
    required this.progress,
    required this.planProgress,
    required this.milestones,
    required this.accent,
    required this.done,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const left = 2.0;
    final right = size.width - 11;
    final trackW = right - left;
    if (trackW <= 0) return;

    canvas.drawRRect(
      RRect.fromLTRBR(left, cy - 3, right, cy + 3, const Radius.circular(3)),
      Paint()..color = _Zal.track,
    );

    final fillW = trackW * progress.clamp(0.0, 1.0);
    if (fillW > 0.5) {
      canvas.drawRRect(
        RRect.fromLTRBR(left, cy - 3, left + fillW, cy + 3, const Radius.circular(3)),
        Paint()
          ..shader = LinearGradient(
              colors: [accent.withOpacity(.65), accent])
              .createShader(Rect.fromLTWH(left, cy - 3, fillW, 6)),
      );
    }

    for (final (pos, reached) in milestones) {
      final x = left + trackW * pos;
      if (reached) {
        canvas.drawCircle(Offset(x, cy), 2.6, Paint()..color = _Zal.limeDark);
      } else {
        canvas.drawCircle(Offset(x, cy), 2.4, Paint()..color = _Zal.paper);
        canvas.drawCircle(
          Offset(x, cy),
          2.4,
          Paint()
            ..color = _Zal.muted
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1,
        );
      }
    }

    final pp = planProgress;
    if (pp != null) {
      final x = left + trackW * pp.clamp(0.0, 1.0);
      canvas.drawRRect(
        RRect.fromLTRBR(x - 1, cy - 7, x + 1, cy + 7, const Radius.circular(1)),
        Paint()..color = _Zal.ink.withOpacity(.75),
      );
    }

    if (progress > 0.005) {
      final x = left + fillW;
      canvas.drawCircle(Offset(x, cy), 6.5, Paint()..color = accent.withOpacity(.25));
      canvas.drawCircle(Offset(x, cy), 4, Paint()..color = accent);
      canvas.drawCircle(Offset(x, cy), 1.7, Paint()..color = Colors.white);
    }

    final flagColor = done ? _Zal.sage : _Zal.gold;
    final poleX = size.width - 4;
    canvas.drawLine(
      Offset(poleX, cy - 7),
      Offset(poleX, cy + 6),
      Paint()
        ..color = flagColor.withOpacity(.9)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
    final pennant = Path()
      ..moveTo(poleX, cy - 7)
      ..lineTo(poleX - 7, cy - 4.2)
      ..lineTo(poleX, cy - 1.4)
      ..close();
    canvas.drawPath(pennant, Paint()..color = flagColor);
  }

  @override
  bool shouldRepaint(covariant _GoalRoutePainter old) =>
      old.progress != progress ||
          old.planProgress != planProgress ||
          old.milestones != milestones ||
          old.accent != accent ||
          old.done != done;
}

// ═════════════════════════════════════════════════════════
//  ФОКУС-ПАРА — изолированный стейт (БЕЛЫЙ ОВЕРЛЕЙ УБРАН)
// ═════════════════════════════════════════════════════════

const double _pairH = 238;
const double _heroGap = 10;
const double _heroIdleMinW = 104;

class _TodayPair extends StatefulWidget {
  final FitnessProvider fitness;
  final NutritionProvider nutrition;
  final VoidCallback onOpenWellbeing;
  final VoidCallback onOpenPlanTracker;
  final VoidCallback onOpenProgramsHub;
  final VoidCallback onQuickStartWorkout;

  const _TodayPair({
    required this.fitness,
    required this.nutrition,
    required this.onOpenWellbeing,
    required this.onOpenPlanTracker,
    required this.onOpenProgramsHub,
    required this.onQuickStartWorkout,
  });

  @override
  State<_TodayPair> createState() => _TodayPairState();
}

class _TodayPairState extends State<_TodayPair> {
  int _focus = 0;

  @override
  void initState() {
    super.initState();
    _focus = widget.fitness.activeSession != null ? 0 : 1;
  }

  void _set(int v) {
    if (_focus == v) return;
    HapticFeedback.selectionClick();
    setState(() => _focus = v);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, cons) {
        final w = cons.maxWidth;
        final span = w - _heroGap;
        final idleW = math.max(_heroIdleMinW, span * 0.30);
        final mainW = span - idleW;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _card(
              index: 0,
              width: _focus == 0 ? mainW : idleW,
              accent: _Zal.limeDark,
              icon: Icons.play_circle_fill_rounded,
              onTap: () {
                if (_focus == 0) {
                  _onWorkoutTap();
                } else {
                  _set(0);
                }
              },
              main: _workoutMain(),
              idle: _workoutIdle(),
            ),
            const SizedBox(width: _heroGap),
            _card(
              index: 1,
              width: _focus == 1 ? mainW : idleW,
              accent: _Zal.rose,
              icon: Icons.restaurant_rounded,
              onTap: () {
                if (_focus == 1) {
                  _onNutritionTap();
                } else {
                  _set(1);
                }
              },
              main: _nutritionMain(),
              idle: _nutritionIdle(),
            ),
          ],
        );
      },
    );
  }

  Widget _card({
    required int index,
    required double width,
    required Color accent,
    required IconData icon,
    required VoidCallback onTap,
    required Widget main,
    required Widget idle,
  }) {
    final active = _focus == index;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeInOutCubic,
      width: width,
      height: _pairH,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(38),
        color: _Zal.paper,
        border: Border.all(
          color: active ? accent.withOpacity(.55) : accent.withOpacity(.24),
          width: active ? 1.6 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(active ? .18 : .06),
            blurRadius: active ? 22 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(38),
        child: InkWell(
          borderRadius: BorderRadius.circular(38),
          onTap: onTap,
          child: Stack(
            children: [
              Positioned.fill(child: _pairBackground(active: active, index: index)),
              Padding(
                padding: EdgeInsets.fromLTRB(active ? 14 : 8, 12, active ? 14 : 8, 12),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: .94, end: 1).animate(anim),
                      child: child,
                    ),
                  ),
                  child: SizedBox(
                    key: ValueKey('pair$index-$active'),
                    width: double.infinity,
                    height: double.infinity,
                    child: active ? main : idle,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // БЕЗ белого оверлея — картинка видна полностью
  Widget _pairBackground({required bool active, required int index}) {
    String? imagePath;
    if (index == 0) {
      final session = widget.fitness.activeSession;
      if (session != null) {
        try {
          final program =
          widget.fitness.programs.firstWhere((p) => p.id == session.programId);
          imagePath = program.backgroundImage;
        } catch (_) {}
      }
    } else {
      imagePath = widget.nutrition.activeProgram?.backgroundImage;
    }

    if (imagePath != null && imagePath.isNotEmpty) {
      return Stack(
        children: [
          _AppImage(
            path: imagePath,
            fit: BoxFit.cover,
            fallback: const ColoredBox(color: _Zal.sageSoft),
          ),
          // Лёгкий градиент для читаемости текста, но картинка видна
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black.withOpacity(active ? 0.28 : 0.18),
                    Colors.black.withOpacity(active ? 0.42 : 0.30),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Zal.sageSoft, _Zal.paper],
        ),
      ),
    );
  }

  Widget _workoutIdle() {
    final session = widget.fitness.activeSession;
    final progress = session == null ? 0.0 : _safeProgress(session.progressPercent);
    final dayText = session != null ? 'Д${session.currentDayIndex + 1}' : '—';
    return _idleShell(
      _Zal.limeDark,
      Icons.play_circle_fill_rounded,
      session != null
          ? Text('${(progress * 100).round()}',
          style: GoogleFonts.manrope(
              fontSize: 22, fontWeight: FontWeight.w900, color: _Zal.ink, height: 1))
          : Text(dayText,
          style: GoogleFonts.manrope(
              fontSize: 22, fontWeight: FontWeight.w900, color: _Zal.ink, height: 1)),
      'ТРЕНИР.',
    );
  }

  Widget _nutritionIdle() {
    final summary = widget.nutrition.getSummaryForDate(DateTime.now());
    return _idleShell(
      _Zal.rose,
      Icons.restaurant_rounded,
      Text('${summary.calories.round()}',
          style: GoogleFonts.manrope(
              fontSize: 22, fontWeight: FontWeight.w900, color: _Zal.ink, height: 1)),
      'ККАЛ',
    );
  }

  Widget _idleShell(Color accent, IconData icon, Widget value, String label) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: accent.withOpacity(.14),
            shape: BoxShape.circle,
            border: Border.all(color: accent.withOpacity(.35)),
          ),
          child: Icon(icon, size: 17, color: accent),
        ),
        const SizedBox(height: 10),
        value,
        const SizedBox(height: 4),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontSize: 7.5, fontWeight: FontWeight.w900, letterSpacing: 1, color: accent)),
      ],
    );
  }

  Widget _workoutMain() {
    final fitness = widget.fitness;
    final session = fitness.activeSession;
    final wellbeing = fitness.getTodayWellbeing();

    WorkoutProgram? activeProgram;
    if (session != null) {
      try {
        activeProgram = fitness.programs.firstWhere((p) => p.id == session.programId);
      } catch (_) {}
    }

    late final String eyebrow;
    late final String title;
    late final String description;
    late final String buttonLabel;
    late final IconData icon;
    late final double progress;
    late final VoidCallback onTap;

    if (session != null) {
      eyebrow = 'ПРОДОЛЖИТЬ ПУТЬ';
      title = activeProgram?.name ?? 'Активная тренировка';
      description =
      'День ${session.currentDayIndex + 1} · ${(session.progressPercent * 100).round()}% выполнено';
      buttonLabel = 'Продолжить';
      icon = Icons.play_arrow_rounded;
      progress = _safeProgress(session.progressPercent);
      onTap = () {
        HapticFeedback.lightImpact();
        if (activeProgram == null) {
          widget.onQuickStartWorkout();
          return;
        }
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChangeNotifierProvider.value(
              value: fitness,
              child: ActiveProgramScreen(program: activeProgram!, isDark: false),
            ),
          ),
        );
      };
    } else if (wellbeing == null) {
      eyebrow = 'ПЕРЕД СТАРТОМ';
      title = 'Как ты сегодня?';
      description = 'Отметь самочувствие — подберём нагрузку';
      buttonLabel = 'Отметить';
      icon = Icons.spa_rounded;
      progress = 0.0;
      onTap = widget.onOpenWellbeing;
    } else {
      eyebrow = 'ВРЕМЯ ДЛЯ СЕБЯ';
      title = 'Сделай сегодня сильнее';
      description = 'Собери короткую тренировку';
      buttonLabel = 'Начать';
      icon = Icons.bolt_rounded;
      progress = 0.0;
      onTap = widget.onQuickStartWorkout;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: _Zal.limeDark.withOpacity(.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 15, color: _Zal.limeDark),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(eyebrow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.1, color: _Zal.limeDark)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
                fontSize: 16, fontWeight: FontWeight.w800, color: _Zal.ink, letterSpacing: -.4)),
        const SizedBox(height: 3),
        Text(description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 11, color: _Zal.muted)),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(buttonLabel,
                      style: GoogleFonts.inter(
                          fontSize: 12, fontWeight: FontWeight.w800, color: _Zal.ink)),
                  const SizedBox(height: 4),
                  Text(session != null ? 'День ${session.currentDayIndex + 1}' : 'Готов?',
                      style: GoogleFonts.inter(
                          fontSize: 9.5, color: _Zal.muted)),
                ],
              ),
            ),
            SizedBox(
              width: 52,
              height: 52,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 720),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => CircularProgressIndicator(
                        value: v,
                        strokeWidth: 3,
                        strokeCap: StrokeCap.round,
                        backgroundColor: _Zal.track,
                        valueColor: const AlwaysStoppedAnimation(_Zal.limeDark),
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(color: _Zal.limeDark, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded, color: _Zal.forest, size: 22),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _nutritionMain() {
    final nutrition = widget.nutrition;
    final today = DateTime.now();
    final summary = nutrition.getSummaryForDate(today);
    final goals = nutrition.getGoalsForDate(today);
    final kcalGoal = goals.calories.toDouble();
    final kcal = summary.calories.toDouble();
    final kcalProgress = kcalGoal <= 0 ? 0.0 : _safeProgress(kcal / kcalGoal);
    final program = nutrition.activeProgram;
    final remaining = (kcalGoal - kcal).round().clamp(0, 999999);
    final over = kcal > kcalGoal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: _Zal.rose.withOpacity(.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.restaurant_rounded, size: 15, color: _Zal.rose),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text('ПИТАНИЕ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.1, color: _Zal.rose)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(program?.name ?? 'Твой план',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
                fontSize: 16, fontWeight: FontWeight.w800, color: _Zal.ink, letterSpacing: -.4)),
        const SizedBox(height: 3),
        Text(
            over
                ? 'Перебор на ${(kcal - kcalGoal).round()} ккал'
                : 'Осталось $remaining ккал',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontSize: 11, color: over ? _Zal.rose : _Zal.muted)),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${kcal.round()}',
                      style: GoogleFonts.manrope(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: _Zal.ink,
                          height: 1,
                          letterSpacing: -.8)),
                  const SizedBox(height: 2),
                  Text('из ${kcalGoal.round()} ккал',
                      style: GoogleFonts.inter(
                          fontSize: 9.5, color: _Zal.muted)),
                ],
              ),
            ),
            SizedBox(
              width: 52,
              height: 52,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: kcalProgress),
                      duration: const Duration(milliseconds: 720),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => CircularProgressIndicator(
                        value: v,
                        strokeWidth: 3,
                        strokeCap: StrokeCap.round,
                        backgroundColor: _Zal.track,
                        valueColor: AlwaysStoppedAnimation(over ? _Zal.peach : _Zal.rose),
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: over ? _Zal.peach : _Zal.rose, shape: BoxShape.circle),
                    child: Icon(over ? Icons.warning_rounded : Icons.arrow_forward_rounded,
                        color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _onWorkoutTap() {
    final fitness = widget.fitness;
    final session = fitness.activeSession;
    if (session == null) {
      widget.onOpenWellbeing();
      return;
    }
    WorkoutProgram? activeProgram;
    try {
      activeProgram = fitness.programs.firstWhere((p) => p.id == session.programId);
    } catch (_) {}
    if (activeProgram == null) {
      widget.onQuickStartWorkout();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: fitness,
          child: ActiveProgramScreen(program: activeProgram!, isDark: false),
        ),
      ),
    );
  }

  void _onNutritionTap() {
    final hasProgram = widget.nutrition.activeProgram != null;
    if (hasProgram) {
      widget.onOpenPlanTracker();
    } else {
      widget.onOpenProgramsHub();
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════
//  MUSCLE DONUT
// ═══════════════════════════════════════════════════════════════════════

enum _RadialMetric { volume, sets, exerciseEntries }

List<double> _muscleSliceSweeps(List<double> values) {
  const count = 8;
  const minSweep = .17;
  const total = math.pi * 2;
  final safe = List<double>.generate(
    count,
        (i) => i < values.length && values[i].isFinite
        ? math.max(0.0, values[i]).toDouble()
        : 0.0,
  );
  final sum = safe.fold<double>(0, (a, b) => a + b);
  if (sum <= 0) return List<double>.filled(count, total / count);
  final distributable = total - minSweep * count;
  return safe.map((value) => minSweep + (value / sum) * distributable).toList();
}

class _BodyReportCard extends StatefulWidget {
  final List<_WeekDay> week;
  final List<double> muscleVolumes;
  final List<double> muscleSets;
  final List<double> muscleExerciseEntries;
  final double totalVolumeWeek;
  final int activeDaysWeek;
  final VoidCallback onTapProgress;

  const _BodyReportCard({
    required this.week,
    required this.muscleVolumes,
    required this.muscleSets,
    required this.muscleExerciseEntries,
    required this.totalVolumeWeek,
    required this.activeDaysWeek,
    required this.onTapProgress,
  });

  @override
  State<_BodyReportCard> createState() => _BodyReportCardState();
}

class _BodyReportCardState extends State<_BodyReportCard> {
  int _selectedIndex = 0;
  _RadialMetric _metric = _RadialMetric.volume;

  List<double> get _activeValues {
    switch (_metric) {
      case _RadialMetric.volume:
        return widget.muscleVolumes;
      case _RadialMetric.sets:
        return widget.muscleSets;
      case _RadialMetric.exerciseEntries:
        return widget.muscleExerciseEntries;
    }
  }

  void _selectFromPosition(Offset position, Size size) {
    final sweeps = _muscleSliceSweeps(_activeValues);
    var labelStart = -math.pi / 2 - sweeps.first / 2;
    final centers = <double>[];
    for (final sweep in sweeps) {
      centers.add(labelStart + sweep / 2);
      labelStart += sweep;
    }

    final labelTops = List<double>.filled(sweeps.length, 0);
    for (final isRight in [false, true]) {
      final indices = List<int>.generate(sweeps.length, (i) => i)
          .where((i) => (math.cos(centers[i]) >= 0) == isRight)
          .toList()
        ..sort((a, b) => math.sin(centers[a]).compareTo(math.sin(centers[b])));
      for (var slot = 0; slot < indices.length; slot++) {
        const top = 31.0;
        final bottom = size.height - 60.0;
        final y = indices.length <= 1
            ? (top + bottom) / 2
            : top + (bottom - top) * slot / (indices.length - 1);
        labelTops[indices[slot]] = y;
      }
    }

    const labelWidth = 92.0;
    const labelHeight = 34.0;
    for (var i = 0; i < labelTops.length; i++) {
      final right = math.cos(centers[i]) >= 0;
      final left = right ? size.width - labelWidth - 2 : 2.0;
      final capsuleRect = Rect.fromLTWH(
          left - 5, labelTops[i] - 5, labelWidth + 10, labelHeight + 10);
      if (capsuleRect.contains(position)) {
        if (_selectedIndex != i) {
          HapticFeedback.selectionClick();
          setState(() => _selectedIndex = i);
        }
        return;
      }
    }

    final center = Offset(size.width / 2, size.height / 2);
    final delta = position - center;
    final radius = _MuscleDonutPainter.ringRadiusFor(size);
    const ringWidth = _MuscleDonutPainter.ringWidth;
    if (delta.distance < radius - ringWidth * .72 ||
        delta.distance > radius + ringWidth * .72) {
      return;
    }

    final angle = math.atan2(delta.dy, delta.dx);
    const fullCircle = math.pi * 2;
    var start = -math.pi / 2 - sweeps.first / 2;
    var bestIndex = 0;
    var bestDistance = double.infinity;
    for (var i = 0; i < sweeps.length; i++) {
      final middle = start + sweeps[i] / 2;
      final difference = (angle - middle).abs();
      final circularDistance = math.min(difference, fullCircle - difference);
      if (circularDistance < bestDistance) {
        bestDistance = circularDistance;
        bestIndex = i;
      }
      start += sweeps[i];
    }
    if (_selectedIndex != bestIndex) {
      HapticFeedback.selectionClick();
      setState(() => _selectedIndex = bestIndex);
    }
  }

  Widget _metricSwitch(String label, _RadialMetric metric) {
    final selected = _metric == metric;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _metric = metric);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _Zal.limeDark.withOpacity(.13) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selected ? _Zal.limeDark.withOpacity(.45) : Colors.transparent),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: GoogleFonts.inter(
                  color: selected ? _Zal.limeDark : _Zal.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .35)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final values = _activeValues;
    final selected = _macroMuscles[_selectedIndex];
    final selectedVolume = widget.muscleVolumes[_selectedIndex];
    final selectedSets = widget.muscleSets[_selectedIndex];
    final selectedExercises = widget.muscleExerciseEntries[_selectedIndex];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Text('8 МЫШЕЧНЫХ ГРУПП',
                    style: GoogleFonts.inter(
                        color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.05)),
                const Spacer(),
                Text('ПО ВСЕМУ ЖУРНАЛУ',
                    style: GoogleFonts.inter(
                        color: _Zal.muted.withOpacity(.75),
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .55)),
              ],
            ),
          ),
          const SizedBox(height: 11),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _Zal.line),
            ),
            child: Row(
              children: [
                _metricSwitch('ОБЪЁМ', _RadialMetric.volume),
                _metricSwitch('ПОДХОДЫ', _RadialMetric.sets),
                _metricSwitch('УПРАЖНЕНИЯ', _RadialMetric.exerciseEntries),
              ],
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            height: 356,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) => _selectFromPosition(details.localPosition, size),
                  child: CustomPaint(
                    size: size,
                    painter: _MuscleDonutPainter(
                      values: values,
                      selectedIndex: _selectedIndex,
                      metric: _metric,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 2),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Container(
              key: ValueKey('$_selectedIndex-$_metric'),
              padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _Zal.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(selected.name.toUpperCase(),
                            style: GoogleFonts.manrope(
                                color: _Zal.ink, fontSize: 14, fontWeight: FontWeight.w900, letterSpacing: .4)),
                      ),
                      Text(values[_selectedIndex] > 0 ? 'ЕСТЬ НАГРУЗКА' : 'БЕЗ НАГРУЗКИ',
                          style: GoogleFonts.inter(
                              color: values[_selectedIndex] > 0 ? _Zal.limeDark : _Zal.muted,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .55)),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(child: _prismValue('ОБЪЁМ', _formatVolume(selectedVolume))),
                      Expanded(child: _prismValue('ПОДХОДЫ', selectedSets.round().toString())),
                      Expanded(child: _prismValue('УПРАЖНЕНИЯ', selectedExercises.round().toString())),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _weekMiniStat('ОБЪЁМ НЕДЕЛИ', _formatVolume(widget.totalVolumeWeek), _Zal.limeDark)),
              const SizedBox(width: 7),
              Expanded(child: _weekMiniStat('АКТИВНЫХ ДНЕЙ', '${widget.activeDaysWeek}/7', _Zal.sage)),
              const SizedBox(width: 7),
              Expanded(
                child: _weekMiniStat(
                  'ЛУЧШИЙ ДЕНЬ',
                  widget.week.isEmpty
                      ? '—'
                      : '${widget.week.map((day) => day.volume.round()).fold<int>(0, (a, b) => a > b ? a : b)} кг',
                  _Zal.peach,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Align(
            alignment: Alignment.center,
            child: TextButton.icon(
              onPressed: widget.onTapProgress,
              icon: const Icon(Icons.insights_rounded, size: 16),
              label: const Text('ПОДРОБНАЯ СТАТИСТИКА'),
              style: TextButton.styleFrom(
                foregroundColor: _Zal.limeDark,
                textStyle: GoogleFonts.inter(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: .8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _prismValue(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.inter(
                color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .4)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              style: GoogleFonts.manrope(
                  color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w900)),
        ),
      ],
    );
  }

  Widget _weekMiniStat(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 11, 8, 10),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Zal.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .4)),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: GoogleFonts.manrope(
                    color: accent, fontSize: 14, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

class _MuscleDonutPainter extends CustomPainter {
  final List<double> values;
  final int selectedIndex;
  final _RadialMetric metric;

  const _MuscleDonutPainter({
    required this.values,
    required this.selectedIndex,
    required this.metric,
  });

  static const List<Color> _colors = [
    Color(0xFF9BC95C),
    Color(0xFF82DDB4),
    Color(0xFFFFB17A),
    Color(0xFF8EB8FF),
    Color(0xFFD99BE8),
    Color(0xFFFF8F9B),
    Color(0xFFB8A5FF),
    Color(0xFF79C9D0),
  ];

  static const double ringWidth = 43;
  static const double gap = .035;

  static double ringRadiusFor(Size size) {
    return math.min(68.0, math.max(52.0, (size.width - 232) / 2));
  }

  double _safeValue(int index) {
    if (index >= values.length || !values[index].isFinite) return 0;
    return math.max(0, values[index]).toDouble();
  }

  String _valueLabel(int index) {
    final value = _safeValue(index);
    return metric == _RadialMetric.volume ? _formatVolume(value) : value.round().toString();
  }

  void _drawLeaderAndLabel(
      Canvas canvas,
      Size size, {
        required Offset center,
        required double radius,
        required double angle,
        required int index,
        required double labelTop,
      }) {
    final color = _colors[index % _colors.length];
    final right = math.cos(angle) >= 0;
    final direction = Offset(math.cos(angle), math.sin(angle));
    final selected = index == selectedIndex;

    const labelWidth = 92.0;
    const labelHeight = 34.0;
    final labelX = right ? size.width - labelWidth - 2 : 2.0;
    final labelRect = Rect.fromLTWH(labelX, labelTop, labelWidth, labelHeight);
    final labelCenterY = labelRect.center.dy;
    final labelEdgeX = right ? labelRect.left : labelRect.right;

    final anchor = center + direction * (radius + ringWidth / 2 - 1);
    final outside = center + direction * (radius + ringWidth / 2 + 9);
    final end = Offset(labelEdgeX, labelCenterY);
    final side = right ? 1.0 : -1.0;
    final control1 = outside + direction * 13;
    final control2 = Offset(end.dx - side * 17, end.dy);

    final leader = Path()
      ..moveTo(anchor.dx, anchor.dy)
      ..lineTo(outside.dx, outside.dy)
      ..cubicTo(control1.dx, control1.dy, control2.dx, control2.dy, end.dx, end.dy);

    canvas.drawPath(
      leader,
      Paint()
        ..color = color.withOpacity(selected ? 1 : .82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 3.2 : 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );

    canvas.drawCircle(anchor, selected ? 5.2 : 3.5, Paint()..color = color);
    canvas.drawCircle(
      anchor,
      selected ? 9.0 : 6.0,
      Paint()
        ..color = color.withOpacity(selected ? .34 : .18)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.2 : 1.4,
    );
    canvas.drawCircle(end, selected ? 3.2 : 2.2, Paint()..color = color);

    final capsule = RRect.fromRectAndRadius(labelRect, const Radius.circular(17));
    canvas.drawRRect(capsule, Paint()..color = _Zal.paper);

    if (selected) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(labelRect.inflate(3), const Radius.circular(20)),
        Paint()
          ..color = color.withOpacity(.14)
          ..style = PaintingStyle.fill,
      );
    }

    canvas.drawRRect(
      capsule,
      Paint()
        ..color = color.withOpacity(selected ? 1 : .7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.2 : 1.25
        ..isAntiAlias = true,
    );

    final namePainter = TextPainter(
      text: TextSpan(
        text: _macroMuscles[index].name.toUpperCase(),
        style: TextStyle(
          color: _Zal.ink,
          fontSize: selected ? 12.2 : 11.2,
          fontWeight: FontWeight.w900,
          letterSpacing: .15,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: labelWidth - 12);

    final valuePainter = TextPainter(
      text: TextSpan(
        text: _valueLabel(index),
        style: TextStyle(
          color: color,
          fontSize: selected ? 10.2 : 9.5,
          fontWeight: FontWeight.w900,
          letterSpacing: .08,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: labelWidth - 12);

    namePainter.paint(
        canvas, Offset(labelRect.center.dx - namePainter.width / 2, labelTop + 3));
    valuePainter.paint(
        canvas, Offset(labelRect.center.dx - valuePainter.width / 2, labelTop + 18));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = ringRadiusFor(size);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweeps = _muscleSliceSweeps(values);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = _Zal.track
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth + 2
        ..isAntiAlias = true,
    );

    var start = -math.pi / 2 - sweeps.first / 2;
    final centers = <double>[];
    for (final sweep in sweeps) {
      centers.add(start + sweep / 2);
      start += sweep;
    }

    final labelTops = List<double>.filled(sweeps.length, 0);
    for (final isRight in [false, true]) {
      final indices = List<int>.generate(sweeps.length, (i) => i)
          .where((i) => (math.cos(centers[i]) >= 0) == isRight)
          .toList()
        ..sort((a, b) => math.sin(centers[a]).compareTo(math.sin(centers[b])));
      for (var slot = 0; slot < indices.length; slot++) {
        const top = 31.0;
        final bottom = size.height - 60.0;
        final y = indices.length <= 1
            ? (top + bottom) / 2
            : top + (bottom - top) * slot / (indices.length - 1);
        labelTops[indices[slot]] = y;
      }
    }

    final drawOrder = <int>[
      for (var i = 0; i < sweeps.length; i++)
        if (i != selectedIndex) i,
      if (selectedIndex >= 0 && selectedIndex < sweeps.length) selectedIndex,
    ];

    for (final i in drawOrder) {
      var segmentStart = -math.pi / 2 - sweeps.first / 2;
      for (var j = 0; j < i; j++) {
        segmentStart += sweeps[j];
      }
      final sweep = sweeps[i];
      final selected = i == selectedIndex;
      final color = _colors[i % _colors.length];
      final arcStart = segmentStart + gap / 2;
      final arcSweep = math.max(.003, sweep - gap).toDouble();

      if (selected) {
        canvas.drawArc(
          rect,
          arcStart,
          arcSweep,
          false,
          Paint()
            ..color = color.withOpacity(.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = ringWidth + 20
            ..strokeCap = StrokeCap.butt
            ..isAntiAlias = true,
        );
      }

      canvas.drawArc(
        rect,
        arcStart,
        arcSweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = selected ? ringWidth + 12 : ringWidth
          ..strokeCap = StrokeCap.butt
          ..isAntiAlias = true,
      );

      if (selected) {
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius - ringWidth * .31),
          arcStart,
          arcSweep,
          false,
          Paint()
            ..color = _Zal.ink.withOpacity(.85)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.butt
            ..isAntiAlias = true,
        );
      }
    }

    for (var i = 0; i < sweeps.length; i++) {
      _drawLeaderAndLabel(
        canvas,
        size,
        center: center,
        radius: radius,
        angle: centers[i],
        index: i,
        labelTop: labelTops[i],
      );
    }

    final total =
    List<double>.generate(8, _safeValue).fold<double>(0, (sum, value) => sum + value);
    final centerCaption = switch (metric) {
      _RadialMetric.volume => 'ОБЩИЙ ОБЪЁМ',
      _RadialMetric.sets => 'ВСЕГО ПОДХОДОВ',
      _RadialMetric.exerciseEntries => 'УПРАЖНЕНИЙ',
    };
    final centerValue =
    metric == _RadialMetric.volume ? _formatVolume(total) : total.round().toString();

    final captionPainter = TextPainter(
      text: TextSpan(
        text: centerCaption,
        style: const TextStyle(
            color: _Zal.muted, fontSize: 8.0, fontWeight: FontWeight.w900, letterSpacing: .65),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 1,
    )..layout(maxWidth: radius * 1.12);

    final totalPainter = TextPainter(
      text: TextSpan(
        text: centerValue,
        style: const TextStyle(
            color: _Zal.ink, fontSize: 20, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: radius * 1.2);

    captionPainter.paint(
        canvas, Offset(center.dx - captionPainter.width / 2, center.dy - 15));
    totalPainter.paint(canvas, Offset(center.dx - totalPainter.width / 2, center.dy + 1));
  }

  @override
  bool shouldRepaint(covariant _MuscleDonutPainter oldDelegate) =>
      oldDelegate.values != values ||
          oldDelegate.selectedIndex != selectedIndex ||
          oldDelegate.metric != metric;
}

// ═════════════════════════════════════════════════════════
//  ВСПОМОГАТЕЛЬНЫЕ КЛАССЫ
// ═════════════════════════════════════════════════════════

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
      return Image.asset(source, fit: fit, errorBuilder: (_, __, ___) => placeholder);
    }
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }
    return Image.file(File(source), fit: fit, errorBuilder: (_, __, ___) => placeholder);
  }
}

class _AchievementData {
  final String emoji;
  final String title;
  final String description;
  final Color color;
  const _AchievementData(this.emoji, this.title, this.description, this.color);
}

class _RecordData {
  final String emoji;
  final String value;
  final String label;
  const _RecordData(this.emoji, this.value, this.label);
}

class _NextPendingBadge {
  final String emoji;
  final String title;
  final double progress;
  const _NextPendingBadge(this.emoji, this.title, this.progress);
}

class _HomeQuickAction {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  const _HomeQuickAction(this.icon, this.title, this.subtitle, this.color, this.onTap);
}

class _ConfettiParticle {
  final double x, y, drift, speed, rotation, spin, width, height;
  final Color color;

  const _ConfettiParticle({
    required this.x,
    required this.y,
    required this.drift,
    required this.speed,
    required this.rotation,
    required this.spin,
    required this.width,
    required this.height,
    required this.color,
  });
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_ConfettiParticle> particles;

  const _ConfettiPainter(this.progress, this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      final t = (progress * particle.speed).clamp(0.0, 1.15).toDouble();
      final x = particle.x * size.width +
          particle.drift * t +
          math.sin(t * 8 + particle.rotation) * 13;
      final y = particle.y * size.height + t * size.height * 1.12;
      if (y < -30 || y > size.height + 30) continue;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(particle.rotation + particle.spin * t);
      final paint = Paint()
        ..color = particle.color
            .withOpacity((1 - (progress * 0.75)).clamp(0.0, 1.0).toDouble());
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero, width: particle.width, height: particle.height),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _SettingsSheet extends StatelessWidget {
  final String backgroundName;
  const _SettingsSheet({required this.backgroundName});

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      heightFactor: 0.42,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 18),
          Text('Настроить Zal Life',
              style: GoogleFonts.manrope(
                  color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text('Внешний вид экрана',
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
          const SizedBox(height: 20),
          _SettingsAction(
            icon: Icons.light_mode_rounded,
            title: 'Светлая тема',
            subtitle: 'Переключить на Air & Paper',
            onTap: () => Navigator.pop(context, 'theme'),
          ),
          const SizedBox(height: 9),
          _SettingsAction(
            icon: Icons.landscape_rounded,
            title: 'Фон главного экрана',
            subtitle: backgroundName,
            onTap: () => Navigator.pop(context, 'background'),
          ),
        ],
      ),
    );
  }
}

class _BackgroundPickerSheet extends StatelessWidget {
  final String selected;
  final List<String> backgrounds;
  final List<String> labels;

  const _BackgroundPickerSheet({
    required this.selected,
    required this.backgrounds,
    required this.labels,
  });

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      heightFactor: 0.84,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 16),
          Text('Фон главного экрана',
              style: GoogleFonts.manrope(
                  color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('${backgrounds.length} природных сюжетов',
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10.5)),
          const SizedBox(height: 15),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 18),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 9,
                crossAxisSpacing: 9,
                childAspectRatio: 0.9,
              ),
              itemCount: backgrounds.length,
              itemBuilder: (context, index) {
                final path = backgrounds[index];
                final isSelected = path == selected;
                return InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(context, path);
                  },
                  borderRadius: BorderRadius.circular(15),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _AppImage(
                            path: path,
                            fit: BoxFit.cover,
                            fallback: const ColoredBox(color: _Zal.sageSoft)),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Color(0xB9000000)],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          right: 6,
                          bottom: 8,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(labels[index],
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800)),
                              ),
                              if (isSelected)
                                const Icon(Icons.check_circle_rounded,
                                    color: _Zal.limeDark, size: 15),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(color: _Zal.limeDark, width: 3),
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetFrame extends StatelessWidget {
  final Widget child;
  final double heightFactor;

  const _SheetFrame({required this.child, required this.heightFactor});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * heightFactor,
      decoration: const BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 10, 19, 10),
          child: child,
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 38,
      height: 4,
      decoration:
      BoxDecoration(color: _Zal.line, borderRadius: BorderRadius.circular(5)),
    ),
  );
}

class _SettingsAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Zal.paper,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                    color: _Zal.sageSoft, borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: _Zal.sage, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.inter(
                            color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

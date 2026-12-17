// home_screen.dart
// ZAL LIFE — HOME / PERFORMANCE EDITORIAL REDESIGN
//
// СТРУКТУРА:
//   · Hero — editorial фото, крупные показатели дня
//   · Quick actions — покупки и кладовая
//   · Фокус-пара — Тренировка ⇄ Питание (сохранена по смыслу)
//   · 01 · Мои цели — прогресс-линии без тяжёлых карточек
//   · 02 · Анализ тела — неделя + анатомическая карта мышц
//   · 03 · Трофеи — горизонтальная витрина
//   · 04 · Забота · SeasonVine
//   · 05 · Док действий — пилюли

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
  if (key.contains('bodyweight') && key.contains('reps')) {
    return 'Свой вес';
  }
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
  if (key.contains('back') || key.contains('lat')) {
    return const Color(0xFF6E9FE8);
  }
  if (key.contains('quad') || key.contains('glute')) {
    return const Color(0xFF9B83D8);
  }
  if (key.contains('shoulder') || key.contains('delt')) {
    return const Color(0xFFE5A45F);
  }
  if (key.contains('bicep') || key.contains('tricep')) {
    return const Color(0xFFDB83B5);
  }
  if (key.contains('ab') || key.contains('oblique')) {
    return const Color(0xFF62B9A0);
  }
  return _Zal.limeDark;
}

// ═════════════════════════════════════════════════════════
//  МАКРОГРУППЫ — 8 осей радара, покрывают все силовые группы
// ═════════════════════════════════════════════════════════
class _MacroMuscle {
  final String name;
  final String shortName;
  final List<String> keys;
  const _MacroMuscle(this.name, this.shortName, this.keys);
}

const List<_MacroMuscle> _macroMuscles = [
  _MacroMuscle('Грудь', 'ГРУДЬ', ['chest']),
  _MacroMuscle(
    'Спина',
    'СПИНА',
    ['back', 'lats', 'traps', 'lowerback'],
  ),
  _MacroMuscle('Плечи', 'ПЛЕЧИ', ['shoulders']),
  _MacroMuscle(
    'Руки',
    'РУКИ',
    ['biceps', 'triceps', 'forearms'],
  ),
  _MacroMuscle('Пресс', 'ПРЕСС', ['abs', 'obliques']),
  _MacroMuscle('Ягодицы', 'ЯГОДИЦЫ', ['glutes']),
  _MacroMuscle(
    'Бёдра',
    'БЁДРА',
    ['quadriceps', 'hamstrings'],
  ),
  _MacroMuscle('Икры', 'ИКРЫ', ['calves']),
];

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
  static const paperLight = Color(0xFF1B2320);
  static const paperSoft = Color(0xFF222B27);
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
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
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
  final monday = DateTime(
    today.year,
    today.month,
    today.day - today.weekday + 1,
  );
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
  final fromProvider =
  _statInt(fitness.getStats(), 'workoutsThisWeek');
  return fromProvider > 0
      ? fromProvider
      : _workoutsFromLogs(fitness, today);
}

class _WeekDay {
  final DateTime date;
  final int workouts;
  final double volume;
  const _WeekDay(this.date, this.workouts, this.volume);
}

List<_WeekDay> _weekDays(
    FitnessProvider fitness,
    DateTime today,
    ) {
  final monday = DateTime(
    today.year,
    today.month,
    today.day - today.weekday + 1,
  );
  return List.generate(7, (index) {
    final day = monday.add(Duration(days: index));
    if (day.isAfter(
      DateTime(today.year, today.month, today.day),
    )) {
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

double _bestPreviousWeekTonnage(
    FitnessProvider fitness,
    DateTime today,
    ) {
  final thisMonday = DateTime(
    today.year,
    today.month,
    today.day - today.weekday + 1,
  );
  var best = 0.0;
  for (var w = 1; w <= 4; w++) {
    final monday = thisMonday.subtract(Duration(days: 7 * w));
    var vol = 0.0;
    for (var i = 0; i < 7; i++) {
      final day = monday.add(Duration(days: i));
      for (final log in fitness.getLogsForDate(day)) {
        vol += _logVolume(log);
      }
    }
    if (vol > best) best = vol;
  }
  return best;
}

String _number(int value) {
  final source = value.toString();
  final out = StringBuffer();
  for (var i = 0; i < source.length; i++) {
    if (i > 0 && (source.length - i) % 3 == 0) {
      out.write(' ');
    }
    out.write(source[i]);
  }
  return out.toString();
}

String _compactNumber(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}м';
  }
  if (value >= 10000) {
    return '${(value / 1000).toStringAsFixed(1)}к';
  }
  return _number(value);
}

String _compactVolume(double value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}м';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(1)}к';
  }
  return value.round().toString();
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

String _formatWaterMl(int ml) {
  if (ml >= 1000) {
    return '${(ml / 1000).toStringAsFixed(1)} л';
  }
  return '$ml мл';
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin {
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

      // Не передаём в Image.file устаревший путь после очистки/переноса файла.
      if (storedAvatar != null && storedAvatar.isNotEmpty &&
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
        _heroBackground =
            prefs.getString('hero_bg_image') ?? _heroBackgrounds[1];
      });
    } catch (_) {
      // Ошибка чтения настроек не должна ломать главный экран.
    }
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
      _Zal.lime, _Zal.peach, _Zal.rose,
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
    await Future<void>.delayed(
      const Duration(milliseconds: 350),
    );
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
              color: _Zal.forest,
              backgroundColor: _Zal.paper,
              displacement: 48,
              onRefresh: _refresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(
                    child: _heroHeader(
                      fitness,
                      nutrition,
                      pedometer,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _appear(
                      0.10,
                      _quickActionsRow(nutrition),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _appear(
                      0.18,
                      _todayPairSection(fitness, nutrition),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _appear(0.32, _goalsSection(fitness)),
                  ),
                  SliverToBoxAdapter(
                    child: _appear(
                      0.46,
                      _bodyReportSection(fitness),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _appear(
                      0.58,
                      _trophiesSection(fitness),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _appear(
                      0.70,
                      _wellnessSection(wellness, nutrition),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: _appear(0.80, _quickDocSection(fitness)),
                  ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 132),
                  ),
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(child: _confettiLayer()),
          ),
        ],
      ),
    );
  }

  Widget _appear(double delay, Widget child) {
    return AnimatedBuilder(
      animation: _entranceController,
      child: child,
      builder: (context, content) {
        final t = ((_entranceController.value - delay) /
            (1 - delay))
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
        if (progress <= 0 || progress >= 1) {
          return const SizedBox.shrink();
        }
        return CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(
            progress,
            _confettiParticles,
          ),
        );
      },
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HERO — фото + Zal Life· + СОЗДАЙ СЕБЯ + 6 метрик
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
    final totalVolumeWeek = _weekDays(fitness, now)
        .fold<double>(0, (sum, d) => sum + d.volume);
    final topInset = MediaQuery.paddingOf(context).top;
    final dateLabel = _russianDate(now);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(34),
      ),
      child: GestureDetector(
        onTap: _openProfileScreen,
        child: SizedBox(
          width: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(
                child: _AppImage(
                  path: _heroBackground,
                  fit: BoxFit.cover,
                  fallback: const ColoredBox(color: Color(0xFF17251C)),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(.28),
                        Colors.black.withOpacity(.40),
                        const Color(0xFF090C0B).withOpacity(.97),
                      ],
                      stops: const [0, .42, 1],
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
                          _Zal.lime.withOpacity(.17),
                          _Zal.lime.withOpacity(0),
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
                          color: Colors.white.withOpacity(.13),
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _openSettings,
                            child: const Padding(
                              padding: EdgeInsets.all(11),
                              child: Icon(
                                Icons.tune_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 52),
                    Text(
                      dateLabel.toUpperCase(),
                      style: GoogleFonts.inter(
                        color: _Zal.lime,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Твоя форма.\nТвои правила.',
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: 34,
                        height: 1.02,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.8,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      _profileName == 'Спортсмен'
                          ? 'Каждый день — шаг к сильной версии себя.'
                          : 'Хорошего дня, $_profileName.',
                      style: GoogleFonts.inter(
                        color: Colors.white.withOpacity(.76),
                        fontSize: 11,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 28),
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
                          accent: _Zal.lime,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      height: 1,
                      color: Colors.white.withOpacity(.20),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _heroBottomMetric(
                          Icons.water_drop_outlined,
                          _formatWaterMl(summary.waterMl),
                          'ВОДА',
                          _Zal.sage,
                        ),
                        const SizedBox(width: 18),
                        _heroBottomMetric(
                          Icons.flag_outlined,
                          '${targets.length}',
                          'ЦЕЛИ',
                          _Zal.peach,
                        ),
                        const SizedBox(width: 18),
                        _heroBottomMetric(
                          Icons.fitness_center_rounded,
                          _compactVolume(totalVolumeWeek),
                          'КГ ЗА НЕДЕЛЮ',
                          _Zal.yellow,
                        ),
                        const Spacer(),
                        Icon(
                          Icons.arrow_outward_rounded,
                          color: Colors.white.withOpacity(.6),
                          size: 17,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(.68),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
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
    color: Colors.white.withOpacity(.22),
  );

  Widget _heroBottomMetric(
      IconData icon,
      String value,
      String label,
      Color accent,
      ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: accent),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: GoogleFonts.manrope(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.inter(
                color: Colors.white.withOpacity(.48),
                fontSize: 6.5,
                fontWeight: FontWeight.w800,
                letterSpacing: .6,
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _russianDate(DateTime date) {
    const months = [
      'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
      'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }

  Widget _dividerVertical() {
    return Container(
      width: 1,
      height: 48,
      color: Colors.white.withOpacity(0.14),
    );
  }

  Widget _heroMetricCell({
    required String value,
    required String label,
    required Color accent,
    double? progress,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: GoogleFonts.manrope(
                  color: Colors.white,
                  fontSize: 21,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 7),
            if (progress != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 4,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ColoredBox(
                          color: Colors.white.withOpacity(0.13),
                        ),
                      ),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor:
                        progress.clamp(0.0, 1.0).toDouble(),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                accent.withOpacity(0.55),
                                accent,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withOpacity(0.8),
                                blurRadius: 5,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 7),
            ] else
              const SizedBox(height: 11),
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: accent.withOpacity(0.7),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 7.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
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

  // ═════════════════════════════════════════════════════════
  //  ПОКУПКИ / В КЛАДОВУЮ — плитки с фоном и бейджами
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
              subtitle: shoppingCount > 0
                  ? '$shoppingCount позиций'
                  : 'Список пуст',
              badge: shoppingCount > 0 ? '$shoppingCount' : null,
              tint: _Zal.lime,
              onTap: () => _openShoppingMode(nutrition),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _actionTile(
              icon: Icons.kitchen_outlined,
              title: 'Кладовая',
              subtitle: expiringCount > 0
                  ? '$expiringCount скоро истекают'
                  : 'Запасы в порядке',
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
            border: Border.all(color: Colors.white.withOpacity(.055)),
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
                    Text(
                      title,
                      style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Text(
                  badge,
                  style: GoogleFonts.manrope(
                    color: tint,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                )
              else
                Icon(
                  Icons.arrow_outward_rounded,
                  color: Colors.white.withOpacity(.36),
                  size: 14,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _todayPairSection(
      FitnessProvider fitness,
      NutritionProvider nutrition,
      ) {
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
  //  01 · МОИ ЦЕЛИ — полосы без рамок
  // ═════════════════════════════════════════════════════════
  Widget _goalsSection(FitnessProvider fitness) {
    List<FitnessTarget> targets;
    try {
      targets = List<FitnessTarget>.from(fitness.activeTargets);
    } catch (_) {
      targets = <FitnessTarget>[];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 34, 18, 17),
          child: _sectionHeaderRow(
            number: '01',
            title: 'Мои цели',
            subtitle: targets.isEmpty
                ? 'Начни свой путь'
                : 'К чему ты идёшь · ${targets.length} активных',
            accent: _Zal.peach,
            action: targets.isEmpty ? 'Создать' : 'Все цели',
            onAction: _openTargets,
          ),
        ),
        if (targets.isEmpty)
          _goalsEmptyBanner()
        else
          Column(
            children: [
              _goalStripe(targets.first, fitness, featured: true, imageIndex: 0),
              const SizedBox(height: 4),
              if (targets.length > 1)
                ...(
                    _expandedGoals
                        ? targets.skip(1)
                        : targets.skip(1).take(2)
                ).toList().asMap().entries.map(
                      (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _goalStripe(entry.value, fitness, imageIndex: entry.key + 1),
                  ),
                ),
              if (targets.length > 3)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: _Zal.canvas,
                      borderRadius: BorderRadius.circular(30),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(
                                () => _expandedGoals = !_expandedGoals,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(color: _Zal.line),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _expandedGoals
                                    ? 'Свернуть'
                                    : 'Ещё ${targets.length - 3}',
                                style: GoogleFonts.inter(
                                  color: _Zal.ink,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 6),
                              AnimatedRotation(
                                turns: _expandedGoals ? 0.5 : 0.0,
                                duration: const Duration(
                                  milliseconds: 220,
                                ),
                                child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: _Zal.muted,
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _goalsEmptyBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
      child: Material(
        color: _Zal.peachSoft,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            _openTargets();
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            width: double.infinity,
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _Zal.peach.withOpacity(0.20),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.flag_rounded,
                    color: _Zal.peach,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Поставь первую цель',
                        style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Жим 100 кг или минус 4 кг',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 11,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: _Zal.peach,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  Widget _goalStripe(
      FitnessTarget target,
      FitnessProvider fitness, {
        bool featured = false,
        int imageIndex = 0,
      }) {
    Exercise? exercise;
    final exerciseId = target.exerciseId;
    if (exerciseId != null && exerciseId.isNotEmpty) {
      try {
        exercise = fitness.exercises.firstWhere((item) => item.id == exerciseId);
      } catch (_) {}
    }
    final name = target.name.trim().isEmpty ? 'Личная цель' : target.name.trim();
    final accent = target.accentColor;
    final progress = _safeProgress(target.progressPercent);
    final emoji = exercise != null
        ? _exerciseEmoji(exercise.exerciseType)
        : _targetEmoji(target.type);
    final done = progress >= .999;
    // Для цели с упражнением берём именно его фото. Для остальных целей —
    // индивидуальный визуальный фон из уже используемой в приложении галереи.
    final imagePath = exercise != null && exercise.imageUrl != null && exercise.imageUrl!.isNotEmpty
        ? exercise.imageUrl!
        : _heroBackgrounds[(imageIndex + 5) % _heroBackgrounds.length];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 5, vertical: featured ? 5 : 2),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(featured ? 32 : 28),
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChangeNotifierProvider.value(
                  value: fitness,
                  child: FitnessTargetDetailsScreen(
                    target: target,
                    isDark: false,
                  ),
                ),
              ),
            );
          },
          child: Container(
            height: featured ? 154 : 112,
            decoration: BoxDecoration(
              color: _Zal.paper,
              borderRadius: BorderRadius.circular(featured ? 32 : 28),
              border: Border.all(color: accent.withOpacity(.22)),
              boxShadow: [
                BoxShadow(color: accent.withOpacity(.07), blurRadius: 18, offset: const Offset(0, 7)),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                SizedBox(
                  width: featured ? 148 : 112,
                  height: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _AppImage(
                        path: imagePath,
                        fit: BoxFit.cover,
                        fallback: ColoredBox(color: accent.withOpacity(.16)),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Colors.black.withOpacity(.03), _Zal.paper.withOpacity(.72)],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(featured ? 3 : 1, 13, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                featured ? (done ? 'ВЫПОЛНЕНО' : 'ГЛАВНЫЙ ФОКУС') : (done ? 'ГОТОВО' : 'В РАБОТЕ'),
                                style: GoogleFonts.inter(color: accent, fontSize: 7.5, fontWeight: FontWeight.w900, letterSpacing: 1.15),
                              ),
                            ),
                            Icon(done ? Icons.verified_rounded : Icons.north_east_rounded, color: accent, size: 14),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(color: _Zal.ink, fontSize: featured ? 15 : 12.5, fontWeight: FontWeight.w900, height: 1.08),
                        ),
                        const Spacer(),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('${(progress * 100).round()}%', style: GoogleFonts.manrope(color: accent, fontSize: featured ? 23 : 18, fontWeight: FontWeight.w900, height: 1)),
                            const Spacer(),
                            Text(done ? 'Цель достигнута' : 'Твой прогресс', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: SizedBox(
                            height: featured ? 6 : 5,
                            child: Stack(children: [
                              const Positioned.fill(child: ColoredBox(color: Color(0x1FFFFFFF))),
                              FractionallySizedBox(widthFactor: progress, child: DecoratedBox(decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(20)))),
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  02 · ОТЧЁТ ТЕЛА — тоннаж ⇄ ДНК, одна карточка
  // ═════════════════════════════════════════════════════════

  Widget _bodyReportSection(FitnessProvider fitness) {
    final now = DateTime.now();
    final week = _weekDays(fitness, now);
    final muscleData = fitness.getTonnageByMuscle();

    // Детальные зоны собирают тоннаж по реальным MuscleGroup из провайдера.
    final detailedVolumes = <double>[];
    for (final muscle in _detailedMuscles) {
      var total = 0.0;
      muscleData.forEach((group, info) {
        final key = _enumKey(group).replaceAll('_', '').replaceAll('-', '');
        if (muscle.keys.any((part) => key.contains(part))) {
          total += info.totalVolume;
        }
      });
      detailedVolumes.add(total);
    }

    final maxMuscle = detailedVolumes.isEmpty
        ? 0.0
        : detailedVolumes.reduce((a, b) => a > b ? a : b);
    final normalizedMuscles = detailedVolumes
        .map((v) => maxMuscle <= 0 ? 0.0 : (v / maxMuscle).clamp(0.0, 1.0).toDouble())
        .toList();
    final totalVolumeWeek = week.fold<double>(0, (sum, d) => sum + d.volume);
    final activeDaysWeek = week.where((d) => d.workouts > 0).length;

    return Padding(
      padding: const EdgeInsets.only(top: 38),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: _sectionHeaderRow(
              number: '02',
              title: 'Нагрузка на тело',
              subtitle: 'Распределение тренировочного объёма по мышцам',
              accent: _Zal.sage,
              action: 'Журнал',
              onAction: _openWorkoutLog,
            ),
          ),
          const SizedBox(height: 12),
          _BodyReportCard(
            week: week,
            muscleVolumes: detailedVolumes,
            normalizedMuscles: normalizedMuscles,
            avatarImagePath: _avatarImagePath,
            totalVolumeWeek: totalVolumeWeek,
            activeDaysWeek: activeDaysWeek,
            onTapProgress: _openProgress,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // ДАННЫЕ — бейджи и личные рекорды
  // ═══════════════════════════════════════════════════════════════

  List<_AchievementData> _earnedBadges(Map<String, dynamic> stats) {
    final workouts = _statInt(stats, 'totalWorkouts');
    final streak = _statInt(stats, 'currentStreak');
    final volume = _statDouble(stats, 'totalVolume');

    final result = <_AchievementData>[];

    if (workouts >= 1) {
      result.add(const _AchievementData(
        '🏅', 'Первый шаг', 'Первая тренировка', _Zal.peach,
      ));
    }

    if (streak >= 7) {
      result.add(const _AchievementData(
        '🔥', 'Неделя', '7 дней подряд', _Zal.rose,
      ));
    }

    if (workouts >= 10) {
      result.add(const _AchievementData(
        '💪', 'Десятка', '10 тренировок', _Zal.limeDark,
      ));
    }

    if (volume >= 1000) {
      result.add(const _AchievementData(
        '⚡', 'Тонна', '1 000 кг объёма', _Zal.yellow,
      ));
    }

    if (streak >= 30) {
      result.add(const _AchievementData(
        '👑', 'Месяц', '30 дней подряд', _Zal.sage,
      ));
    }

    return result;
  }

  _NextPendingBadge? _nextPendingBadge(Map<String, dynamic> stats) {
    final workouts = _statInt(stats, 'totalWorkouts');
    final streak = _statInt(stats, 'currentStreak');
    final volume = _statDouble(stats, 'totalVolume');

    final milestones = [
      if (workouts < 1)
        _NextPendingBadge('🏅', 'Первый шаг', workouts / 1),
      if (streak < 7)
        _NextPendingBadge('🔥', 'Неделя', streak / 7),
      if (workouts < 10)
        _NextPendingBadge('💪', 'Десятка', workouts / 10),
      if (volume < 1000)
        _NextPendingBadge('⚡', 'Тонна', volume / 1000),
      if (streak < 30)
        _NextPendingBadge('👑', 'Месяц', streak / 30),
    ];

    if (milestones.isEmpty) return null;

    milestones.sort(
          (a, b) => b.progress.compareTo(a.progress),
    );

    return milestones.first;
  }

  List<_RecordData> _personalRecords(
      FitnessProvider fitness,
      Map<String, dynamic> stats,
      ) {
    final records = <_RecordData>[];
    var maxWorkoutVolume = 0.0;
    final byDay = <String, int>{};

    for (final log in fitness.logs) {
      maxWorkoutVolume =
          math.max(maxWorkoutVolume, _logVolume(log)).toDouble();

      final date = _logDate(log);
      if (date == null) continue;

      final key = '${date.year}-${date.month}-${date.day}';
      byDay[key] = (byDay[key] ?? 0) + 1;
    }

    if (maxWorkoutVolume > 0) {
      records.add(_RecordData(
        '⚡',
        _compactVolume(maxWorkoutVolume),
        'кг за трен.',
      ));
    }

    if (byDay.isNotEmpty) {
      final maxPerDay =
      byDay.values.reduce((a, b) => a > b ? a : b);

      if (maxPerDay > 0) {
        records.add(_RecordData(
          '🏋️',
          '$maxPerDay',
          'за день',
        ));
      }
    }

    final totalWorkouts = _statInt(stats, 'totalWorkouts');
    final totalVolume = _statDouble(stats, 'totalVolume');

    if (totalWorkouts > 0) {
      records.add(_RecordData(
        '🎯',
        _compactNumber(totalWorkouts),
        'всего',
      ));
    }

    if (totalVolume > 0) {
      records.add(_RecordData(
        '🔥',
        '${_compactVolume(totalVolume)} кг',
        'общий',
      ));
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
        badges.length +
        records.length +
        (nextBadge != null ? 1 : 0);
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
            accent: _Zal.yellow,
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
                _trophyTile(
                  value: '$streak',
                  label: 'ДНЕЙ ПОДРЯД',
                  emoji: '🔥',
                  accent: _Zal.peach,
                ),
              for (final b in badges)
                _trophyMedal(
                  emoji: b.emoji,
                  name: b.title,
                  accent: b.color,
                ),
              for (final r in records)
                _trophyPill(
                  emoji: r.emoji,
                  value: r.value,
                  label: r.label,
                ),
              if (nextBadge != null)
                _trophyNext(
                  emoji: nextBadge.emoji,
                  label: nextBadge.title,
                  progress: nextBadge.progress,
                ),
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withOpacity(0.22),
            accent.withOpacity(0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withOpacity(0.30)),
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
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(0.7),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: -.5,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              color: accent,
              fontSize: 7.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _trophyMedal({
    required String emoji,
    required String name,
    required Color accent,
  }) {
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
              color: accent.withOpacity(0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: accent.withOpacity(0.38),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withOpacity(0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                emoji,
                style: const TextStyle(fontSize: 28),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _Zal.ink,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _trophyPill({
    required String emoji,
    required String value,
    required String label,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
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
              Text(
                value,
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.3,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _trophyNext({
    required String emoji,
    required String label,
    required double progress,
  }) {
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
                      backgroundColor: _Zal.line,
                      valueColor: const AlwaysStoppedAnimation(
                        _Zal.muted,
                      ),
                    ),
                  ),
                ),
                Opacity(
                  opacity: 0.32,
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 26),
                  ),
                ),
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                      color: _Zal.muted,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      color: _Zal.canvas,
                      size: 9,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 9,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  04 · ЗАБОТА · SeasonVine
  // ═════════════════════════════════════════════════════════
  Widget _wellnessSection(
      WellnessProvider wellness,
      NutritionProvider nutrition,
      ) {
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
              scale: (MediaQuery.sizeOf(context).width / 390)
                  .clamp(0.85, 1.2)
                  .toDouble(),
              onOpenKnowledge: _openKnowledge,
            ),
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  05 · ДОК ДЕЙСТВИЙ — пилюли
  // ═════════════════════════════════════════════════════════
  Widget _quickDocSection(FitnessProvider fitness) {
    final actions = <_HomeQuickAction>[
      _HomeQuickAction(Icons.bolt_rounded, 'Старт', 'Начать тренировку', _Zal.lime, () => _quickStartWorkout(fitness)),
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
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ДЕЙСТВУЙ', style: GoogleFonts.inter(color: _Zal.peach, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
                  const SizedBox(height: 4),
                  Text('Твои быстрые маршруты', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 20, fontWeight: FontWeight.w900)),
                ])),
                Text('ЛИСТАЙ  →', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: 1)),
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
                    onTap: () { HapticFeedback.selectionClick(); action.onTap(); },
                    child: Container(
                      width: featured ? 190 : 164,
                      padding: const EdgeInsets.all(17),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: featured ? action.color : action.color.withOpacity(.28)),
                        gradient: featured ? null : LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [action.color.withOpacity(.18), _Zal.paper]),
                      ),
                      child: Stack(
                        children: [
                          Positioned(right: -9, top: -12, child: Icon(action.icon, size: 78, color: (featured ? Colors.black : action.color).withOpacity(.11))),
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Container(width: 40, height: 40, decoration: BoxDecoration(color: featured ? Colors.black.withOpacity(.11) : action.color.withOpacity(.16), shape: BoxShape.circle), child: Icon(action.icon, color: featured ? const Color(0xFF17200F) : action.color, size: 21)),
                            const Spacer(),
                            Text(action.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.manrope(color: featured ? const Color(0xFF17200F) : _Zal.ink, fontSize: 15, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 3),
                            Text(action.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: featured ? const Color(0xFF27351C).withOpacity(.82) : _Zal.muted, fontSize: 8.5, fontWeight: FontWeight.w700)),
                          ]),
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

  Widget _pillAction(
      IconData icon,
      String label,
      Color accent, {
        required VoidCallback onTap,
        bool filled = false,
      }) {
    final bg = filled ? accent : _Zal.paper;
    final fg = filled ? const Color(0xFF10160D) : _Zal.ink;
    final iconFg = filled ? const Color(0xFF10160D) : accent;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: EdgeInsets.fromLTRB(
            filled ? 18 : 14,
            12,
            filled ? 22 : 16,
            12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
              color: filled ? accent : _Zal.line,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: filled ? 18 : 16, color: iconFg),
              const SizedBox(width: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: fg,
                  fontSize: filled ? 12 : 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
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
                  Text(
                    number,
                    style: GoogleFonts.inter(
                      color: accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 22,
                    height: 1,
                    color: accent.withOpacity(.55),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'ZAL / INSIGHTS',
                    style: GoogleFonts.inter(
                      color: _Zal.muted.withOpacity(.8),
                      fontSize: 7,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.25,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                title,
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 25,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 10,
                  height: 1.3,
                ),
              ),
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
                    Text(
                      action,
                      style: GoogleFonts.inter(
                        color: accent,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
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
        _heroBackgrounds.indexOf(_heroBackground).clamp(0, 20).toInt()
        ],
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
      if (!await file.exists() || await file.length() == 0) {
        validAvatar = null;
      }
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
    if (!mounted || selected == null || selected == _heroBackground) {
      return;
    }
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
            ChangeNotifierProvider.value(
              value: context.read<WellnessProvider>(),
            ),
            ChangeNotifierProvider.value(
              value: context.read<NutritionProvider>(),
            ),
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
        child: const WorkoutLogScreen(isDark: true),
      ),
    ),
  );

  void _openTargets() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const FitnessTargetsScreen(isDark: true),
      ),
    ),
  );

  void _openExerciseLibrary() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const ExerciseLibraryScreen(isDark: true),
      ),
    ),
  );

  void _openWellbeing() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const WellbeingScreen(isDark: true),
      ),
    ),
  );

  void _openProgress() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: const ProgressScreen(isDark: true),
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
            query.isEmpty ||
                exercise.name.toLowerCase().contains(query))
                .toList();
            return Container(
              height: MediaQuery.sizeOf(sheetContext).height * 0.86,
              decoration: const BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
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
                          color: _Zal.line,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 17),
                      Row(
                        children: [
                          Container(
                            width: 43,
                            height: 43,
                            decoration: BoxDecoration(
                              color: _Zal.lime.withOpacity(0.35),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.bolt_rounded,
                              color: _Zal.forest,
                              size: 23,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Быстрая тренировка',
                                  style: GoogleFonts.manrope(
                                    color: _Zal.ink,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Выбери упражнения для своей сессии',
                                  style: GoogleFonts.inter(
                                    color: _Zal.muted,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: _Zal.paper,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${selectedExercises.length} выбрано',
                              style: GoogleFonts.inter(
                                color: _Zal.limeDark,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: searchController,
                        onChanged: (_) => setSheetState(() {}),
                        style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 13,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Найти упражнение…',
                          hintStyle: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 12,
                          ),
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: _Zal.muted,
                            size: 20,
                          ),
                          suffixIcon: searchController.text.isEmpty
                              ? null
                              : IconButton(
                            tooltip: 'Очистить поиск',
                            onPressed: () {
                              searchController.clear();
                              setSheetState(() {});
                              HapticFeedback.selectionClick();
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              color: _Zal.muted,
                              size: 18,
                            ),
                          ),
                          filled: true,
                          fillColor: _Zal.paper,
                          contentPadding:
                          const EdgeInsets.symmetric(vertical: 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: const BorderSide(
                              color: _Zal.line,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(15),
                            borderSide: const BorderSide(
                              color: _Zal.limeDark,
                              width: 1.3,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                          child: Text(
                            'Упражнения не найдены',
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 12,
                            ),
                          ),
                        )
                            : ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          padding:
                          const EdgeInsets.only(bottom: 105),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                          const SizedBox(height: 7),
                          itemBuilder: (context, index) {
                            final exercise = filtered[index];
                            final isSelected = selectedExercises
                                .any((item) => item.id == exercise.id);
                            final muscleColor =
                            exercise.muscleGroups.isNotEmpty
                                ? _muscleGroupColor(
                              exercise.muscleGroups.first,
                            )
                                : _Zal.limeDark;
                            final imagePath = exercise.imageUrl;
                            return Material(
                              color: _Zal.paper,
                              borderRadius:
                              BorderRadius.circular(16),
                              child: InkWell(
                                borderRadius:
                                BorderRadius.circular(16),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setSheetState(() {
                                    if (isSelected) {
                                      selectedExercises.removeWhere(
                                            (item) =>
                                        item.id == exercise.id,
                                      );
                                    } else {
                                      selectedExercises.add(exercise);
                                    }
                                  });
                                },
                                child: Container(
                                  padding:
                                  const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? _Zal.limeDark
                                          .withOpacity(0.6)
                                          : _Zal.line,
                                      width: isSelected ? 1.3 : 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: muscleColor
                                              .withOpacity(0.13),
                                          borderRadius:
                                          BorderRadius.circular(
                                              13),
                                        ),
                                        child: imagePath != null &&
                                            imagePath.isNotEmpty
                                            ? _AppImage(
                                          path: imagePath,
                                          fit: BoxFit.cover,
                                          fallback: Center(
                                            child: Text(
                                              _exerciseEmoji(
                                                exercise
                                                    .exerciseType,
                                              ),
                                              style:
                                              const TextStyle(
                                                  fontSize:
                                                  21),
                                            ),
                                          ),
                                        )
                                            : Center(
                                          child: Text(
                                            _exerciseEmoji(
                                              exercise
                                                  .exerciseType,
                                            ),
                                            style:
                                            const TextStyle(
                                                fontSize:
                                                21),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Text(
                                          exercise.name,
                                          maxLines: 2,
                                          overflow:
                                          TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            color: _Zal.ink,
                                            fontSize: 12,
                                            fontWeight:
                                            FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? _Zal.lime
                                              : _Zal.canvas,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          isSelected
                                              ? Icons.check_rounded
                                              : Icons.add_rounded,
                                          color: isSelected
                                              ? _Zal.forest
                                              : _Zal.muted,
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
                            final timestamp =
                                DateTime.now().millisecondsSinceEpoch;
                            final quickDay = WorkoutDay(
                              id: 'quick_$timestamp',
                              programId: 'quick',
                              dayNumber: 1,
                              exercises: List.generate(
                                selectedExercises.length,
                                    (index) {
                                  final exercise =
                                  selectedExercises[index];
                                  return WorkoutExercise(
                                    id:
                                    'quick_ex_${timestamp}_$index',
                                    exerciseId: exercise.id,
                                    order: index,
                                    sets: [
                                      ExerciseSet(
                                        setNumber: 1,
                                        reps: 10,
                                        weight: 0,
                                      ),
                                    ],
                                  );
                                },
                              ),
                            );
                            Navigator.pop(sheetContext);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ChangeNotifierProvider.value(
                                      value: provider,
                                      child: WorkoutExecutionScreen(
                                        day: quickDay,
                                        isDark: false,
                                      ),
                                    ),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.lime,
                            disabledBackgroundColor: _Zal.dark,
                            foregroundColor: _Zal.forest,
                            disabledForegroundColor: _Zal.muted,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.play_arrow_rounded,
                                  size: 20),
                              const SizedBox(width: 7),
                              Text(
                                selectedExercises.isEmpty
                                    ? 'Добавь упражнения'
                                    : 'НАЧАТЬ · ${selectedExercises.length}',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.7,
                                ),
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
//  ФОКУС-ПАРA — изолированный стейт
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
        final W = cons.maxWidth;
        final span = W - _heroGap;
        final idleW = math.max(_heroIdleMinW, span * 0.30);
        final mainW = span - idleW;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _card(
              index: 0,
              width: _focus == 0 ? mainW : idleW,
              accent: _Zal.lime,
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
        gradient: active
            ? null
            : LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              accent.withOpacity(.10),
              _Zal.paper,
            ),
            _Zal.paper,
          ],
        ),
        border: Border.all(
          color: active
              ? accent.withOpacity(.55)
              : accent.withOpacity(.24),
          width: active ? 1.6 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(active ? .22 : .08),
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
              Positioned.fill(
                child: _pairBackground(active: active, index: index),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.black.withOpacity(
                          active ? 0.48 : 0.74,
                        ),
                        Colors.black.withOpacity(
                          active ? 0.88 : 0.90,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  active ? 14 : 8,
                  12,
                  active ? 14 : 8,
                  12,
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: .94, end: 1)
                          .animate(anim),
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

  /// Фон карточки пары — свой для тренировки и питания.
  Widget _pairBackground({required bool active, required int index}) {
    String? imagePath;
    if (index == 0) {
      // Тренировка: фон активной тренировочной программы.
      final session = widget.fitness.activeSession;
      if (session != null) {
        try {
          final program = widget.fitness.programs.firstWhere(
                (p) => p.id == session.programId,
          );
          imagePath = program.backgroundImage;
        } catch (_) {}
      }
    } else {
      // Питание: фон активной программы питания.
      imagePath = widget.nutrition.activeProgram?.backgroundImage;
    }

    if (imagePath != null && imagePath.isNotEmpty) {
      return _AppImage(
        path: imagePath,
        fit: BoxFit.cover,
        fallback: const ColoredBox(color: _Zal.canvas),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Zal.forest2, _Zal.dark],
        ),
      ),
    );
  }

  Widget _workoutIdle() {
    final session = widget.fitness.activeSession;
    final progress =
    session == null ? 0.0 : _safeProgress(session.progressPercent);
    final dayText =
    session != null ? 'Д${session.currentDayIndex + 1}' : '—';
    return _idleShell(
      _Zal.lime,
      Icons.play_circle_fill_rounded,
      session != null
          ? Text(
        '${(progress * 100).round()}',
        style: GoogleFonts.manrope(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: _Zal.ink,
          height: 1,
        ),
      )
          : Text(
        dayText,
        style: GoogleFonts.manrope(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: _Zal.ink,
          height: 1,
        ),
      ),
      'ТРЕНИР.',
    );
  }

  Widget _nutritionIdle() {
    final summary = widget.nutrition.getSummaryForDate(DateTime.now());
    return _idleShell(
      _Zal.rose,
      Icons.restaurant_rounded,
      Text(
        '${summary.calories.round()}',
        style: GoogleFonts.manrope(
          fontSize: 22,
          fontWeight: FontWeight.w900,
          color: _Zal.ink,
          height: 1,
        ),
      ),
      'ККАЛ',
    );
  }

  Widget _idleShell(
      Color accent,
      IconData icon,
      Widget value,
      String label,
      ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: accent.withOpacity(.18),
            shape: BoxShape.circle,
            border: Border.all(color: accent.withOpacity(.35)),
          ),
          child: Icon(icon, size: 17, color: accent),
        ),
        const SizedBox(height: 10),
        value,
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 7.5,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            color: accent,
          ),
        ),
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
        activeProgram = fitness.programs.firstWhere(
              (p) => p.id == session.programId,
        );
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
      'День ${session.currentDayIndex + 1} · '
          '${(_safeProgress(session.progressPercent) * 100).round()}% выполнено';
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
              child: ActiveProgramScreen(
                program: activeProgram!,
                isDark: false,
              ),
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
                color: _Zal.lime.withOpacity(.18),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 15, color: _Zal.lime),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                eyebrow,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                  color: _Zal.lime,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _Zal.ink,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          description,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: Colors.white.withOpacity(0.72),
          ),
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    buttonLabel,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    session != null
                        ? 'День ${session.currentDayIndex + 1}'
                        : 'Готов?',
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      color: Colors.white.withOpacity(0.58),
                    ),
                  ),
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
                        backgroundColor:
                        Colors.white.withOpacity(0.14),
                        valueColor:
                        const AlwaysStoppedAnimation(_Zal.lime),
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: _Zal.lime,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: _Zal.forest,
                      size: 22,
                    ),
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
    final kcalProgress =
    kcalGoal <= 0 ? 0.0 : _safeProgress(kcal / kcalGoal);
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
                color: _Zal.rose.withOpacity(.18),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.restaurant_rounded,
                size: 15,
                color: _Zal.rose,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'ПИТАНИЕ',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                  color: _Zal.rose,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          program?.name ?? 'Твой план',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: _Zal.ink,
            letterSpacing: -.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          over
              ? 'Перебор на ${(kcal - kcalGoal).round()} ккал'
              : 'Осталось $remaining ккал',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: over
                ? _Zal.rose
                : Colors.white.withOpacity(0.72),
          ),
        ),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${kcal.round()}',
                    style: GoogleFonts.manrope(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      height: 1,
                      letterSpacing: -.8,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'из ${kcalGoal.round()} ккал',
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      color: Colors.white.withOpacity(0.6),
                    ),
                  ),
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
                        backgroundColor:
                        Colors.white.withOpacity(0.14),
                        valueColor: AlwaysStoppedAnimation(
                          over ? _Zal.peach : _Zal.rose,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: over ? _Zal.peach : _Zal.rose,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      over
                          ? Icons.warning_rounded
                          : Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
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
      activeProgram = fitness.programs.firstWhere(
            (p) => p.id == session.programId,
      );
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
          child: ActiveProgramScreen(
            program: activeProgram!,
            isDark: false,
          ),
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

// ═════════════════════════════════════════════════════════
//  НАГРУЗКА НА ТЕЛО — полноширинная анатомическая панель
// ═════════════════════════════════════════════════════════
class _DetailedMuscle {
  final String name;
  final String shortName;
  final List<String> keys;
  final bool back;
  final Color color;
  const _DetailedMuscle(this.name, this.shortName, this.keys, this.back, this.color);
}

const List<_DetailedMuscle> _detailedMuscles = [
  _DetailedMuscle('Грудные', 'ГРУДЬ', ['chest', 'pector'], false, Color(0xFFFF766B)),
  _DetailedMuscle('Передние дельты', 'ПЕРЕДНЯЯ ДЕЛЬТА', ['frontdelt', 'anterior', 'shoulder'], false, Color(0xFFFFC078)),
  _DetailedMuscle('Бицепсы', 'БИЦЕПС', ['bicep'], false, Color(0xFFD89BE8)),
  _DetailedMuscle('Предплечья', 'ПРЕДПЛЕЧЬЯ', ['forearm'], false, Color(0xFF75B8FF)),
  _DetailedMuscle('Пресс', 'ПРЕСС', ['abs', 'abdominal'], false, Color(0xFF79D6B0)),
  _DetailedMuscle('Косые мышцы', 'КОСЫЕ', ['oblique'], false, Color(0xFF65C7B1)),
  _DetailedMuscle('Квадрицепсы', 'КВАДРИЦЕПС', ['quad'], false, Color(0xFFB7A2FF)),
  _DetailedMuscle('Икры', 'ИКРЫ', ['calf', 'calves'], false, Color(0xFFE6D27D)),
  _DetailedMuscle('Трапеции', 'ТРАПЕЦИИ', ['trap'], true, Color(0xFFFFC078)),
  _DetailedMuscle('Задние дельты', 'ЗАДНЯЯ ДЕЛЬТА', ['reardelt', 'posterior'], true, Color(0xFFFFA56B)),
  _DetailedMuscle('Широчайшие', 'ШИРОЧАЙШИЕ', ['lat', 'back'], true, Color(0xFF75B8FF)),
  _DetailedMuscle('Трицепсы', 'ТРИЦЕПС', ['tricep'], true, Color(0xFFD89BE8)),
  _DetailedMuscle('Ягодичные', 'ЯГОДИЦЫ', ['glute'], true, Color(0xFFFFA0B4)),
  _DetailedMuscle('Бицепсы бёдер', 'БИЦЕПС БЕДРА', ['hamstring'], true, Color(0xFFB7A2FF)),
  _DetailedMuscle('Икры', 'ИКРЫ', ['calf', 'calves'], true, Color(0xFFE6D27D)),
  _DetailedMuscle('Разгибатели спины', 'ПОЯСНИЦА', ['lowerback', 'erector'], true, Color(0xFF79D6B0)),
];

class _AnatomyCalibration {
  static const String prefsKey = 'zal_life_anatomy_calibration_v1';

  double faceX;
  double faceY;
  double faceWidth;
  double faceHeight;
  double faceZoom;
  double facePhotoX;
  double facePhotoY;
  final Map<String, Map<String, double>> muscles;

  _AnatomyCalibration({
    this.faceX = .5,
    this.faceY = .086,
    this.faceWidth = .168,
    this.faceHeight = .090,
    this.faceZoom = 2.12,
    this.facePhotoX = 0,
    this.facePhotoY = 0,
    Map<String, Map<String, double>>? muscles,
  }) : muscles = muscles ?? {};

  Map<String, double> muscle(int index) => muscles.putIfAbsent(
    '$index',
        () => {'x': 0, 'y': 0, 'sx': 1, 'sy': 1, 'rotation': 0},
  );

  Map<String, dynamic> toJson() => {
    'version': 1,
    'face': {
      'x': faceX, 'y': faceY, 'width': faceWidth, 'height': faceHeight,
      'zoom': faceZoom, 'photoX': facePhotoX, 'photoY': facePhotoY,
    },
    'muscles': muscles.map((key, value) => MapEntry(key, value)),
  };

  String exportJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Заводская калибровка анатомической модели.
  /// Эти значения получены из ручной настройки и используются на чистой установке.
  static _AnatomyCalibration calibratedDefaults() => _AnatomyCalibration(
    faceX: 0.5133211490939029,
    faceY: 0.06060878294892909,
    faceWidth: 0.20871190280065904,
    faceHeight: 0.12707295098846763,
    faceZoom: 1.8441747322899522,
    facePhotoX: -0.14067648270181254,
    facePhotoY: 0.1917730642504103,
    muscles: {
      '0': {'x': 7.413509060955505, 'y': -15.65846375617798, 'sx': 1.0050227810955519, 'sy': 1.0159692905683706, 'rotation': -2.5722044892916074},
      '1': {'x': 4.077429983525462, 'y': 2.944810543657354, 'sx': 0.8924301122322885, 'sy': 1.0, 'rotation': 0.0},
      '2': {'x': 7.413509060955988, 'y': -14.639106260296785, 'sx': 0.8376975648682033, 'sy': 0.9393437242586484, 'rotation': 1.6036861614498292},
      '3': {'x': 3.24341021416825, 'y': -87.26832784184583, 'sx': 0.9979857392915972, 'sy': 0.9190144923805582, 'rotation': -1.4370109143327028},
      '4': {'x': 5.328459637561593, 'y': -5.464888797363443, 'sx': 0.8885206445634253, 'sy': 1.062101009060955, 'rotation': -0.42344522240524185},
      '5': {'x': 2.2008855024711806, 'y': -13.874588138385661, 'sx': 0.6039113982701789, 'sy': 0.8838292833607904, 'rotation': 0.0},
      '6': {'x': 4.4944398682046085, 'y': -29.929468698517212, 'sx': 1.1074508340197686, 'sy': 0.9463807660626021, 'rotation': -0.1801894563426245},
      '7': {'x': 2.8264003294895303, 'y': -11.071355024711806, 'sx': 0.5280677254942332, 'sy': 1.0097141422981861, 'rotation': -0.34235996705105265},
      '8': {'x': 0.0, 'y': 0.0, 'sx': 1.0, 'sy': 0.9033766217051056, 'rotation': -1.8829798187808889},
      '9': {'x': 0.0, 'y': 0.0, 'sx': 1.0, 'sy': 1.0, 'rotation': 0.0},
      '10': {'x': 1.5753706754532857, 'y': -50.06177924217462, 'sx': 0.6891377934513983, 'sy': 0.8462983937397016, 'rotation': 1.238802512355761},
      '11': {'x': 0.0, 'y': -22.539126853377212, 'sx': 0.9268334277182864, 'sy': 0.954199701400329, 'rotation': 0.0},
      '12': {'x': 4.077429983525718, 'y': -14.893945634266828, 'sx': 1.0, 'sy': 1.0, 'rotation': 0.0},
      '13': {'x': 0.0, 'y': -35.02625617792424, 'sx': 0.871318986820427, 'sy': 1.0, 'rotation': 0.0},
      '14': {'x': 0.0, 'y': 0.0, 'sx': 1.0, 'sy': 1.0, 'rotation': 0.0},
      '15': {'x': 6.996499176276814, 'y': 30.722302306424922, 'sx': 1.0, 'sy': 1.0, 'rotation': 0.0},
    },
  );

  static _AnatomyCalibration fromJson(String? source) {
    if (source == null || source.isEmpty) return calibratedDefaults();
    try {
      final root = jsonDecode(source) as Map<String, dynamic>;
      final face = Map<String, dynamic>.from(root['face'] as Map? ?? {});
      final rawMuscles = Map<String, dynamic>.from(root['muscles'] as Map? ?? {});
      final parsed = <String, Map<String, double>>{};
      for (final entry in rawMuscles.entries) {
        final values = Map<String, dynamic>.from(entry.value as Map);
        parsed[entry.key] = values.map((k, v) => MapEntry(k, (v as num).toDouble()));
      }
      double read(String key, double fallback) => face[key] is num ? (face[key] as num).toDouble() : fallback;
      return _AnatomyCalibration(
        faceX: read('x', .5), faceY: read('y', .086),
        faceWidth: read('width', .168), faceHeight: read('height', .090),
        faceZoom: read('zoom', 2.12), facePhotoX: read('photoX', 0),
        facePhotoY: read('photoY', 0), muscles: parsed,
      );
    } catch (_) {
      return calibratedDefaults();
    }
  }
}

class _BodyReportCard extends StatefulWidget {
  final List<_WeekDay> week;
  final List<double> muscleVolumes;
  final List<double> normalizedMuscles;
  final String? avatarImagePath;
  final double totalVolumeWeek;
  final int activeDaysWeek;
  final VoidCallback onTapProgress;

  const _BodyReportCard({
    required this.week,
    required this.muscleVolumes,
    required this.normalizedMuscles,
    required this.avatarImagePath,
    required this.totalVolumeWeek,
    required this.activeDaysWeek,
    required this.onTapProgress,
  });

  @override
  State<_BodyReportCard> createState() => _BodyReportCardState();
}

class _BodyReportCardState extends State<_BodyReportCard> {
  bool _showBack = false;
  int _selectedMuscleIndex = 0;
  _AnatomyCalibration _calibration = _AnatomyCalibration.calibratedDefaults();

  @override
  void initState() {
    super.initState();
    _loadCalibration();
  }

  Future<void> _loadCalibration() async {
    final prefs = await SharedPreferences.getInstance();
    final value = _AnatomyCalibration.fromJson(
      prefs.getString(_AnatomyCalibration.prefsKey),
    );
    if (mounted) setState(() => _calibration = value);
  }

  Future<void> _openEditor() async {
    final result = await Navigator.of(context).push<_AnatomyCalibration>(
      MaterialPageRoute(
        builder: (_) => _AnatomyEditorScreen(
          initial: _AnatomyCalibration.fromJson(_calibration.exportJson()),
          avatarImagePath: widget.avatarImagePath,
        ),
      ),
    );
    if (result == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_AnatomyCalibration.prefsKey, result.exportJson());
    if (mounted) setState(() => _calibration = result);
  }

  List<int> get _visibleIndices => List.generate(_detailedMuscles.length, (i) => i)
      .where((i) => _detailedMuscles[i].back == _showBack)
      .toList();

  @override
  Widget build(BuildContext context) {
    final visible = _visibleIndices;
    final selectedIndex = visible.contains(_selectedMuscleIndex)
        ? _selectedMuscleIndex
        : visible.first;
    final selected = _detailedMuscles[selectedIndex];
    final selectedVolume = selectedIndex < widget.muscleVolumes.length
        ? widget.muscleVolumes[selectedIndex] : 0.0;
    final selectedRatio = selectedIndex < widget.normalizedMuscles.length
        ? widget.normalizedMuscles[selectedIndex] : 0.0;
    final hasData = widget.muscleVolumes.any((v) => v > 0);
    final share = widget.muscleVolumes.fold<double>(0, (a, b) => a + b) <= 0
        ? 0.0
        : selectedVolume / widget.muscleVolumes.fold<double>(0, (a, b) => a + b) * 100;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Text('МЫШЕЧНЫЕ ГРУППЫ', style: GoogleFonts.inter(
                  color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.5,
                )),
                const Spacer(),
                GestureDetector(
                  onTap: _openEditor,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: _Zal.lime.withOpacity(.10),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _Zal.lime.withOpacity(.35)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.tune_rounded, color: _Zal.lime, size: 12),
                      const SizedBox(width: 5),
                      Text('РЕДАКТИРОВАТЬ', style: GoogleFonts.inter(
                        color: _Zal.lime, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .5,
                      )),
                    ]),
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                _sideToggle('СПЕРЕДИ', !_showBack, () => _changeSide(false)),
                const SizedBox(width: 6),
                _sideToggle('СЗАДИ', _showBack, () => _changeSide(true)),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 510,
          child: LayoutBuilder(builder: (context, constraints) {
            final figureWidth = math.min(constraints.maxWidth, 238.0).toDouble();
            final figureHeight = figureWidth * 1024 / (_showBack ? 490 : 480);
            final renderHeight = math.min(figureHeight, 510.0).toDouble();
            return Center(
              child: SizedBox(
                width: figureWidth,
                height: renderHeight,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) => _selectByPosition(details.localPosition, figureWidth, renderHeight),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        _showBack ? 'assets/images/zal_anatomy_back.png' : 'assets/images/zal_anatomy_front.png',
                        fit: BoxFit.fill,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.accessibility_new_rounded, color: _Zal.muted, size: 120),
                        ),
                      ),
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _DetailedAnatomyPainter(
                            values: widget.normalizedMuscles,
                            selectedIndex: _selectedMuscleIndex,
                            showBack: _showBack,
                            hasData: hasData,
                            calibration: _calibration,
                          ),
                        ),
                      ),
                      if (!_showBack && widget.avatarImagePath != null && widget.avatarImagePath!.isNotEmpty)
                        Positioned(
                          left: figureWidth * _calibration.faceX - figureWidth * _calibration.faceWidth / 2,
                          top: renderHeight * _calibration.faceY - renderHeight * _calibration.faceHeight / 2,
                          child: SizedBox(
                            width: figureWidth * _calibration.faceWidth,
                            height: renderHeight * _calibration.faceHeight,
                            child: ClipOval(
                              child: Stack(fit: StackFit.expand, children: [
                                const ColoredBox(color: Color(0xFFB98270)),
                                ShaderMask(
                                  blendMode: BlendMode.dstIn,
                                  shaderCallback: (bounds) => const RadialGradient(
                                    center: Alignment(0, -.08), radius: 1.02,
                                    colors: [Colors.white, Colors.white, Color(0xD9FFFFFF), Color(0x88FFFFFF), Color(0x00FFFFFF)],
                                    stops: [0, .20, .34, .55, .82],
                                  ).createShader(bounds),
                                  child: Transform.translate(
                                    offset: Offset(
                                      figureWidth * _calibration.facePhotoX * .12,
                                      renderHeight * _calibration.facePhotoY * .12,
                                    ),
                                    child: Transform.scale(
                                      scale: _calibration.faceZoom,
                                      child: Image.file(
                                        File(widget.avatarImagePath!), fit: BoxFit.cover,
                                        alignment: const Alignment(0, -.20),
                                        filterQuality: FilterQuality.high,
                                        errorBuilder: (_, __, ___) => const ColoredBox(
                                          color: Color(0xFFB98270),
                                          child: Icon(Icons.person_rounded, color: Color(0xFF704B40)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                IgnorePointer(child: DecoratedBox(
                                  decoration: BoxDecoration(gradient: RadialGradient(
                                    center: const Alignment(0, -.04), radius: 1.02,
                                    colors: [Colors.transparent, const Color(0xFFCA9481).withOpacity(.18), const Color(0xFFC18A78).withOpacity(.62), const Color(0xFFB98270).withOpacity(.98)],
                                    stops: const [0, .30, .62, 1],
                                  )),
                                )),
                              ]),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(selected.name, style: GoogleFonts.manrope(
                color: _Zal.ink, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -.8,
              )),
              const SizedBox(height: 5),
              Row(
                children: [
                  Text(_formatVolume(selectedVolume), style: GoogleFonts.manrope(
                    color: selected.color, fontSize: 19, fontWeight: FontWeight.w900,
                  )),
                  const SizedBox(width: 10),
                  Text('${share.toStringAsFixed(1)}% общего объёма', style: GoogleFonts.inter(
                    color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w600,
                  )),
                  const Spacer(),
                  Text(hasData ? '${(selectedRatio * 100).round()}% от максимума' : 'НЕТ ДАННЫХ', style: GoogleFonts.inter(
                    color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w800, letterSpacing: .5,
                  )),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('НАГРУЗКА', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 1)),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(colors: [selected.color.withOpacity(.10), selected.color.withOpacity(.42), selected.color]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('МЕНЬШЕ  →  БОЛЬШЕ', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w800, letterSpacing: .35)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (_, i) {
                    final index = visible[i];
                    final muscle = _detailedMuscles[index];
                    final active = index == _selectedMuscleIndex;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedMuscleIndex = index);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: active ? muscle.color.withOpacity(.18) : _Zal.paper,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: active ? muscle.color.withOpacity(.65) : _Zal.line),
                        ),
                        child: Text(muscle.shortName, style: GoogleFonts.inter(
                          color: active ? muscle.color : _Zal.muted,
                          fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .4,
                        )),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              Expanded(child: _weekMiniStat('ОБЪЁМ НЕДЕЛИ', _formatVolume(widget.totalVolumeWeek), _Zal.lime)),
              const SizedBox(width: 12),
              Expanded(child: _weekMiniStat('АКТИВНЫХ ДНЕЙ', '${widget.activeDaysWeek}/7', _Zal.sage)),
              const SizedBox(width: 12),
              Expanded(child: _weekMiniStat('ЛУЧШИЙ ДЕНЬ', widget.week.isEmpty ? '—' : '${widget.week.map((d) => d.volume.round()).fold<int>(0, (a, b) => a > b ? a : b)} кг', _Zal.peach)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: GestureDetector(
            onTap: widget.onTapProgress,
            child: Row(
              children: [
                Text('Открыть подробную динамику', style: GoogleFonts.inter(
                  color: _Zal.sage, fontSize: 11, fontWeight: FontWeight.w800,
                )),
                const SizedBox(width: 5),
                const Icon(Icons.arrow_forward_rounded, color: _Zal.sage, size: 14),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  void _changeSide(bool back) {
    HapticFeedback.selectionClick();
    setState(() {
      _showBack = back;
      _selectedMuscleIndex = _visibleIndices.first;
    });
  }

  void _selectByPosition(Offset point, double width, double height) {
    final x = point.dx / width;
    final y = point.dy / height;
    int? index;

    if (!_showBack) {
      // Передняя проекция: выбираем только область, реально занятую мышцей.
      if (y >= .165 && y < .285 && x >= .19 && x <= .36) {
        index = 1; // передняя дельта слева
      } else if (y >= .165 && y < .285 && x >= .64 && x <= .81) {
        index = 1; // передняя дельта справа
      } else if (y >= .175 && y < .295 && x >= .36 && x <= .64) {
        index = 0; // большая грудная
      } else if (y >= .235 && y < .385 && ((x >= .17 && x < .34) || (x > .66 && x <= .83))) {
        index = 2; // бицепсы
      } else if (y >= .35 && y < .565 && ((x >= .09 && x < .24) || (x > .76 && x <= .91))) {
        index = 3; // предплечья
      } else if (y >= .285 && y < .465 && x >= .385 && x <= .615) {
        index = 4; // прямая мышца живота
      } else if (y >= .29 && y < .465 && ((x >= .285 && x < .385) || (x > .615 && x <= .715))) {
        index = 5; // наружные косые
      } else if (y >= .465 && y < .70 && x >= .285 && x <= .715) {
        index = 6; // квадрицепсы
      } else if (y >= .69 && y < .90 && x >= .285 && x <= .715) {
        index = 7; // передняя часть голени
      }
    } else {
      // Задняя проекция: центральная линия спины отделена от широчайших.
      if (y >= .085 && y < .225 && x >= .34 && x <= .66) {
        index = 8; // трапеции
      } else if (y >= .16 && y < .255 && ((x >= .18 && x < .35) || (x > .65 && x <= .82))) {
        index = 9; // задние дельты
      } else if (y >= .235 && y < .405 && ((x >= .17 && x < .32) || (x > .68 && x <= .83))) {
        index = 11; // трицепсы
      } else if (y >= .245 && y < .455 && x >= .405 && x <= .595) {
        index = 15; // разгибатели спины
      } else if (y >= .235 && y < .455 && ((x >= .27 && x < .405) || (x > .595 && x <= .73))) {
        index = 10; // широчайшие
      } else if (y >= .405 && y < .545 && x >= .30 && x <= .70) {
        index = 12; // ягодичные
      } else if (y >= .535 && y < .715 && x >= .285 && x <= .715) {
        index = 13; // бицепсы бёдер
      } else if (y >= .70 && y < .90 && x >= .285 && x <= .715) {
        index = 14; // икроножные
      }
    }

    if (index != null && _visibleIndices.contains(index)) {
      HapticFeedback.selectionClick();
      setState(() => _selectedMuscleIndex = index!);
    }
  }

  Widget _sideToggle(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: active ? _Zal.lime.withOpacity(.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? _Zal.lime.withOpacity(.5) : _Zal.line),
        ),
        child: Text(label, style: GoogleFonts.inter(
          color: active ? _Zal.lime : _Zal.muted,
          fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: .7,
        )),
      ),
    );
  }

  Widget _weekMiniStat(String label, String value, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(
          color: _Zal.muted, fontSize: 7, fontWeight: FontWeight.w900, letterSpacing: .7,
        )),
        const SizedBox(height: 6),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
          child: Text(value, style: GoogleFonts.manrope(
            color: accent, fontSize: 16, fontWeight: FontWeight.w900,
          )),
        ),
      ],
    );
  }
}

class _AnatomyEditorScreen extends StatefulWidget {
  final _AnatomyCalibration initial;
  final String? avatarImagePath;
  const _AnatomyEditorScreen({required this.initial, required this.avatarImagePath});

  @override
  State<_AnatomyEditorScreen> createState() => _AnatomyEditorScreenState();
}

class _AnatomyEditorScreenState extends State<_AnatomyEditorScreen> {
  late _AnatomyCalibration _value;
  bool _showBack = false;
  bool _faceMode = true;
  int _selected = 0;
  Offset? _dragStart;
  double? _startX;
  double? _startY;

  @override
  void initState() {
    super.initState();
    _value = _AnatomyCalibration.fromJson(widget.initial.exportJson());
  }

  List<int> get _visible => List.generate(_detailedMuscles.length, (i) => i)
      .where((i) => _detailedMuscles[i].back == _showBack).toList();

  Map<String, double> get _selectedValues => _value.muscle(_selected);

  void _updateFace(String key, double v) {
    setState(() {
      switch (key) {
        case 'x': _value.faceX = v; break;
        case 'y': _value.faceY = v; break;
        case 'width': _value.faceWidth = v; break;
        case 'height': _value.faceHeight = v; break;
        case 'zoom': _value.faceZoom = v; break;
        case 'photoX': _value.facePhotoX = v; break;
        case 'photoY': _value.facePhotoY = v; break;
      }
    });
  }

  void _updateMuscle(String key, double v) => setState(() => _selectedValues[key] = v);

  void _resetCurrent() {
    setState(() {
      if (_faceMode) {
        _value.faceX = .5; _value.faceY = .086; _value.faceWidth = .168;
        _value.faceHeight = .090; _value.faceZoom = 2.12;
        _value.facePhotoX = 0; _value.facePhotoY = 0;
      } else {
        _value.muscles.remove('$_selected');
      }
    });
  }

  Future<void> _export() async {
    await Clipboard.setData(ClipboardData(text: _value.exportJson()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('JSON скопирован. Отправь его в чат.')));
  }

  void _onDragStart(DragStartDetails details) {
    _dragStart = details.localPosition;
    if (_faceMode) {
      _startX = _value.faceX;
      _startY = _value.faceY;
    } else {
      _startX = _selectedValues['x'];
      _startY = _selectedValues['y'];
    }
  }

  void _onDragUpdate(DragUpdateDetails details, double width, double height) {
    if (_dragStart == null || _startX == null || _startY == null) return;
    final dx = details.localPosition.dx - _dragStart!.dx;
    final dy = details.localPosition.dy - _dragStart!.dy;
    setState(() {
      if (_faceMode) {
        _value.faceX = (_startX! + dx / width).clamp(.05, .95).toDouble();
        _value.faceY = (_startY! + dy / height).clamp(.02, .25).toDouble();
      } else {
        _selectedValues['x'] = (_startX! + dx * 480 / width).clamp(-180, 180).toDouble();
        _selectedValues['y'] = (_startY! + dy * 1024 / height).clamp(-220, 220).toDouble();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final selected = _detailedMuscles[_selected];
    return Scaffold(
      backgroundColor: _Zal.canvas,
      appBar: AppBar(
        backgroundColor: _Zal.canvas, foregroundColor: _Zal.ink, elevation: 0,
        title: Text('Редактор манекена', style: GoogleFonts.manrope(fontWeight: FontWeight.w800, fontSize: 18)),
        actions: [IconButton(tooltip: 'Экспорт JSON', onPressed: _export, icon: const Icon(Icons.data_object_rounded, color: _Zal.lime))],
      ),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 10), child: Row(children: [
          Expanded(child: _modeButton('ЛИЦО', _faceMode, () => setState(() => _faceMode = true))),
          const SizedBox(width: 8),
          Expanded(child: _modeButton('МЫШЦЫ', !_faceMode, () => setState(() => _faceMode = false))),
        ])),
        if (!_faceMode) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: Row(children: [
          _modeButton('СПЕРЕДИ', !_showBack, () => setState(() { _showBack = false; if (!_visible.contains(_selected)) _selected = _visible.first; })),
          const SizedBox(width: 7),
          _modeButton('СЗАДИ', _showBack, () => setState(() { _showBack = true; if (!_visible.contains(_selected)) _selected = _visible.first; })),
        ])),
        Expanded(child: LayoutBuilder(builder: (context, constraints) {
          final w = math.min(constraints.maxWidth - 24, 330.0).toDouble();
          final h = w * 1024 / (_showBack ? 490 : 480);
          final renderH = math.min(h, constraints.maxHeight).toDouble();
          return Center(child: SizedBox(width: w, height: renderH, child: GestureDetector(
            onPanStart: _onDragStart,
            onPanUpdate: (d) => _onDragUpdate(d, w, renderH),
            child: Stack(fit: StackFit.expand, children: [
              Image.asset(_showBack ? 'assets/images/zal_anatomy_back.png' : 'assets/images/zal_anatomy_front.png', fit: BoxFit.fill,
                  errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.accessibility_new_rounded, color: _Zal.muted, size: 150))),
              if (!_faceMode) CustomPaint(painter: _DetailedAnatomyPainter(
                values: const [], selectedIndex: _selected, showBack: _showBack,
                hasData: false, calibration: _value,
              )),
              if (_faceMode && !_showBack && widget.avatarImagePath != null && widget.avatarImagePath!.isNotEmpty)
                Positioned(
                  left: w * _value.faceX - w * _value.faceWidth / 2,
                  top: renderH * _value.faceY - renderH * _value.faceHeight / 2,
                  child: IgnorePointer(child: SizedBox(width: w * _value.faceWidth, height: renderH * _value.faceHeight,
                      child: ClipOval(child: Stack(fit: StackFit.expand, children: [
                        const ColoredBox(color: Color(0xFFB98270)),
                        Transform.translate(
                          offset: Offset(w * _value.facePhotoX * .12, renderH * _value.facePhotoY * .12),
                          child: Transform.scale(scale: _value.faceZoom, child: Image.file(
                            File(widget.avatarImagePath!), fit: BoxFit.cover,
                            alignment: const Alignment(0, -.20),
                            errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFFB98270)),
                          )),
                        ),
                      ])))),
                ),
              if (_faceMode) Positioned(left: w * _value.faceX - w * _value.faceWidth / 2, top: renderH * _value.faceY - renderH * _value.faceHeight / 2,
                  child: IgnorePointer(child: Container(width: w * _value.faceWidth, height: renderH * _value.faceHeight,
                      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _Zal.lime, width: 1.5))))),
              if (!_faceMode) Positioned(left: 0, right: 0, bottom: 4, child: Center(child: Text('Перетаскивай выбранную зону пальцем', style: GoogleFonts.inter(color: _Zal.lime, fontSize: 10, fontWeight: FontWeight.w700)))),
              if (_faceMode) Positioned(left: 0, right: 0, bottom: 4, child: Center(child: Text('Перетаскивай рамку лица пальцем', style: GoogleFonts.inter(color: _Zal.lime, fontSize: 10, fontWeight: FontWeight.w700)))),
            ]),
          )));
        })),
        if (!_faceMode) SizedBox(height: 48, child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12), children: [
          for (final index in visible) Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: ChoiceChip(
            label: Text(_detailedMuscles[index].shortName, style: const TextStyle(fontSize: 9)), selected: index == _selected,
            selectedColor: _detailedMuscles[index].color.withOpacity(.25), backgroundColor: _Zal.paper,
            labelStyle: TextStyle(color: index == _selected ? _detailedMuscles[index].color : _Zal.muted),
            onSelected: (_) => setState(() => _selected = index),
          )),
        ])),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .48),
          child: SingleChildScrollView(
            child: Container(color: _Zal.paper, padding: const EdgeInsets.fromLTRB(18, 12, 18, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(_faceMode ? 'ПАРАМЕТРЫ ЛИЦА' : selected.name.toUpperCase(), style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2))),
                TextButton(onPressed: _resetCurrent, child: const Text('Сбросить', style: TextStyle(color: _Zal.peach, fontSize: 11))) ]),
              if (_faceMode) ...[
                _editorSlider('Положение X', _value.faceX, .05, .95, (v) => _updateFace('x', v)),
                _editorSlider('Положение Y', _value.faceY, .02, .25, (v) => _updateFace('y', v)),
                _editorSlider('Ширина', _value.faceWidth, .06, .30, (v) => _updateFace('width', v)),
                _editorSlider('Высота', _value.faceHeight, .04, .18, (v) => _updateFace('height', v)),
                _editorSlider('Приближение фото', _value.faceZoom, 1, 4, (v) => _updateFace('zoom', v)),
                _editorSlider('Кадр фото X', _value.facePhotoX, -1, 1, (v) => _updateFace('photoX', v)),
                _editorSlider('Кадр фото Y', _value.facePhotoY, -1, 1, (v) => _updateFace('photoY', v)),
              ] else ...[
                _editorSlider('Смещение X', _selectedValues['x']!, -180, 180, (v) => _updateMuscle('x', v)),
                _editorSlider('Смещение Y', _selectedValues['y']!, -220, 220, (v) => _updateMuscle('y', v)),
                _editorSlider('Ширина', _selectedValues['sx']!, .45, 1.8, (v) => _updateMuscle('sx', v)),
                _editorSlider('Высота', _selectedValues['sy']!, .45, 1.8, (v) => _updateMuscle('sy', v)),
                _editorSlider('Поворот', _selectedValues['rotation']!, -35, 35, (v) => _updateMuscle('rotation', v)),
              ],
              const SizedBox(height: 5),
              Row(children: [Expanded(child: OutlinedButton(onPressed: _export, style: OutlinedButton.styleFrom(foregroundColor: _Zal.lime, side: const BorderSide(color: _Zal.lime)), child: const Text('ЭКСПОРТ JSON'))),
                const SizedBox(width: 10), Expanded(child: FilledButton(onPressed: () => Navigator.pop(context, _value), style: FilledButton.styleFrom(backgroundColor: _Zal.lime, foregroundColor: _Zal.canvas), child: const Text('СОХРАНИТЬ')))],
              ),
            ])),
          ),
        ),
      ])),
    );
  }

  Widget _modeButton(String text, bool active, VoidCallback onTap) => Expanded(child: GestureDetector(onTap: onTap, child: Container(
    padding: const EdgeInsets.symmetric(vertical: 10), alignment: Alignment.center,
    decoration: BoxDecoration(color: active ? _Zal.lime.withOpacity(.13) : _Zal.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: active ? _Zal.lime.withOpacity(.5) : _Zal.line)),
    child: Text(text, style: GoogleFonts.inter(color: active ? _Zal.lime : _Zal.muted, fontSize: 9, fontWeight: FontWeight.w900)),
  )));

  Widget _editorSlider(String label, double value, double min, double max, ValueChanged<double> onChanged) => Padding(
    padding: const EdgeInsets.only(bottom: 2), child: Row(children: [SizedBox(width: 112, child: Text(label, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 10, fontWeight: FontWeight.w600))),
    Expanded(child: Slider(value: value.clamp(min, max).toDouble(), min: min, max: max, onChanged: onChanged, activeColor: _Zal.lime, inactiveColor: _Zal.line)),
    SizedBox(width: 42, child: Text(value.toStringAsFixed(2), textAlign: TextAlign.end, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, fontFeatures: const []))),
  ]),
  );
}

class _DetailedAnatomyPainter extends CustomPainter {
  final List<double> values;
  final int selectedIndex;
  final bool showBack;
  final bool hasData;
  final _AnatomyCalibration calibration;

  _DetailedAnatomyPainter({
    required this.values,
    required this.selectedIndex,
    required this.showBack,
    required this.hasData,
    required this.calibration,
  });

  double _v(int i) =>
      i < values.length ? values[i].clamp(0.0, 1.0).toDouble() : 0.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / (showBack ? 490 : 480),
      size.height / 1024,
    );
    canvas.translate(3.0, -1.5);
    canvas.translate(240, 512);
    canvas.scale(.975, .982);
    canvas.translate(-240, -512);

    final zoneOccurrences = <int, int>{};

    void zone(int i, Path path) {
      final occurrence = zoneOccurrences[i] ?? 0;
      zoneOccurrences[i] = occurrence + 1;

      var dx = 0.0;
      var dy = 0.0;
      var sx = 1.0;
      var sy = 1.0;
      var pivot = const Offset(240, 512);

      // Микрокоррекция каждой области относительно исходного атласа 480×1024.
      switch (i) {
        case 0: // грудные — уже каждая половина, без сдвига к центру
          sx = .91;
          pivot = Offset(occurrence == 0 ? 165 : 315, 235);
          break;
        case 1: // передние дельты — чуть шире расставлены
          dx = occurrence == 0 ? -5 : 5;
          break;
        case 2: // бицепс на левой стороне изображения — к внешнему краю
          if (occurrence == 0) dx = -7;
          break;
        case 3: // предплечья компактнее по высоте, выше и шире расставлены
          dx = occurrence == 0 ? -13 : 13;
          dy = -15;
          sx = 1.08;
          sy = .72;
          pivot = Offset(occurrence == 0 ? 78 : 402, 470);
          break;
        case 4: // пресс немного выше
          dy = -6;
          sy = .96;
          pivot = const Offset(240, 380);
          break;
        case 5: // косые мышцы выше и компактнее
          dy = -6;
          sy = .94;
          pivot = Offset(occurrence == 0 ? 160 : 320, 380);
          break;
        case 8: // трапеции ниже по высоте, не заходят на всю верхнюю спину
          sy = .72;
          pivot = const Offset(240, 160);
          break;
        case 11: // трицепсы короче и немного выше
          dy = -6;
          sy = .82;
          pivot = Offset(occurrence == 0 ? 120 : 370, 320);
          break;
        case 13: // задний бицепс бедра справа по экрану — наружу
          if (occurrence == 1) dx = 8;
          dy = -2;
          sy = .94;
          pivot = Offset(occurrence == 0 ? 160 : 320, 620);
          break;
        case 14: // правая икра заметно правее
          if (occurrence == 1) dx = 13;
          dy = -2;
          sy = .95;
          pivot = Offset(occurrence == 0 ? 160 : 320, 800);
          break;
        case 15: // разгибатели спины уже и короче
          sx = .66;
          sy = .76;
          pivot = const Offset(240, 360);
          break;
      }

      final intensity = hasData ? _v(i) : 0.0;
      final active = selectedIndex == i;
      final color = _detailedMuscles[i].color;
      canvas.save();
      canvas.translate(dx, dy);
      canvas.translate(pivot.dx, pivot.dy);
      canvas.scale(sx, sy);
      canvas.translate(-pivot.dx, -pivot.dy);
      final adjustment = calibration.muscle(i);
      final center = path.getBounds().center;
      canvas.translate(center.dx + adjustment['x']!, center.dy + adjustment['y']!);
      canvas.rotate(adjustment['rotation']! * math.pi / 180);
      canvas.scale(adjustment['sx']!, adjustment['sy']!);
      canvas.translate(-center.dx, -center.dy);
      // Полупрозрачная заливка оставляет видимой исходную анатомическую фактуру.
      if (active) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withOpacity(.12 + intensity * .16)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
      canvas.drawPath(
        path,
        Paint()..color = color.withOpacity(active ? .28 : (hasData ? .07 + intensity * .13 : .018)),
      );
      if (active) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withOpacity(.92)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeJoin = StrokeJoin.round,
        );
      }
      canvas.restore();
    }

    Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);

    if (!showBack) {
      // Грудные мышцы — по контурам больших грудных, не заходят на дельты и центр груди.
      zone(0, Path()
        ..moveTo(111, 190)
        ..cubicTo(130, 171, 177, 174, 232, 198)
        ..cubicTo(235, 226, 225, 264, 204, 283)
        ..cubicTo(178, 291, 147, 278, 128, 254)
        ..cubicTo(116, 236, 110, 214, 111, 190)
        ..close());
      zone(0, Path()
        ..moveTo(248, 198)
        ..cubicTo(303, 174, 350, 171, 369, 190)
        ..cubicTo(370, 214, 364, 236, 352, 254)
        ..cubicTo(333, 278, 302, 291, 276, 283)
        ..cubicTo(255, 264, 245, 226, 248, 198)
        ..close());

      // Передние дельты — округлые плечевые «шапки».
      zone(1, Path()
        ..moveTo(103, 190)
        ..cubicTo(110, 170, 139, 164, 163, 181)
        ..cubicTo(174, 194, 172, 218, 157, 239)
        ..cubicTo(143, 251, 125, 253, 111, 238)
        ..cubicTo(99, 224, 96, 205, 103, 190)
        ..close());
      zone(1, Path()
        ..moveTo(317, 181)
        ..cubicTo(341, 164, 370, 170, 377, 190)
        ..cubicTo(384, 205, 381, 224, 369, 238)
        ..cubicTo(355, 253, 337, 251, 323, 239)
        ..cubicTo(308, 218, 306, 194, 317, 181)
        ..close());

      // Бицепсы — только передняя поверхность плеча до локтевого сгиба.
      zone(2, Path()
        ..moveTo(105, 247)
        ..cubicTo(119, 239, 143, 247, 151, 272)
        ..cubicTo(151, 309, 140, 347, 123, 374)
        ..cubicTo(105, 355, 91, 316, 91, 285)
        ..close());
      zone(2, Path()
        ..moveTo(329, 272)
        ..cubicTo(337, 247, 361, 239, 375, 247)
        ..lineTo(389, 285)
        ..cubicTo(389, 316, 375, 355, 357, 374)
        ..cubicTo(340, 347, 329, 309, 329, 272)
        ..close());

      // Предплечья — от локтя к запястью, не захватывая кисти.
      zone(3, Path()
        ..moveTo(91, 365)
        ..cubicTo(105, 374, 116, 393, 107, 430)
        ..lineTo(76, 535)
        ..cubicTo(69, 557, 59, 574, 51, 581)
        ..cubicTo(46, 535, 57, 451, 66, 405)
        ..close());
      zone(3, Path()
        ..moveTo(389, 365)
        ..cubicTo(375, 374, 364, 393, 373, 430)
        ..lineTo(404, 535)
        ..cubicTo(411, 557, 421, 574, 429, 581)
        ..cubicTo(434, 535, 423, 451, 414, 405)
        ..close());

      // Прямая мышца живота — центральный сегментированный блок.
      zone(4, Path()
        ..moveTo(185, 294)
        ..cubicTo(204, 286, 224, 291, 239, 299)
        ..cubicTo(256, 291, 276, 286, 295, 294)
        ..lineTo(293, 452)
        ..cubicTo(278, 469, 258, 477, 240, 479)
        ..cubicTo(222, 477, 202, 469, 187, 452)
        ..close());

      // Косые мышцы — узкие боковые пластины между прессом и боковой линией корпуса.
      zone(5, Path()
        ..moveTo(151, 300)
        ..cubicTo(166, 307, 180, 315, 188, 329)
        ..lineTo(185, 430)
        ..cubicTo(176, 452, 164, 466, 151, 473)
        ..cubicTo(139, 436, 137, 375, 151, 300)
        ..close());
      zone(5, Path()
        ..moveTo(329, 300)
        ..cubicTo(343, 375, 341, 436, 329, 473)
        ..cubicTo(316, 466, 304, 452, 295, 430)
        ..lineTo(292, 329)
        ..cubicTo(300, 315, 314, 307, 329, 300)
        ..close());

      // Квадрицепсы — отдельные передние массивы бедра.
      zone(6, Path()
        ..moveTo(145, 486)
        ..cubicTo(166, 476, 207, 483, 232, 504)
        ..cubicTo(231, 556, 224, 629, 211, 682)
        ..cubicTo(201, 714, 178, 728, 159, 702)
        ..cubicTo(140, 655, 133, 555, 145, 486)
        ..close());
      zone(6, Path()
        ..moveTo(248, 504)
        ..cubicTo(273, 483, 314, 476, 335, 486)
        ..cubicTo(347, 555, 340, 655, 321, 702)
        ..cubicTo(302, 728, 279, 714, 269, 682)
        ..cubicTo(256, 629, 249, 556, 248, 504)
        ..close());

      // Передняя/наружная часть голени — не захватывает колени и стопы.
      zone(7, Path()
        ..moveTo(151, 704)
        ..cubicTo(169, 717, 194, 720, 207, 752)
        ..cubicTo(205, 798, 194, 855, 184, 886)
        ..cubicTo(170, 899, 151, 881, 145, 847)
        ..cubicTo(136, 796, 138, 742, 151, 704)
        ..close());
      zone(7, Path()
        ..moveTo(273, 752)
        ..cubicTo(286, 720, 311, 717, 329, 704)
        ..cubicTo(342, 742, 344, 796, 335, 847)
        ..cubicTo(329, 881, 310, 899, 296, 886)
        ..cubicTo(286, 855, 275, 798, 273, 752)
        ..close());
    } else {
      // Трапеции: от основания шеи к верхним углам лопаток.
      zone(8, Path()
        ..moveTo(207, 105)
        ..cubicTo(218, 123, 228, 145, 240, 160)
        ..cubicTo(252, 145, 262, 123, 273, 105)
        ..cubicTo(300, 123, 329, 145, 348, 168)
        ..cubicTo(318, 181, 282, 195, 240, 207)
        ..cubicTo(198, 195, 162, 181, 132, 168)
        ..cubicTo(151, 145, 180, 123, 207, 105)
        ..close());

      // Задние дельты — поверхностные округлые участки плеч.
      zone(9, Path()
        ..moveTo(104, 183)
        ..cubicTo(117, 164, 143, 164, 162, 184)
        ..cubicTo(159, 213, 145, 239, 124, 250)
        ..cubicTo(105, 236, 96, 210, 104, 183)
        ..close());
      zone(9, Path()
        ..moveTo(328, 184)
        ..cubicTo(347, 164, 373, 164, 386, 183)
        ..cubicTo(394, 210, 385, 236, 366, 250)
        ..cubicTo(345, 239, 331, 213, 328, 184)
        ..close());

      // Широчайшие — широкие боковые пластины спины, не центральный позвоночник.
      zone(10, Path()
        ..moveTo(157, 241)
        ..cubicTo(177, 255, 202, 276, 222, 304)
        ..cubicTo(218, 351, 207, 407, 195, 451)
        ..cubicTo(171, 440, 150, 410, 137, 369)
        ..cubicTo(133, 324, 141, 278, 157, 241)
        ..close());
      zone(10, Path()
        ..moveTo(323, 241)
        ..cubicTo(339, 278, 347, 324, 343, 369)
        ..cubicTo(330, 410, 309, 440, 285, 451)
        ..cubicTo(273, 407, 262, 351, 258, 304)
        ..cubicTo(278, 276, 303, 255, 323, 241)
        ..close());

      // Трицепсы — задняя поверхность плеча от дельты до локтя.
      zone(11, Path()
        ..moveTo(104, 244)
        ..cubicTo(122, 240, 144, 251, 151, 279)
        ..cubicTo(153, 324, 139, 371, 119, 406)
        ..cubicTo(99, 385, 86, 335, 89, 291)
        ..close());
      zone(11, Path()
        ..moveTo(336, 279)
        ..cubicTo(343, 251, 365, 240, 382, 244)
        ..lineTo(397, 291)
        ..cubicTo(400, 335, 387, 385, 367, 406)
        ..cubicTo(347, 371, 333, 324, 336, 279)
        ..close());

      // Ягодичные — две отдельные ягодичные мышцы, граница проходит по центру.
      zone(12, Path()
        ..moveTo(151, 421)
        ..cubicTo(174, 408, 213, 416, 239, 440)
        ..lineTo(239, 535)
        ..cubicTo(211, 555, 177, 551, 153, 525)
        ..cubicTo(143, 492, 143, 452, 151, 421)
        ..close());
      zone(12, Path()
        ..moveTo(241, 440)
        ..cubicTo(267, 416, 306, 408, 329, 421)
        ..cubicTo(337, 452, 337, 492, 327, 525)
        ..cubicTo(303, 551, 269, 555, 241, 535)
        ..close());

      // Бицепсы бедра — задняя поверхность бедра от ягодичной складки к колену.
      zone(13, Path()
        ..moveTo(151, 535)
        ..cubicTo(174, 551, 207, 556, 231, 540)
        ..cubicTo(231, 591, 222, 665, 210, 710)
        ..cubicTo(196, 739, 174, 741, 159, 708)
        ..cubicTo(145, 658, 141, 584, 151, 535)
        ..close());
      zone(13, Path()
        ..moveTo(249, 540)
        ..cubicTo(273, 556, 306, 551, 329, 535)
        ..cubicTo(339, 584, 335, 658, 321, 708)
        ..cubicTo(306, 741, 284, 739, 270, 710)
        ..cubicTo(258, 665, 249, 591, 249, 540)
        ..close());

      // Икроножные — задняя поверхность голени.
      zone(14, Path()
        ..moveTo(151, 704)
        ..cubicTo(169, 716, 194, 720, 207, 752)
        ..cubicTo(205, 798, 194, 855, 184, 886)
        ..cubicTo(170, 899, 151, 881, 145, 847)
        ..cubicTo(136, 796, 138, 742, 151, 704)
        ..close());
      zone(14, Path()
        ..moveTo(273, 752)
        ..cubicTo(286, 720, 311, 716, 329, 704)
        ..cubicTo(342, 742, 344, 796, 335, 847)
        ..cubicTo(329, 881, 310, 899, 296, 886)
        ..cubicTo(286, 855, 275, 798, 273, 752)
        ..close());

      // Разгибатели спины — две узкие продольные полосы по обе стороны позвоночника.
      zone(15, Path()
        ..moveTo(218, 258)
        ..cubicTo(224, 286, 226, 333, 225, 389)
        ..cubicTo(223, 420, 217, 446, 208, 464)
        ..cubicTo(197, 445, 198, 407, 202, 367)
        ..cubicTo(205, 321, 208, 283, 218, 258)
        ..close());
      zone(15, Path()
        ..moveTo(262, 258)
        ..cubicTo(272, 283, 275, 321, 278, 367)
        ..cubicTo(282, 407, 283, 445, 272, 464)
        ..cubicTo(263, 446, 257, 420, 255, 389)
        ..cubicTo(254, 333, 256, 286, 262, 258)
        ..close());
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DetailedAnatomyPainter old) =>
      old.values != values ||
          old.selectedIndex != selectedIndex ||
          old.showBack != showBack ||
          old.hasData != hasData ||
          old.calibration.exportJson() != calibration.exportJson();
}

// ═════════════════════════════════════════════════════════
//  РАДАР — 8 осей (октагон), все силовые группы
// ═════════════════════════════════════════════════════════
class _TrainingDnaPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final List<double> volumes;
  final Color color;
  final bool hasData;

  _TrainingDnaPainter({
    required this.values,
    required this.labels,
    required this.volumes,
    required this.color,
    required this.hasData,
  });

  Offset _point(
      Offset center,
      double radius,
      double angle,
      double value,
      ) {
    return Offset(
      center.dx + math.cos(angle) * radius * value,
      center.dy + math.sin(angle) * radius * value,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final count = values.length;
    if (count < 3) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(
      size.width * 0.34,
      size.height * 0.32,
    );
    final labelRadius = radius + 34;
    final angles = List.generate(
      count,
          (i) => -math.pi / 2 + (2 * math.pi * i / count),
    );

    // 1) Мягкое внешнее свечение — «подушка» под радаром.
    final outerGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withOpacity(.22),
          color.withOpacity(.08),
          color.withOpacity(0),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(
        Rect.fromCircle(center: center, radius: radius * 1.3),
      );
    canvas.drawCircle(center, radius * 1.3, outerGlow);

    // 2) Концентрические уровни сетки.
    for (int ring = 1; ring <= 4; ring++) {
      final level = ring / 4;
      final path = Path();
      for (int i = 0; i < count; i++) {
        final p = _point(center, radius, angles[i], level);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      final isOuter = ring == 4;
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withOpacity(isOuter ? 0.16 : 0.07)
          ..style = PaintingStyle.stroke
          ..strokeWidth = isOuter ? 1.4 : 0.7,
      );
    }

    // 3) Радиальные оси.
    final axisPaint = Paint()
      ..color = Colors.white.withOpacity(0.09)
      ..strokeWidth = 0.7;
    for (final angle in angles) {
      final end = _point(center, radius, angle, 1);
      canvas.drawLine(center, end, axisPaint);
    }

    // 4) Точки данных и полигон.
    final points = List.generate(
      count,
          (i) => _point(
        center,
        radius,
        angles[i],
        values[i].clamp(0.0, 1.0).toDouble(),
      ),
    );
    final polygon = Path();
    for (int i = 0; i < points.length; i++) {
      if (i == 0) {
        polygon.moveTo(points[i].dx, points[i].dy);
      } else {
        polygon.lineTo(points[i].dx, points[i].dy);
      }
    }
    polygon.close();

    if (hasData) {
      // 5) Заливка — радиальный градиент.
      final fillPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 1,
          colors: [
            color.withOpacity(.45),
            color.withOpacity(.26),
            color.withOpacity(.09),
          ],
          stops: const [0, .55, 1],
        ).createShader(
          Rect.fromCircle(center: center, radius: radius),
        )
        ..style = PaintingStyle.fill;
      canvas.drawPath(polygon, fillPaint);

      // 6) Внутреннее свечение по контуру.
      canvas.drawPath(
        polygon,
        Paint()
          ..color = color.withOpacity(.14)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            9,
          ),
      );

      // 7) Чёткий контур.
      canvas.drawPath(
        polygon,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );

      // 8) Вершины — тройное кольцо.
      for (final p in points) {
        canvas.drawCircle(p, 8, Paint()..color = color.withOpacity(.18));
        canvas.drawCircle(p, 4.5, Paint()..color = color);
        canvas.drawCircle(p, 1.8, Paint()..color = Colors.white);
      }
    } else {
      canvas.drawPath(
        polygon,
        Paint()
          ..color = Colors.white.withOpacity(0.06)
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        polygon,
        Paint()
          ..color = Colors.white.withOpacity(0.12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      final placeholder = TextPainter(
        text: TextSpan(
          text: 'Проведи первую тренировку',
          style: TextStyle(
            color: Colors.white.withOpacity(0.52),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width * 0.6);
      placeholder.paint(
        canvas,
        Offset(
          center.dx - placeholder.width / 2,
          center.dy - 8,
        ),
      );
    }

    // 9) Подписи: имя + объём, выравнивание по направлению.
    for (int i = 0; i < count; i++) {
      final angle = angles[i];
      final dx = math.cos(angle);
      final labelCenter = Offset(
        center.dx + dx * labelRadius,
        center.dy + math.sin(angle) * labelRadius,
      );
      final labelWidth = math.min(96.0, size.width * 0.23);

      final namePainter = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w900,
            letterSpacing: .5,
            height: 1.05,
          ),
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
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 1,
      )..layout(maxWidth: labelWidth);

      TextAlign align;
      double left;
      if (dx > 0.3) {
        align = TextAlign.left;
        left = labelCenter.dx + 4;
      } else if (dx < -0.3) {
        align = TextAlign.right;
        left = labelCenter.dx - labelWidth - 4;
      } else {
        align = TextAlign.center;
        left = labelCenter.dx - labelWidth / 2;
      }

      namePainter.textAlign = align;
      volumePainter.textAlign = align;
      namePainter.layout(maxWidth: labelWidth);
      volumePainter.layout(maxWidth: labelWidth);

      final top = labelCenter.dy - 13;

      final bgRect = Rect.fromLTWH(
        left - 4,
        top - 2,
        labelWidth + 8,
        namePainter.height + volumePainter.height + 7,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bgRect, const Radius.circular(6)),
        Paint()
          ..color = Colors.black.withOpacity(.25)
          ..maskFilter = const MaskFilter.blur(
            BlurStyle.normal,
            4,
          ),
      );

      namePainter.paint(
        canvas,
        Offset(
          align == TextAlign.center
              ? left + (labelWidth - namePainter.width) / 2
              : left,
          top,
        ),
      );
      volumePainter.paint(
        canvas,
        Offset(
          align == TextAlign.center
              ? left + (labelWidth - volumePainter.width) / 2
              : left,
          top + namePainter.height + 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrainingDnaPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.volumes != volumes ||
        oldDelegate.hasData != hasData ||
        oldDelegate.color != color;
  }
}

// ═════════════════════════════════════════════════════════
//  ВСПОМОГАТЕЛЬНЫЕ КЛАССЫ
// ═════════════════════════════════════════════════════════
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
    if (source.startsWith('http://') ||
        source.startsWith('https://')) {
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

class _AchievementData {
  final String emoji;
  final String title;
  final String description;
  final Color color;
  const _AchievementData(
      this.emoji,
      this.title,
      this.description,
      this.color,
      );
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
      final t =
      (progress * particle.speed).clamp(0.0, 1.15).toDouble();
      final x = particle.x * size.width +
          particle.drift * t +
          math.sin(t * 8 + particle.rotation) * 13;
      final y =
          particle.y * size.height + t * size.height * 1.12;
      if (y < -30 || y > size.height + 30) continue;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(particle.rotation + particle.spin * t);
      final paint = Paint()
        ..color = particle.color.withOpacity(
          (1 - (progress * 0.75)).clamp(0.0, 1.0).toDouble(),
        );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: particle.width,
            height: particle.height,
          ),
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

class _WeeklyChartPainter extends CustomPainter {
  final List<double> values;

  const _WeeklyChartPainter(this.values);

  @override
  void paint(Canvas canvas, Size size) {
    const horizontalPadding = 6.0;
    const gap = 12.0;
    final count = values.length;
    if (count == 0) return;
    final maxValue =
    values.fold<double>(0, (a, b) => math.max(a, b).toDouble());
    final barWidth =
        (size.width - horizontalPadding * 2 - gap * (count - 1)) /
            count;
    final baseline = size.height - 4;
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.10)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, baseline),
      Offset(size.width, baseline),
      linePaint,
    );
    for (var i = 0; i < count; i++) {
      final value = values[i];
      final normalized = maxValue <= 0
          ? 0.035
          : (value / maxValue).clamp(0.035, 1.0).toDouble();
      final barHeight = (size.height - 15) * normalized;
      final x = horizontalPadding + i * (barWidth + gap);
      final rect = Rect.fromLTWH(
        x,
        baseline - barHeight,
        barWidth,
        barHeight,
      );
      final color = value <= 0
          ? Colors.white.withOpacity(0.10)
          : (i == DateTime.now().weekday - 1
          ? _Zal.peach
          : (value == maxValue ? _Zal.lime : _Zal.sage));
      final paint = Paint()..color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect,
          const Radius.circular(7),
        ),
        paint,
      );
      if (value > 0) {
        final dotPaint = Paint()
          ..color = Colors.white.withOpacity(0.66);
        canvas.drawCircle(
          Offset(x + barWidth / 2, baseline - barHeight - 6),
          2,
          dotPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyChartPainter oldDelegate) =>
      oldDelegate.values != values;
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
          Text(
            'Настроить Zal Life',
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Внешний вид экрана',
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 11,
            ),
          ),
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
          Text(
            'Фон главного экрана',
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${backgrounds.length} природных сюжетов',
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 10.5,
            ),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 18),
              gridDelegate:
              const SliverGridDelegateWithFixedCrossAxisCount(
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
                          fallback: const ColoredBox(
                            color: _Zal.forest2,
                          ),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Color(0xB9000000),
                              ],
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
                                child: Text(
                                  labels[index],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: _Zal.lime,
                                  size: 15,
                                ),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: _Zal.lime,
                                  width: 3,
                                ),
                                borderRadius:
                                BorderRadius.circular(15),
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

  const _SheetFrame({
    required this.child,
    required this.heightFactor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * heightFactor,
      decoration: const BoxDecoration(
        color: _Zal.canvas,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(30),
        ),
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
      decoration: BoxDecoration(
        color: _Zal.line,
        borderRadius: BorderRadius.circular(5),
      ),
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
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 12,
          ),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: _Zal.canvas,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: _Zal.lime, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: _Zal.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
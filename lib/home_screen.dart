// home_screen.dart
// Шаг 1: Базовый темный экран (Forest & Canvas).
// Названия и логика сохранены для обратной совместимости.
//
// СТРУКТУРА:
//   · Hero — фото до самого верха, скругление 30 снизу, метрики поверх фото
//   · 01 Сегодня — тренировка + питание в одном общем фоне, друг под другом
//   · 02 Мои цели — новый стильный и защищённый блок
//   · 03 Объём и регулярность
//   · 04 Серия + достижения и рекорды
//   · 05 Здоровье и знания · 06 Быстрый старт
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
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
import 'home_screen_style_selector.dart'; // Импорт для переключения

import 'package:zal_life/features/onboarding/onboarding_flow.dart';
import 'package:zal_life/features/onboarding/services/onboarding_commit.dart';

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
  if (key.contains('chest')) return const Color(0xFFE87979);
  if (key.contains('back') || key.contains('lat')) return const Color(0xFF6E9FE8);
  if (key.contains('leg') || key.contains('quad') || key.contains('glute')) return const Color(0xFF9B83D8);
  if (key.contains('shoulder') || key.contains('delt')) return const Color(0xFFE5A45F);
  if (key.contains('arm') || key.contains('bicep') || key.contains('tricep')) return const Color(0xFFDB83B5);
  if (key.contains('core') || key.contains('ab')) return const Color(0xFF62B9A0);
  return _Zal.limeDark;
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
  // Более светлые поверхности для «воздушных» блоков.
  static const paperLight = Color(0xFF1B2320);
  static const paperSoft = Color(0xFF222B27);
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
  StreamSubscription<AccelerometerEvent>? _sensorSubscription;
  bool? _weekGoalWasReached;
  String _profileName = 'Спортсмен';
  String _heroBackground = _heroBackgrounds[1];
  int _heroStyle = 0;
  double _tiltX = 0;
  double _tiltY = 0;
  // Разворачивание блока «Мои цели» — показываем все цели на месте,
  // а не уводим пользователя на отдельный экран.
  bool _expandedGoals = false;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1250))..forward();
    _confettiController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));
    _scrollController = ScrollController();
    _confettiParticles = _makeConfetti();
    _loadPreferences();
    _listenToMotion();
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
      _heroStyle = (prefs.getInt('hero_style') ?? 0).clamp(0, 11).toInt();
    });
  }

  @override
  void dispose() {
    _sensorSubscription?.cancel();
    _entranceController.dispose();
    _confettiController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<_ConfettiParticle> _makeConfetti() {
    final random = math.Random(73);
    const colors = [_Zal.lime, _Zal.peach, _Zal.rose, _Zal.blue, _Zal.yellow, _Zal.sage];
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

    return Scaffold(
      backgroundColor: _Zal.canvas,
      body: Stack(
        children: [
          SafeArea(
            top: false, bottom: false,
            child: RefreshIndicator(
              color: _Zal.forest, backgroundColor: _Zal.paper, displacement: 48,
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
        ],
      ),
    );
  }

  Widget _appear(double delay, Widget child) {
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
    final summary = nutrition.getSummaryForDate(DateTime.now());
    final weekly = _workoutsThisWeek(fitness, DateTime.now());
    final topInset = MediaQuery.paddingOf(context).top;

    Widget metric(String value, String label, Color accent) {
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.manrope(color: Colors.white, fontSize: 22, height: 1, fontWeight: FontWeight.w800, letterSpacing: -1.0,
                      shadows: [Shadow(color: Colors.black.withOpacity(0.45), blurRadius: 8)])),
              const SizedBox(height: 7),
              Row(children: [
                Container(width: 5, height: 5, decoration: BoxDecoration(color: accent, shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: accent.withOpacity(0.6), blurRadius: 6)])),
                const SizedBox(width: 6),
                Expanded(child: Text(label.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(color: Colors.white.withOpacity(0.74), fontSize: 8, fontWeight: FontWeight.w700, letterSpacing: .8))),
              ]),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
          child: GestureDetector(
            onTap: _openProfileScreen,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 322),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: _AppImage(path: _heroBackground, fit: BoxFit.cover, fallback: const ColoredBox(color: Color(0xFF1A2820))),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter, end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity(0.18),
                            Colors.black.withOpacity(0.42),
                            Colors.black.withOpacity(0.72),
                            Colors.black.withOpacity(0.90),
                          ],
                          stops: const [0.0, 0.42, 0.74, 1.0],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -40, top: 40,
                    child: IgnorePointer(
                      child: Container(
                        width: 220, height: 220,
                        decoration: BoxDecoration(shape: BoxShape.circle,
                            gradient: RadialGradient(colors: [_Zal.lime.withOpacity(0.10), Colors.transparent])),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(18, topInset + 12, 18, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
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
                                        letterSpacing: -1.8,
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
                                  ],
                                ),
                                const SizedBox(height: 6),
                                // Логотип приложения под надписью
                                Image.asset(
                                  'assets/images/ikonka6.jpg',
                                  height: 32, // Высота логотипа (можно изменить при необходимости)
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                                ),
                              ],
                            ),
                            const Spacer(),
                            Material(
                              color: Colors.black.withOpacity(0.3),
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _openSettings,
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: Icon(Icons.tune_rounded, color: Colors.white, size: 17),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 38), // Уменьшено с 46 до 38, чтобы компенсировать высоту логотипа
                        Text(_greeting().toUpperCase(), style: GoogleFonts.inter(color: Colors.white.withOpacity(0.72), fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1.6)),
                        const SizedBox(height: 4),
                        Text(_profileName, maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(color: Colors.white, fontSize: 31, height: 1, fontWeight: FontWeight.w800, letterSpacing: -1.3)),
                        const SizedBox(height: 9),
                        Text('СОЗДАЙ СЕБЯ', style: GoogleFonts.inter(color: Colors.white.withOpacity(0.76), fontSize: 8, fontWeight: FontWeight.w600, letterSpacing: .8)),
                        const SizedBox(height: 20),
                        // Метрики прямо поверх фотографии.
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.30),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white.withOpacity(0.14)),
                          ),
                          child: Row(children: [
                            metric('$weekly/7', 'Тренировки', _Zal.lime),
                            Container(width: 1, height: 34, color: Colors.white.withOpacity(0.16)),
                            metric('${summary.calories.round()}', 'Ккал сегодня', _Zal.rose),
                            Container(width: 1, height: 34, color: Colors.white.withOpacity(0.16)),
                            metric(_compactNumber(pedometer.steps), 'Шаги', _Zal.blue),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
      ],

    );
  }

  Widget _editorialAction(IconData icon, String label, VoidCallback onTap, bool filled) {
    final foreground = filled ? const Color(0xFF10160D) : _Zal.ink;
    return Material(
      color: filled ? _Zal.lime : _Zal.paper, borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: filled ? _Zal.lime : _Zal.line)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 8),
            Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(color: foreground, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .65))),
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
        themeLabel: 'Тёмная тема',
        backgroundName: _backgroundNames[_heroBackgrounds.indexOf(_heroBackground).clamp(0, 20).toInt()],
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'profile': await _openProfileScreen(); break;
      case 'theme': showHomeScreenStyleSelector(context); break;
      case 'background': await _chooseHeroBackground(); break;
      case 'background': await _chooseHeroBackground(); break;
      case 'redo_onboarding': await _redoOnboarding(); break;
    }
  }

  Future<void> _redoOnboarding() async {
    HapticFeedback.mediumImpact();
    final draft = await OnboardingCommit.draftFromCurrent(context);
    if (!mounted) return;
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: context.read<FitnessProvider>()),
            ChangeNotifierProvider.value(value: context.read<NutritionProvider>()),
            ChangeNotifierProvider.value(value: context.read<PedometerProvider>()),
            ChangeNotifierProvider.value(value: context.read<DayFeedProvider>()),
          ],
          child: OnboardingFlow(initialDraft: draft),
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      await _loadPreferences();
      HapticFeedback.lightImpact();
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
    setState(() {
      _profileName = result.name;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('profile_name', result.name);
    HapticFeedback.lightImpact();
  }

  Future<void> _chooseHeroStyle() async {
    final selected = await showModalBottomSheet<int>(
      context: context, backgroundColor: Colors.transparent, isScrollControlled: true,
      builder: (sheetContext) => _StylePickerSheet(selected: _heroStyle),
    );
    if (!mounted || selected == null || selected == _heroStyle) return;
    setState(() => _heroStyle = selected);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('hero_style', selected);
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
        // Заголовок секции — с обычными боковыми отступами.
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 30, 18, 17),
          child: _sectionHeaderRow(
            number: '01',
            title: 'Сегодня',
            subtitle: 'Тренировка и питание — один план',
            accent: _Zal.lime,
          ),
        ),
        // Общий фон — светлее и на всю ширину экрана.
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.paperSoft, _Zal.paperLight],
            ),
            border: Border(
              top: BorderSide(color: _Zal.line.withOpacity(0.55)),
              bottom: BorderSide(color: _Zal.line.withOpacity(0.55)),
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -50, top: -60,
                child: IgnorePointer(
                  child: Container(
                    width: 230, height: 230,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [_Zal.lime.withOpacity(0.10), Colors.transparent])),
                  ),
                ),
              ),
              Positioned(
                left: -60, bottom: -70,
                child: IgnorePointer(
                  child: Container(
                    width: 240, height: 240,
                    decoration: BoxDecoration(shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [_Zal.rose.withOpacity(0.09), Colors.transparent])),
                  ),
                ),
              ),
              Column(
                children: [
                  _workoutFocusCard(fitness),
                  const SizedBox(height: 12),
                  _nutritionTile(nutrition),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeaderRow({
    required String number,
    required String title,
    required String subtitle,
    required Color accent,
    String? action,
    VoidCallback? onAction,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(width: 3, height: 35, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                Text(number, style: GoogleFonts.inter(color: accent, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                const SizedBox(width: 8),
                Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 21, height: 1, fontWeight: FontWeight.w800, letterSpacing: -.7))),
              ]),
              const SizedBox(height: 5),
              Text(subtitle, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10, height: 1.2)),
            ],
          ),
        ),
        if (onAction != null && action != null)
          Material(
            color: _Zal.paper, borderRadius: BorderRadius.circular(30),
            child: InkWell(
              borderRadius: BorderRadius.circular(30), onTap: () { HapticFeedback.selectionClick(); onAction(); },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [Text(action, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 9, fontWeight: FontWeight.w700)), const SizedBox(width: 5), const Icon(Icons.arrow_outward_rounded, color: _Zal.muted, size: 12)]),
              ),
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
      try { activeProgram = fitness.programs.firstWhere((program) => program.id == session.programId); } catch (_) {}
    }

    late final String eyebrow;
    late final String title;
    late final String description;
    late final String buttonLabel;
    late final IconData icon;
    late final Color accent;
    late final VoidCallback onTap;

    if (session != null) {
      eyebrow = 'ПРОДОЛЖИТЬ ПУТЬ';
      title = activeProgram?.name ?? 'Активная тренировка';
      description = 'День ${session.currentDayIndex + 1}  ·  ${(_safeProgress(session.progressPercent) * 100).round()}% выполнено';
      buttonLabel = 'Продолжить';
      icon = Icons.play_arrow_rounded;
      accent = _Zal.lime;
      onTap = () {
        HapticFeedback.lightImpact();
        if (activeProgram == null) { _quickStartWorkout(fitness); return; }
        Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: ActiveProgramScreen(program: activeProgram!, isDark: false))));
      };
    } else if (wellbeing == null) {
      eyebrow = 'ПЕРЕД СТАРТОМ';
      title = 'Как ты сегодня?';
      description = 'Отметь самочувствие — подберём подходящую нагрузку';
      buttonLabel = 'Отметить состояние';
      icon = Icons.spa_rounded;
      accent = _Zal.sage;
      onTap = _openWellbeing;
    } else {
      eyebrow = 'ВРЕМЯ ДЛЯ СЕБЯ';
      title = 'Сделай сегодня сильнее';
      description = 'Собери короткую тренировку из любимых упражнений';
      buttonLabel = 'Начать тренировку';
      icon = Icons.bolt_rounded;
      accent = _Zal.lime;
      onTap = () => _quickStartWorkout(fitness);
    }

    final progress = session == null ? 0.0 : _safeProgress(session.progressPercent);

    // Фото — только у активной программы. Без сессии — чистая поверхность.
    final String? targetBg = activeProgram?.backgroundImage;
    final hasBg = targetBg != null && targetBg.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (hasBg)
            Positioned.fill(child: _AppImage(path: targetBg, fit: BoxFit.cover, fallback: ColoredBox(color: _Zal.canvas.withOpacity(0.55)))),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: hasBg
                    ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Colors.black.withOpacity(0.45), Colors.black.withOpacity(0.86)])
                    : null,
                color: hasBg ? null : _Zal.canvas.withOpacity(0.55),
              ),
            ),
          ),
          if (!hasBg)
            Positioned(right: -14, top: -38, child: Icon(icon, size: 168, color: Colors.white.withOpacity(0.045))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 33, height: 33,
                      decoration: BoxDecoration(color: accent.withOpacity(0.16), borderRadius: BorderRadius.circular(11)),
                      child: Icon(icon, color: accent, size: 19),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(eyebrow, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: accent, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.5))),
                    if (session != null)
                      Text('${(progress * 100).round()}%', style: GoogleFonts.manrope(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                  ],
                ),
                const SizedBox(height: 15),
                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.manrope(color: Colors.white, fontSize: 22, height: 1.08, fontWeight: FontWeight.w800, letterSpacing: -0.55)),
                const SizedBox(height: 6),
                Text(description, style: GoogleFonts.inter(color: Colors.white.withOpacity(0.69), fontSize: 12, height: 1.45)),
                if (session != null) ...[
                  const SizedBox(height: 14),
                  _ProgressTrack(value: progress, color: accent, trackColor: Colors.white.withOpacity(0.14), height: 6),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity, height: 46,
                  child: FilledButton.icon(
                    onPressed: () { HapticFeedback.selectionClick(); onTap(); },
                    icon: Icon(icon, size: 19),
                    label: Text(buttonLabel, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w800)),
                    style: FilledButton.styleFrom(
                      foregroundColor: _Zal.forest, backgroundColor: accent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nutritionTile(NutritionProvider nutrition) {
    final today = DateTime.now();
    final summary = nutrition.getSummaryForDate(today);
    final goals = nutrition.getGoalsForDate(today);
    final kcalGoal = goals.calories.toDouble();
    final kcal = summary.calories.toDouble();
    final kcalProgress = kcalGoal <= 0 ? 0.0 : _safeProgress(kcal / kcalGoal);
    final program = nutrition.activeProgram;

    if (program == null) {
      return Material(
        color: _Zal.canvas.withOpacity(0.55),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () { HapticFeedback.selectionClick(); _openProgramsHub(); },
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Row(
              children: [
                Container(width: 46, height: 46,
                    decoration: BoxDecoration(color: _Zal.rose.withOpacity(0.16), borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.restaurant_menu_rounded, color: _Zal.rose, size: 22)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ПИТАНИЕ', style: GoogleFonts.inter(color: _Zal.rose, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1.4)),
                  const SizedBox(height: 3),
                  Text('Создай программу питания', maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.manrope(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text('Настрой цели и следи за балансом дня', maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(color: Colors.white.withOpacity(0.6), fontSize: 10.5, height: 1.3)),
                ])),
                const SizedBox(width: 8),
                const Icon(Icons.arrow_forward_rounded, color: _Zal.rose, size: 18),
              ],
            ),
          ),
        ),
      );
    }

    final bg = program.backgroundImage;
    final hasBg = bg != null && bg.isNotEmpty;

    return GestureDetector(
      onTap: () { HapticFeedback.selectionClick(); _openPlanTracker(); },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (hasBg)
              Positioned.fill(child: _AppImage(path: bg, fit: BoxFit.cover, fallback: ColoredBox(color: _Zal.canvas.withOpacity(0.55)))),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: hasBg
                      ? LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                      colors: [Colors.black.withOpacity(0.5), Colors.black.withOpacity(0.88)])
                      : null,
                  color: hasBg ? null : _Zal.canvas.withOpacity(0.55),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 33, height: 33,
                        decoration: BoxDecoration(color: _Zal.rose.withOpacity(0.16), borderRadius: BorderRadius.circular(11)),
                        child: const Icon(Icons.restaurant_rounded, color: _Zal.rose, size: 18),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ПИТАНИЕ · ТВОЯ ПРОГРАММА', style: GoogleFonts.inter(color: _Zal.rose, fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                            const SizedBox(height: 2),
                            Text(program.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      const Icon(Icons.north_east_rounded, color: Colors.white70, size: 16),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${kcal.round()}', style: GoogleFonts.manrope(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800, height: 1)),
                            const SizedBox(height: 4),
                            Text('из ${kcalGoal.round()} ккал', style: GoogleFonts.inter(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Text(
                              kcal > kcalGoal ? 'Перебор на ${(kcal - kcalGoal).round()} ккал' : 'Осталось ${(kcalGoal - kcal).round().clamp(0, 999999)} ккал',
                              maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(color: _Zal.rose, fontSize: 11, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 9),
                            _ProgressTrack(value: kcalProgress, color: _Zal.rose, trackColor: Colors.white.withOpacity(0.18), height: 6),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      _ProgressRing(value: kcalProgress, size: 76, color: _Zal.rose, track: Colors.white.withOpacity(0.18), label: '${(kcalProgress * 100).round()}%'),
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
    return _SectionBlock(
      number: '02', title: 'Мои цели', subtitle: 'К чему ты идёшь', accent: _Zal.peach,
      action: targets.isEmpty ? 'Добавить' : null, onAction: _openTargets,
      children: [_goalsCard(fitness, targets)],
    );
  }

  Widget _goalsCard(FitnessProvider fitness, List<FitnessTarget> targets) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_Zal.paper, _Zal.canvas]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _Zal.line),
        boxShadow: [BoxShadow(color: _Zal.peach.withOpacity(0.04), blurRadius: 22, offset: const Offset(0, 10))],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30, top: -40,
            child: IgnorePointer(
              child: Container(
                width: 150, height: 150,
                decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [_Zal.peach.withOpacity(0.10), Colors.transparent])),
              ),
            ),
          ),
          if (targets.isEmpty)
            _goalsEmpty()
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const _TinyIcon(icon: Icons.flag_rounded, color: _Zal.peach, background: _Zal.peachSoft),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Активных целей: ${targets.length}', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, fontWeight: FontWeight.w700))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(color: _Zal.canvas, borderRadius: BorderRadius.circular(9), border: Border.all(color: _Zal.line)),
                      child: Text('ДО ${(targets.fold<double>(0, (m, t) => math.max(m, _safeProgress(t.progressPercent))) * 100).round()}%',
                          style: GoogleFonts.inter(color: _Zal.peach, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .6)),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                _goalFeatured(targets.first, fitness),
                // Показываем цели: если развёрнуто — все, иначе — до 3.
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
                      color: _Zal.canvas, borderRadius: BorderRadius.circular(11),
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
                              style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11, fontWeight: FontWeight.w800),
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
              ],
            ),
        ],
      ),
    );
  }

  Widget _goalsEmpty() {
    return Material(
      color: _Zal.canvas, borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () { HapticFeedback.selectionClick(); _openTargets(); },
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _Zal.peach.withOpacity(0.28)),
          ),
          child: Column(
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(color: _Zal.peachSoft, shape: BoxShape.circle, border: Border.all(color: _Zal.peach.withOpacity(0.3))),
                child: const Icon(Icons.flag_outlined, color: _Zal.peach, size: 26),
              ),
              const SizedBox(height: 12),
              Text('Поставь первую цель', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text('Жим 100 кг, 12 тренировок за месяц или минус 4 кг — цель превращает effort в результат',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11, height: 1.4)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(color: _Zal.peach, borderRadius: BorderRadius.circular(100)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_rounded, color: Color(0xFF2A1A10), size: 16),
                  const SizedBox(width: 6),
                  Text('Создать цель', style: GoogleFonts.inter(color: const Color(0xFF2A1A10), fontSize: 12, fontWeight: FontWeight.w900)),
                ]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  ({Exercise? exercise, String emoji, String name, Color accent, double progress, String typeLabel}) _goalMeta(FitnessTarget target) {
    Exercise? exercise;
    final exerciseId = target.exerciseId;
    if (exerciseId != null && exerciseId.isNotEmpty) {
      try { exercise = null; } catch (_) {}
    }
    final rawName = target.name.trim();
    return (
    exercise: exercise,
    emoji: _targetEmoji(target.type),
    name: rawName.isEmpty ? 'Личная цель' : rawName,
    accent: target.accentColor,
    progress: _safeProgress(target.progressPercent),
    typeLabel: _targetTypeLabel(target.type),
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
      color: accent.withOpacity(0.09), borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: FitnessTargetDetailsScreen(target: target, isDark: false))));
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withOpacity(0.32)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 68, height: 68,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 900),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, __) => CircularProgressIndicator(
                          value: v, strokeWidth: 6, strokeCap: StrokeCap.round,
                          backgroundColor: _Zal.line, valueColor: AlwaysStoppedAnimation(accent),
                        ),
                      ),
                    ),
                    Container(
                      width: 46, height: 46, clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(color: _Zal.canvas, shape: BoxShape.circle),
                      child: imagePath != null && imagePath.isNotEmpty
                          ? _AppImage(path: imagePath, fit: BoxFit.cover, fallback: Center(child: Text(emoji, style: const TextStyle(fontSize: 20))))
                          : Center(child: Text(emoji, style: const TextStyle(fontSize: 20))),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(color: accent.withOpacity(0.18), borderRadius: BorderRadius.circular(6)),
                        child: Text(done ? 'ВЫПОЛНЕНО' : 'ГЛАВНАЯ ЦЕЛЬ',
                            style: GoogleFonts.inter(color: accent, fontSize: 7.5, fontWeight: FontWeight.w900, letterSpacing: .8)),
                      ),
                      const SizedBox(width: 6),
                      Flexible(child: Text(_targetTypeLabel(target.type), maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9.5, fontWeight: FontWeight.w600))),
                    ]),
                    const SizedBox(height: 6),
                    Text(name, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 15.5, height: 1.15, fontWeight: FontWeight.w800, letterSpacing: -.3)),
                    const SizedBox(height: 9),
                    Row(children: [
                      Expanded(child: _ProgressTrack(value: progress, color: accent, trackColor: _Zal.line, height: 5)),
                      const SizedBox(width: 9),
                      Text('${(progress * 100).round()}%', style: GoogleFonts.manrope(color: accent, fontSize: 13, fontWeight: FontWeight.w900)),
                    ]),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(done ? Icons.verified_rounded : Icons.arrow_outward_rounded, color: done ? accent : _Zal.muted, size: 16),
            ],
          ),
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
      color: _Zal.canvas, borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: fitness, child: FitnessTargetDetailsScreen(target: target, isDark: false))));
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _Zal.line)),
          child: Row(
            children: [
              Container(
                width: 38, height: 38, clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(color: accent.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                child: imagePath != null && imagePath.isNotEmpty
                    ? _AppImage(path: imagePath, fit: BoxFit.cover, fallback: Center(child: Text(emoji, style: const TextStyle(fontSize: 17))))
                    : Center(child: Text(emoji, style: const TextStyle(fontSize: 17))),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    _ProgressTrack(value: progress, color: accent, trackColor: _Zal.line, height: 4),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text('${(progress * 100).round()}%', style: GoogleFonts.manrope(color: accent, fontSize: 12, fontWeight: FontWeight.w900)),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  03 · ОБЪЁМ И РЕГУЛЯРНОСТЬ
  // ═════════════════════════════════════════════════════════
  Widget _volumeSection(FitnessProvider fitness, Map<String, dynamic> stats) {
    final week = _weekDays(fitness, DateTime.now());
    return _SectionBlock(
      number: '03', title: 'Объём и регулярность', subtitle: 'Тоннаж по дням недели', accent: _Zal.limeDark,
      action: 'Журнал', onAction: _openWorkoutLog,
      children: [_weeklyAnalyticsCard(fitness, week, stats)],
    );
  }

  Widget _weeklyAnalyticsCard(FitnessProvider fitness, List<_WeekDay> week, Map<String, dynamic> stats) {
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
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_Zal.forest, _Zal.dark]),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: _Zal.line.withOpacity(0.5)),
        boxShadow: [BoxShadow(color: _Zal.lime.withOpacity(0.03), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20, top: -20,
            child: Container(
              width: 120, height: 120,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [_Zal.lime.withOpacity(0.08), Colors.transparent])),
            ),
          ),
          Positioned(
            left: -30, bottom: -30,
            child: Container(
              width: 150, height: 150,
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [_Zal.sage.withOpacity(0.06), Colors.transparent])),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _TinyIcon(icon: Icons.query_stats_rounded, color: _Zal.lime, background: Color(0x263DDC84)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('НЕДЕЛЬНЫЙ ОТЧЁТ', style: GoogleFonts.inter(color: Colors.white.withOpacity(0.48), fontSize: 8.5, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                        const SizedBox(height: 2),
                        Text('Тоннаж по дням', style: GoogleFonts.manrope(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  if (streak > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
                      child: Text('🔥 $streak', style: GoogleFonts.inter(color: _Zal.peach, fontSize: 11, fontWeight: FontWeight.w800)),
                    ),
                ],
              ),
              const SizedBox(height: 17),
              if (!hasData)
                _analyticsEmpty()
              else ...[
                Row(
                  children: [
                    Expanded(child: _DarkMetric(value: '${_compactVolume(totalVolume)} кг', label: 'ТОННАЖ', icon: '↗', color: _Zal.lime)),
                    const SizedBox(width: 8),
                    Expanded(child: _DarkMetric(value: '${_compactVolume(average)} кг', label: 'СРЕДНЕЕ / ДЕНЬ', icon: '∿', color: _Zal.blue)),
                    const SizedBox(width: 8),
                    Expanded(child: _DarkMetric(value: '$activeDays / 7', label: 'АКТИВНЫЕ ДНИ', icon: '◷', color: _Zal.peach)),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(height: 128, width: double.infinity, child: CustomPaint(painter: _WeeklyChartPainter(week.map((day) => day.volume).toList()))),
                const SizedBox(height: 9),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(7, (i) => Text(labels[i], style: GoogleFonts.inter(color: i == DateTime.now().weekday - 1 ? _Zal.lime : Colors.white.withOpacity(0.43), fontSize: 8, fontWeight: FontWeight.w800))),
                ),
                const SizedBox(height: 15),
                Container(height: 1, color: Colors.white.withOpacity(0.09)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.emoji_events_rounded, color: _Zal.yellow, size: 16),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        bestIndex >= 0 ? 'Лучший день: ${labels[bestIndex]} · ${_compactVolume(bestVolume)} кг' : 'Продолжай — здесь появится твой лучший день',
                        style: GoogleFonts.inter(color: Colors.white.withOpacity(0.78), fontSize: 10, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text('$streak дн. серия', style: GoogleFonts.inter(color: _Zal.peach, fontSize: 9, fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _analyticsEmpty() {
    return Container(
      width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 15),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.045), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withOpacity(0.07))),
      child: Column(
        children: [
          Icon(Icons.insights_rounded, color: _Zal.lime.withOpacity(0.8), size: 27),
          const SizedBox(height: 8),
          Text('Пока нет данных для графика', style: GoogleFonts.inter(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('Проведи первую тренировку — и мы покажем динамику', textAlign: TextAlign.center, style: GoogleFonts.inter(color: Colors.white.withOpacity(0.52), fontSize: 10, height: 1.4)),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  04 · СЕРИЯ + НАГРАДЫ
  // ═════════════════════════════════════════════════════════
  Widget _streakSection(FitnessProvider fitness, Map<String, dynamic> stats) {
    final week = _weekDays(fitness, DateTime.now());
    final badges = _earnedBadges(stats);
    final records = _personalRecords(fitness, stats);
    return _SectionBlock(
      number: '04', title: 'Серия', subtitle: 'Ритм, который держит форму', accent: _Zal.peach,
      action: 'Прогресс', onAction: _openProgress,
      children: [
        _streakCard(
          stats,
          week,
          context.watch<FitnessProvider>(),
        ),
        if (badges.isNotEmpty) ...[const SizedBox(height: 17), _horizontalTagList('ДОСТИЖЕНИЯ', badges)],
        if (records.isNotEmpty) ...[const SizedBox(height: 17), _horizontalTagList('ЛИЧНЫЕ РЕКОРДЫ', records)],
      ],
    );
  }

  Widget _streakCard(
      Map<String, dynamic> stats,
      List<_WeekDay> week,
      FitnessProvider fitness,
      ) {
    final streak = _statInt(stats, 'currentStreak');
    final workouts = week.fold<int>(
      0,
          (sum, day) => sum + day.workouts,
    );
    final activeDays = week.where((day) => day.workouts > 0).length;
    final muscleData = fitness.getTonnageByMuscle();

    // Отфильтровываем «Кардио», «Гибкость», «Всё тело», «Пресс» и «Косые» —
    // по ним нет весов, и они только размывают радар.
    final allMuscles = MuscleGroup.values.where(_isStrengthMuscle).toList();

    final muscleVolumes = allMuscles.map((group) {
      return muscleData[group]?.totalVolume ?? 0.0;
    }).toList();
    final maxVolume = muscleVolumes.isEmpty
        ? 0.0
        : muscleVolumes.reduce((a, b) => a > b ? a : b);
    final activeMuscles = allMuscles.where((group) {
      return (muscleData[group]?.totalVolume ?? 0) > 0;
    }).toList()
      ..sort((a, b) {
        final av = muscleData[a]?.totalVolume ?? 0;
        final bv = muscleData[b]?.totalVolume ?? 0;
        return bv.compareTo(av);
      });
    final totalSets = activeMuscles.fold<int>(
      0,
          (sum, group) => sum + (muscleData[group]?.totalSets ?? 0),
    );
    final radarValues = muscleVolumes.map((volume) {
      if (maxVolume <= 0) return 0.0;
      return (volume / maxVolume).clamp(0.0, 1.0).toDouble();
    }).toList();
    final radarLabels = allMuscles.map((group) {
      return group.displayName;
    }).toList();

    String formatVolume(double value) {
      if (value >= 1000000) {
        return '${(value / 1000000).toStringAsFixed(2)} млн кг';
      }
      if (value >= 10000) {
        return '${(value / 1000).toStringAsFixed(1)} т';
      }
      if (value >= 1000) {
        return '${(value / 1000).toStringAsFixed(2)} т';
      }
      return '${value.toStringAsFixed(0)} кг';
    }

    final strongestMuscle = activeMuscles.isNotEmpty
        ? activeMuscles.first.displayName
        : '—';
    final totalVolume = activeMuscles.fold<double>(
      0,
          (sum, group) => sum + (muscleData[group]?.totalVolume ?? 0),
    );

    final muscleColors = [
      _Zal.peach,
      const Color(0xFFD4FF83),
      const Color(0xFF8EB8FF),
      const Color(0xFFC5A6FF),
      const Color(0xFF8CD9B4),
      const Color(0xFFFFD18B),
    ];

    Color muscleColor(int index) {
      return muscleColors[index % muscleColors.length];
    }

    return _PressCard(
      onTap: _openProgress,
      color: _Zal.peachSoft,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _Zal.peach.withOpacity(.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.biotech_rounded,
                    color: _Zal.peach,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TRAINING DNA',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                          color: _Zal.muted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'ДНК тренировок',
                        style: GoogleFonts.manrope(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: _Zal.ink,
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
                    color: _Zal.peach.withOpacity(.10),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Text(
                    '${allMuscles.length} ГРУПП',
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: _Zal.peach,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          // RADAR SECTION
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MUSCLE INTELLIGENCE',
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                          color: _Zal.muted,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Карта мышечной нагрузки',
                        style: GoogleFonts.manrope(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _Zal.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  'LIFETIME',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                    color: _Zal.muted.withOpacity(.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // LARGE RADAR
          if (allMuscles.isNotEmpty)
            SizedBox(
              width: double.infinity,
              height: 430,
              child: CustomPaint(
                painter: _TrainingDnaPainter(
                  values: radarValues,
                  labels: radarLabels,
                  volumes: muscleVolumes,
                  color: _Zal.peach,
                  gridColor: _Zal.muted.withOpacity(.16),
                  textColor: _Zal.ink,
                  mutedColor: _Zal.muted,
                ),
              ),
            )
          else
            const SizedBox(
              height: 220,
              child: Center(
                child: Text('Пока нет данных о мышечных группах'),
              ),
            ),
          // LEGEND
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _Zal.peach,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  'ОТНОСИТЕЛЬНЫЙ ТОННАЖ',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                    color: _Zal.muted,
                  ),
                ),
                const Spacer(),
                Text(
                  'МАКСИМУМ = 100%',
                  style: GoogleFonts.inter(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .7,
                    color: _Zal.muted.withOpacity(.65),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // SUMMARY METRICS
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 14,
              ),
              decoration: BoxDecoration(
                color: _Zal.canvas.withOpacity(.55),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: _Zal.muted.withOpacity(.10),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _dnaMetric(
                      'ГРУППЫ',
                      '${activeMuscles.length}/${allMuscles.length}',
                      Icons.bubble_chart_rounded,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 34,
                    color: _Zal.muted.withOpacity(.15),
                  ),
                  Expanded(
                    child: _dnaMetric(
                      'ОБЩИЙ ОБЪЁМ',
                      formatVolume(totalVolume),
                      Icons.monitor_weight_outlined,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 34,
                    color: _Zal.muted.withOpacity(.15),
                  ),
                  Expanded(
                    child: _dnaMetric(
                      'ЛИДЕР',
                      strongestMuscle,
                      Icons.trending_up_rounded,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          // COLLAPSIBLE ANALYTICS
          Theme(
            data: Theme.of(context).copyWith(
              dividerColor: Colors.transparent,
            ),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 20),
              childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              collapsedIconColor: _Zal.muted,
              iconColor: _Zal.peach,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              collapsedShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'ПОДРОБНАЯ АНАЛИТИКА',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                  color: _Zal.ink,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Мышцы, тоннаж и тренировочная активность',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    color: _Zal.muted,
                  ),
                ),
              ),
              children: [
                // MUSCLE LIST
                Row(
                  children: [
                    Text(
                      'МЫШЕЧНЫЕ ГРУППЫ',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: _Zal.muted,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${activeMuscles.length} АКТИВНЫХ',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: _Zal.peach,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                if (activeMuscles.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'Данные появятся после выполнения упражнений',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: _Zal.muted,
                      ),
                    ),
                  )
                else
                  ...activeMuscles.asMap().entries.map((entry) {
                    final index = entry.key;
                    final group = entry.value;
                    final info = muscleData[group];
                    final volume = info?.totalVolume ?? 0.0;
                    final sets = info?.totalSets ?? 0;
                    final ratio = maxVolume > 0
                        ? (volume / maxVolume).clamp(0.0, 1.0)
                        : 0.0;
                    final color = muscleColor(index);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 15),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  group.displayName,
                                  style: GoogleFonts.manrope(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: _Zal.ink,
                                  ),
                                ),
                              ),
                              Text(
                                formatVolume(volume),
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: _Zal.ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Stack(
                              children: [
                                Container(
                                  height: 5,
                                  width: double.infinity,
                                  color: _Zal.muted.withOpacity(.10),
                                ),
                                FractionallySizedBox(
                                  widthFactor: ratio.toDouble(),
                                  child: Container(
                                    height: 5,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      gradient: LinearGradient(
                                        colors: [
                                          color.withOpacity(.55),
                                          color,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Text(
                                '$sets подходов',
                                style: GoogleFonts.inter(
                                  fontSize: 9,
                                  color: _Zal.muted,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${(ratio * 100).round()}% от максимума',
                                style: GoogleFonts.inter(
                                  fontSize: 9,
                                  color: _Zal.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                const SizedBox(height: 5),
                // WEEKLY ACTIVITY
                Divider(
                  color: _Zal.muted.withOpacity(.14),
                  height: 25,
                ),
                Row(
                  children: [
                    Text(
                      'НЕДЕЛЬНАЯ АКТИВНОСТЬ',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: _Zal.muted,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '$activeDays / 7 ДНЕЙ',
                      style: GoogleFonts.inter(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: _Zal.peach,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _dnaMetric(
                        'ТРЕНИРОВКИ',
                        '$workouts',
                        Icons.fitness_center_rounded,
                      ),
                    ),
                    Expanded(
                      child: _dnaMetric(
                        'АКТИВНЫЕ ДНИ',
                        '$activeDays',
                        Icons.calendar_month_rounded,
                      ),
                    ),
                    Expanded(
                      child: _dnaMetric(
                        'СЕРИЯ',
                        '$streak',
                        Icons.local_fire_department_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                // WEEK STRIP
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
                                    color: isActive
                                        ? _Zal.peach
                                        : _Zal.muted.withOpacity(.13),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  weekLabels[index % weekLabels.length],
                                  style: GoogleFonts.inter(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: isActive ? _Zal.ink : _Zal.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
                const SizedBox(height: 18),
                // TOTAL SETS
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _Zal.peach.withOpacity(.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _Zal.peach.withOpacity(.15),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.layers_rounded,
                        color: _Zal.peach,
                        size: 19,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Всего подходов по активным группам',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: _Zal.ink,
                          ),
                        ),
                      ),
                      Text(
                        '$totalSets',
                        style: GoogleFonts.manrope(
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                          color: _Zal.peach,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Особенность расчёта: если упражнение задействует несколько мышечных групп, его тоннаж учитывается в каждой из них. Поэтому сумма тоннажа по всем мышцам может превышать общий тоннаж тренировок.',
                  style: GoogleFonts.inter(
                    fontSize: 9,
                    height: 1.5,
                    color: _Zal.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dnaMetric(
      String label,
      String value,
      IconData icon,
      ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          icon,
          size: 14,
          color: _Zal.peach,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: _Zal.ink,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 8,
            fontWeight: FontWeight.w700,
            letterSpacing: .5,
            color: _Zal.muted,
          ),
        ),
      ],
    );
  }

  List<_AchievementData> _earnedBadges(Map<String, dynamic> stats) {
    final workouts = _statInt(stats, 'totalWorkouts');
    final streak = _statInt(stats, 'currentStreak');
    final volume = _statDouble(stats, 'totalVolume');
    final result = <_AchievementData>[];
    if (workouts >= 1) result.add(const _AchievementData('🏅', 'Первый шаг', 'Первая тренировка', _Zal.peach));
    if (streak >= 7) result.add(const _AchievementData('🔥', 'Неделя', '7 дней подряд', _Zal.rose));
    if (workouts >= 10) result.add(const _AchievementData('💪', 'Десятка', '10 тренировок', _Zal.limeDark));
    if (volume >= 1000) result.add(const _AchievementData('⚡', 'Тонна', '1 000 кг объёма', _Zal.yellow));
    if (streak >= 30) result.add(const _AchievementData('👑', 'Месяц', '30 дней подряд', _Zal.sage));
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(left: 2, bottom: 9), child: Text(title, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4))),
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
                  decoration: BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.circular(16), border: Border.all(color: _Zal.line)),
                  child: Row(
                    children: [
                      Text(item.emoji, style: const TextStyle(fontSize: 23)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Text(item.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, height: 1.25)),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              final record = item as _RecordData;
              return Container(
                width: 142, padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.circular(16), border: Border.all(color: _Zal.line)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(children: [Text(record.emoji, style: const TextStyle(fontSize: 15)), const SizedBox(width: 6), Expanded(child: Text(record.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 17, fontWeight: FontWeight.w800))) ]),
                    const SizedBox(height: 3),
                    Text(record.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w600)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  05 · ЗДОРОВЬЕ И ЗНАНИЯ
  // ═════════════════════════════════════════════════════════
  Widget _wellnessSection(WellnessProvider wellness, NutritionProvider nutrition) {
    return _SectionBlock(
      number: '05', title: 'Здоровье и знания', subtitle: 'Забота о себе — не только тренировки', accent: _Zal.sage,
      action: 'База знаний', onAction: _openKnowledge,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SeasonVineCard(
            wellness: wellness, nutrition: nutrition,
            scale: (MediaQuery.sizeOf(context).width / 390).clamp(0.85, 1.2).toDouble(),
            onOpenKnowledge: _openKnowledge,
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  06 · БЫСТРЫЙ СТАРТ
  // ═════════════════════════════════════════════════════════
  Widget _quickStartSection(FitnessProvider fitness) {
    final actions = <_QuickActionData>[
      _QuickActionData(Icons.bolt_rounded, 'Старт', _Zal.limeDark, () => _quickStartWorkout(fitness)),
      _QuickActionData(Icons.history_rounded, 'Журнал', _Zal.peach, _openWorkoutLog),
      _QuickActionData(Icons.fitness_center_rounded, 'База', _Zal.sage, _openExerciseLibrary),
      _QuickActionData(Icons.spa_rounded, 'Настрой', _Zal.rose, _openWellbeing),
      _QuickActionData(Icons.flag_rounded, 'Цели', _Zal.yellow, _openTargets),
    ];
    return _SectionBlock(
      number: '06', title: 'Быстрый старт', subtitle: 'Нужное — в одно касание', accent: _Zal.peach,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 14),
          decoration: BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.circular(23), border: Border.all(color: _Zal.line)),
          child: Row(
            children: actions.map((action) => Expanded(
              child: InkWell(
                onTap: () { HapticFeedback.selectionClick(); action.onTap(); },
                borderRadius: BorderRadius.circular(15),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 46, height: 46, decoration: BoxDecoration(color: action.color.withOpacity(0.14), borderRadius: BorderRadius.circular(15)), child: Icon(action.icon, color: action.color, size: 21)),
                      const SizedBox(height: 7),
                      Text(action.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 9, fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            )).toList(),
          ),
        ),
      ],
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
                  child: Column(
                    children: [
                      Container(width: 38, height: 4, decoration: BoxDecoration(color: _Zal.line, borderRadius: BorderRadius.circular(5))),
                      const SizedBox(height: 17),
                      Row(
                        children: [
                          Container(width: 43, height: 43, decoration: BoxDecoration(color: _Zal.lime.withOpacity(0.35), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.bolt_rounded, color: _Zal.forest, size: 23)),
                          const SizedBox(width: 11),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Быстрая тренировка', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 18, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 2),
                            Text('Выбери упражнения для своей сессии', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                          ])),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(color: _Zal.paper, borderRadius: BorderRadius.circular(20)),
                            child: Text('${selectedExercises.length} выбрано', style: GoogleFonts.inter(color: _Zal.limeDark, fontSize: 10, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: searchController, onChanged: (_) => setSheetState(() {}),
                        style: GoogleFonts.inter(color: _Zal.ink, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Найти упражнение…', hintStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: 12),
                          prefixIcon: const Icon(Icons.search_rounded, color: _Zal.muted, size: 20),
                          suffixIcon: searchController.text.isEmpty ? null : IconButton(
                            tooltip: 'Очистить поиск', onPressed: () { searchController.clear(); setSheetState(() {}); HapticFeedback.selectionClick(); },
                            icon: const Icon(Icons.close_rounded, color: _Zal.muted, size: 18),
                          ),
                          filled: true, fillColor: _Zal.paper, contentPadding: const EdgeInsets.symmetric(vertical: 13),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: _Zal.line)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: _Zal.limeDark, width: 1.3)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(child: Text('Упражнения не найдены', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 12)))
                            : ListView.separated(
                          physics: const BouncingScrollPhysics(), padding: const EdgeInsets.only(bottom: 105),
                          itemCount: filtered.length, separatorBuilder: (_, __) => const SizedBox(height: 7),
                          itemBuilder: (context, index) {
                            final exercise = filtered[index];
                            final isSelected = selectedExercises.any((item) => item.id == exercise.id);
                            final muscleColor = exercise.muscleGroups.isNotEmpty ? _muscleGroupColor(exercise.muscleGroups.first) : _Zal.limeDark;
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
                                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: isSelected ? _Zal.limeDark.withOpacity(0.6) : _Zal.line, width: isSelected ? 1.3 : 0.8)),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46, height: 46, clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(color: muscleColor.withOpacity(0.13), borderRadius: BorderRadius.circular(13)),
                                        child: imagePath != null && imagePath.isNotEmpty
                                            ? _AppImage(path: imagePath, fit: BoxFit.cover, fallback: Center(child: Text(_exerciseEmoji(exercise.exerciseType), style: const TextStyle(fontSize: 21))))
                                            : Center(child: Text(_exerciseEmoji(exercise.exerciseType), style: const TextStyle(fontSize: 21))),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(child: Text(exercise.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w700))),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 28, height: 28, decoration: BoxDecoration(color: isSelected ? _Zal.lime : _Zal.canvas, shape: BoxShape.circle),
                                        child: Icon(isSelected ? Icons.check_rounded : Icons.add_rounded, color: isSelected ? _Zal.forest : _Zal.muted, size: 18),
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
                            backgroundColor: _Zal.lime, disabledBackgroundColor: _Zal.dark, foregroundColor: _Zal.forest, disabledForegroundColor: _Zal.muted,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.play_arrow_rounded, size: 20),
                              const SizedBox(width: 7),
                              Text(selectedExercises.isEmpty ? 'Добавь упражнения' : 'НАЧАТЬ · ${selectedExercises.length}', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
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

  // ═════════════════════════════════════════════════════════
  //  НАВИГАЦИЯ — только в отдельные экраны, не во вкладки
  // ═════════════════════════════════════════════════════════
  void _openKnowledge() {
    HapticFeedback.selectionClick();
    Navigator.push(context, MaterialPageRoute(builder: (_) => MultiProvider(providers: [ChangeNotifierProvider.value(value: context.read<WellnessProvider>()), ChangeNotifierProvider.value(value: context.read<NutritionProvider>())], child: const KnowledgeScreen())));
  }

  void _openShoppingMode(NutritionProvider nutrition) {
    HapticFeedback.selectionClick();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: nutrition, child: const ShoppingModeScreen())));
  }

  void _openAddPantry(NutritionProvider nutrition) {
    HapticFeedback.selectionClick();
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: nutrition, child: const AddPantryScreen())));
  }

  void _openWorkoutLog() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const WorkoutLogScreen(isDark: true))));

  void _openTargets() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const FitnessTargetsScreen(isDark: true))));

  void _openExerciseLibrary() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const ExerciseLibraryScreen(isDark: true))));

  void _openWellbeing() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const WellbeingScreen(isDark: true))));

  void _openProgress() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<FitnessProvider>(), child: const ProgressScreen(isDark: true))));

  void _openProgramsHub() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<NutritionProvider>(), child: const ProgramsHubScreen())));

  void _openPlanTracker() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChangeNotifierProvider.value(value: context.read<NutritionProvider>(), child: const PlanTrackerScreen())));
}

class _SectionBlock extends StatelessWidget {
  final String number; final String title; final String subtitle; final Color accent;
  final String? action; final VoidCallback? onAction; final List<Widget> children;
  const _SectionBlock({required this.number, required this.title, required this.subtitle, required this.accent, this.action, this.onAction, required this.children});

  @override
  Widget build(BuildContext context) {
    final callback = onAction; final actionLabel = action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(width: 3, height: 35, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                      Text(number, style: GoogleFonts.inter(color: accent, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                      const SizedBox(width: 8),
                      Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 21, height: 1, fontWeight: FontWeight.w800, letterSpacing: -.7))),
                    ]),
                    const SizedBox(height: 5),
                    Text(subtitle, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10, height: 1.2)),
                  ],
                ),
              ),
              if (callback != null && actionLabel != null)
                Material(
                  color: _Zal.paper, borderRadius: BorderRadius.circular(30),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30), onTap: () { HapticFeedback.selectionClick(); callback(); },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [Text(actionLabel, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 9, fontWeight: FontWeight.w700)), const SizedBox(width: 5), const Icon(Icons.arrow_outward_rounded, color: _Zal.muted, size: 12)]),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 17), ...children,
        ],
      ),
    );
  }
}

class _PressCard extends StatelessWidget {
  final Widget child; final VoidCallback? onTap; final Color color; final EdgeInsets padding;
  const _PressCard({required this.child, this.onTap, this.color = _Zal.paper, this.padding = const EdgeInsets.all(14)});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color, borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap == null ? null : () { HapticFeedback.selectionClick(); onTap!(); },
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20), border: Border.all(color: _Zal.line, width: 1)),
          child: child,
        ),
      ),
    );
  }
}

class _ProgressTrack extends StatelessWidget {
  final double value; final Color color; final Color trackColor; final double height;
  const _ProgressTrack({required this.value, required this.color, required this.trackColor, this.height = 6});

  @override
  Widget build(BuildContext context) {
    final progress = _safeProgress(value);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: trackColor)),
              AnimatedContainer(
                duration: const Duration(milliseconds: 750), curve: Curves.easeOutCubic,
                width: constraints.maxWidth * progress,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(99)),
              ),
              if (progress > 0.025)
                Positioned(
                  left: (constraints.maxWidth * progress - height * 0.72).clamp(0.0, constraints.maxWidth).toDouble(),
                  top: height * 0.16,
                  child: Container(width: height * 0.68, height: height * 0.68, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double value; final double size; final Color color; final Color track; final String label;
  const _ProgressRing({required this.value, required this.size, required this.color, required this.track, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size, height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _safeProgress(value)), duration: const Duration(milliseconds: 900), curve: Curves.easeOutCubic,
              builder: (_, animated, __) => CircularProgressIndicator(value: animated, strokeWidth: 7, strokeCap: StrokeCap.round, backgroundColor: track, valueColor: AlwaysStoppedAnimation(color)),
            ),
          ),
          Text(label, style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 15, fontWeight: FontWeight.w900)),
        ],
      ),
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
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(.045))),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

class _DarkMetric extends StatelessWidget {
  final String value; final String label; final String icon; final Color color;
  const _DarkMetric({required this.value, required this.label, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 10, 7, 10),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.055), borderRadius: BorderRadius.circular(13), border: Border.all(color: Colors.white.withOpacity(0.055))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: GoogleFonts.manrope(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900))),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: Colors.white.withOpacity(0.46), fontSize: 7, fontWeight: FontWeight.w800, letterSpacing: 0.3)),
        ],
      ),
    );
  }
}

class _AppImage extends StatelessWidget {
  final String? path; final BoxFit fit; final Widget? fallback;
  const _AppImage({this.path, this.fit = BoxFit.cover, this.fallback});

  @override
  Widget build(BuildContext context) {
    final source = path; final placeholder = fallback ?? const SizedBox.shrink();
    if (source == null || source.isEmpty) return placeholder;
    if (source.startsWith('assets/')) return Image.asset(source, fit: fit, errorBuilder: (_, __, ___) => placeholder);
    if (source.startsWith('http://') || source.startsWith('https://')) return CachedNetworkImage(imageUrl: source, fit: fit, placeholder: (_, __) => placeholder, errorWidget: (_, __, ___) => placeholder);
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
    final linePaint = Paint()..color = Colors.white.withOpacity(0.10)..strokeWidth = 1;
    canvas.drawLine(Offset(0, baseline), Offset(size.width, baseline), linePaint);
    for (var i = 0; i < count; i++) {
      final value = values[i];
      final normalized = maxValue <= 0 ? 0.035 : (value / maxValue).clamp(0.035, 1.0).toDouble();
      final barHeight = (size.height - 15) * normalized;
      final x = horizontalPadding + i * (barWidth + gap);
      final rect = Rect.fromLTWH(x, baseline - barHeight, barWidth, barHeight);
      final color = value <= 0 ? Colors.white.withOpacity(0.10) : (i == DateTime.now().weekday - 1 ? _Zal.peach : (value == maxValue ? _Zal.lime : _Zal.sage));
      final paint = Paint()..color = color;
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(7)), paint);
      if (value > 0) {
        final dotPaint = Paint()..color = Colors.white.withOpacity(0.66);
        canvas.drawCircle(Offset(x + barWidth / 2, baseline - barHeight - 6), 2, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeeklyChartPainter oldDelegate) => oldDelegate.values != values;
}

class _SettingsSheet extends StatelessWidget {
  final String profileName;
  final String themeLabel;
  final String backgroundName;
  const _SettingsSheet({
    required this.profileName,
    required this.themeLabel,
    required this.backgroundName,
  });

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      heightFactor: 0.52,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 18),
          Text('Настроить Zal Life',
              style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text('Личный профиль и внешний вид',
              style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),

          const SizedBox(height: 20),
          _SettingsAction(
              icon: Icons.person_rounded,
              title: 'Профиль',
              subtitle: profileName,
              onTap: () => Navigator.pop(context, 'profile')
          ),

          const SizedBox(height: 9),
          _SettingsAction(
              icon: Icons.light_mode_rounded,
              title: 'Светлая тема',
              subtitle: 'Переключить на Air & Paper',
              onTap: () => Navigator.pop(context, 'theme')
          ),

          const SizedBox(height: 9),
          _SettingsAction(
              icon: Icons.landscape_rounded,
              title: 'Фон главного экрана',
              subtitle: backgroundName,
              onTap: () => Navigator.pop(context, 'background')
          ),

          const SizedBox(height: 9),
          _SettingsAction(
              icon: Icons.replay_rounded,
              title: 'Пройти настройку заново',
              subtitle: 'Изменить профиль, ритм и график',
              onTap: () => Navigator.pop(context, 'redo_onboarding')
          ),
        ],
      ),
    );
  }
}

class _StylePickerSheet extends StatelessWidget {
  final int selected;
  const _StylePickerSheet({required this.selected});

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      heightFactor: 0.84,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(), const SizedBox(height: 16),
          Text('Стиль шапки', style: GoogleFonts.manrope(color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('12 визуальных настроений · выбор сохранится', style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10.5)),
          const SizedBox(height: 15),
          Expanded(
            child: GridView.builder(
              physics: const BouncingScrollPhysics(), padding: const EdgeInsets.only(bottom: 18),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.43),
              itemCount: 12,
              itemBuilder: (context, index) {
                final isSelected = index == selected;
                return InkWell(
                  onTap: () { HapticFeedback.selectionClick(); Navigator.pop(context, index); },
                  borderRadius: BorderRadius.circular(17),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), border: Border.all(color: isSelected ? _Zal.lime : _Zal.line, width: isSelected ? 1.5 : 1), color: _Zal.paper),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(11), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_Zal.forest2, _Zal.dark])),
                            child: Stack(children: [
                              Positioned(right: 9, top: 8, child: Container(width: 22, height: 22, decoration: const BoxDecoration(color: _Zal.lime, shape: BoxShape.circle))),
                              Positioned(left: 9, bottom: 9, child: Container(width: 48, height: 5, decoration: BoxDecoration(color: Colors.white.withOpacity(0.88), borderRadius: BorderRadius.circular(5)))),
                              Positioned(left: 9, bottom: 19, child: Container(width: 30, height: 4, decoration: BoxDecoration(color: Colors.white.withOpacity(0.42), borderRadius: BorderRadius.circular(5)))),
                            ]),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(children: [Expanded(child: Text('Стиль ${index + 1}', style: GoogleFonts.inter(color: _Zal.ink, fontSize: 11, fontWeight: FontWeight.w900))), if (isSelected) const Icon(Icons.check_circle_rounded, color: _Zal.limeDark, size: 16)]),
                        const SizedBox(height: 2),
                        Text('Описание стиля', maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 8.5)),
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

class _BackgroundPickerSheet extends StatelessWidget {
  final String selected; final List<String> backgrounds; final List<String> labels;
  const _BackgroundPickerSheet({required this.selected, required this.backgrounds, required this.labels});

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      heightFactor: 0.84,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _AppImage(path: path, fit: BoxFit.cover, fallback: const ColoredBox(color: _Zal.forest2)),
                        const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xB9000000)]))),
                        Positioned(
                          left: 8, right: 6, bottom: 8,
                          child: Row(children: [Expanded(child: Text(labels[index], maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800))), if (isSelected) const Icon(Icons.check_circle_rounded, color: _Zal.lime, size: 15)]),
                        ),
                        if (isSelected) Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: _Zal.lime, width: 3), borderRadius: BorderRadius.circular(15)))),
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

class _DnaMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _DnaMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: _Zal.canvas.withOpacity(.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 17,
            height: 3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(5),
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 7,
              fontWeight: FontWeight.w800,
              letterSpacing: .35,
            ),
          ),
        ],
      ),
    );
  }
}

class _DnaMiniValue extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _DnaMiniValue({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: GoogleFonts.manrope(
            color: color,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            letterSpacing: -.7,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: 7,
            fontWeight: FontWeight.w800,
            letterSpacing: .45,
          ),
        ),
      ],
    );
  }
}

class _DnaLegend extends StatelessWidget {
  final List<String> labels;
  final List<double> values;
  final Color color;
  const _DnaLegend({
    required this.labels,
    required this.values,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(labels.length, (index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  color: color.withOpacity(
                    .35 + values[index] * .65,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  labels[index],
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: .4,
                  ),
                ),
              ),
              Text(
                '${(values[index] * 100).round()}%',
                style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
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

  Offset _point(
      Offset center,
      double radius,
      double angle,
      double value,
      ) {
    final r = radius * value;
    return Offset(
      center.dx + math.cos(angle) * r,
      center.dy + math.sin(angle) * r,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final count = values.length;
    if (count < 3) return;

    final center = Offset(size.width / 2, size.height / 2);
    // Чуть увеличим радиус — радару нужно «дышать».
    final radius = math.min(
      size.width * .37,
      size.height * .32,
    );
    final labelRadius = radius + 32;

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
        Rect.fromCircle(center: center, radius: radius * 1.35),
      );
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
    final axisPaint = Paint()
      ..color = gridColor.withOpacity(.55)
      ..strokeWidth = .7;
    for (final angle in angles) {
      final end = _point(center, radius, angle, 1);
      canvas.drawLine(center, end, axisPaint);
    }

    // 4) Точки данных.
    final points = List.generate(count, (i) {
      return _point(
        center,
        radius,
        angles[i],
        values[i].clamp(0.0, 1.0).toDouble(),
      );
    });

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
        colors: [
          color.withOpacity(.42),
          color.withOpacity(.26),
          color.withOpacity(.12),
        ],
        stops: const [0, .55, 1],
      ).createShader(
        Rect.fromCircle(center: center, radius: radius),
      )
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
      canvas.drawCircle(
        point,
        7,
        Paint()..color = color.withOpacity(.18),
      );
      canvas.drawCircle(
        point,
        4,
        Paint()..color = color,
      );
      canvas.drawCircle(
        point,
        1.6,
        Paint()..color = Colors.white,
      );
    }

    // 9) Подписи: название мышцы + вес рядом. Без соединительных линий.
    for (int i = 0; i < count; i++) {
      final angle = angles[i];
      final dx = math.cos(angle);
      final dy = math.sin(angle);

      // Чуть чередуем расстояние, чтобы подписи не слипались.
      final stagger = i.isEven ? 0.0 : 10.0;
      final labelCenter = Offset(
        center.dx + dx * (labelRadius + stagger),
        center.dy + dy * (labelRadius + stagger),
      );

      final labelWidth = math.min(92.0, size.width * .24);

      // Название мышцы — чуть крупнее и контрастнее.
      final namePainter = TextPainter(
        text: TextSpan(
          text: _shortName(labels[i]),
          style: TextStyle(
            color: textColor,
            fontSize: 9.2,
            fontWeight: FontWeight.w900,
            letterSpacing: .45,
            height: 1.05,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: labelWidth);

      // Вес — отдельной строкой, приглушённо, но читаемо.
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

      // Не даём тексту уезжать за края канваса.
      left = left.clamp(2.0, math.max(2.0, size.width - labelWidth - 2));
      top = top.clamp(2.0, math.max(2.0, size.height - 34));

      // Небольшая «подложка» под текст, чтобы читалось на любом фоне.
      final bgRect = Rect.fromLTWH(
        left - 4,
        top - 2,
        labelWidth + 8,
        namePainter.height + volumePainter.height + 8,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(bgRect, const Radius.circular(6)),
        Paint()
          ..color = Colors.black.withOpacity(.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );

      namePainter.paint(
        canvas,
        Offset(
          left + (labelWidth - namePainter.width) / 2,
          top,
        ),
      );
      volumePainter.paint(
        canvas,
        Offset(
          left + (labelWidth - volumePainter.width) / 2,
          top + namePainter.height + 2,
        ),
      );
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(width: 39, height: 39, decoration: BoxDecoration(color: _Zal.canvas, borderRadius: BorderRadius.circular(13)), child: Icon(icon, color: _Zal.lime, size: 19)),
              const SizedBox(width: 11),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: GoogleFonts.inter(color: _Zal.ink, fontSize: 12, fontWeight: FontWeight.w800)), const SizedBox(height: 3), Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10))])),
              const Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
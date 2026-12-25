// home_screen.dart
// ZAL LIFE — HOME / EDITORIAL (глобальная тема Zal)
//
// ШАПКА:
//   · Фото своё для каждой темы: светлая — nature_hero, тёмная — nature_hero2.
//     Оба фона меняются в «Фон главного экрана» и хранятся раздельно.
//   · Девиз — вверху слева, почти у самой кромки; шрифт выбирается
//     в настройках (10 характеров). Подзаголовок под девизом убран.
//   · Панель статистики — НА ВСЮ ШИРИНУ экрана: верхняя часть лежит на фото,
//     нижняя — уже на канве, но визуально это одна цельная пластина.
//   · Панель почти невидимая: лёгкий blur + еле заметный тинт, сходящий
//     в полный ноль; по верхней кромке — тонкий световой кант.
//   · Верхние показатели белые (по фото), нижние — в цветах темы (по канве).
//   · Кнопка смены темы убрана — переключатель только на стартовом экране.
//
// ПОКУПКИ / КЛАДОВАЯ:
//   · Две сцепленные детали пазла, ниже прежних (104 px).
//   · Шов строится из одной центральной линии, смещённой ПО НОРМАЛИ на
//     ±gap/2 — зазор одинаков по всей длине, детали совпадают идеально.
//   · Тематические фоны: «Покупки» — пакет, штрихкод, точечная сетка;
//     «Кладовая» — полки с банками. Глубокие градиенты и свечение у замка.
//   · Тень, ripple и хит-тест повторяют форму детали.

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zal_life/theme/zal_theme.dart';
import 'package:zal_life/theme/zal_hero_background.dart';
import 'package:zal_life/features/fitness/database/ui/screens/active_program_screen.dart';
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

import 'features/fitness/database/ui/widgets/fitness_home_analytics.dart';
import 'features/fitness/database/ui/widgets/fitness_home_body_evolution.dart';
import 'features/fitness/models/enums.dart';
import 'features/nutrition/ui/widgets/nutrition_home_widget.dart';
import 'home_screen_style_selector.dart';

const int _weekGoal = 7;

/// Короткая полоса растворения — почти целиком скрыта за панелью статистики.
const double _heroFadeH = 26.0;

/// Сколько пикселей панели лежит на фото (остальное — на канве).
const double _statsOverlap = 44.0;

/// Высота фото-зоны сверх системного отступа.
const double _heroBodyH = 286.0;

const String _titleFontPrefsKey = 'home_title_font';

// ═══════════════════════════════════════════════════════════
//  ШРИФТЫ ДЕВИЗА — 10 характеров (все с латиницей и умляутами)
// ═══════════════════════════════════════════════════════════

class _TitleFontSpec {
  final String id;
  final String name;
  final String tag;
  final TextStyle Function() builder;
  final double sizeFactor;
  final double letterSpacing;
  final FontWeight weight;

  const _TitleFontSpec({
    required this.id,
    required this.name,
    required this.tag,
    required this.builder,
    this.sizeFactor = 1,
    this.letterSpacing = .5,
    this.weight = FontWeight.w400,
  });

  TextStyle style({
    required double fontSize,
    required Color color,
    List<Shadow>? shadows,
  }) {
    return builder().copyWith(
      fontSize: fontSize,
      color: color,
      fontWeight: weight,
      letterSpacing: letterSpacing,
      height: 1.06,
      shadows: shadows,
    );
  }
}

final List<_TitleFontSpec> _titleFonts = [
  _TitleFontSpec(
    id: 'grenze',
    name: 'Гренце',
    tag: 'ГОТИКА · ОСНОВНОЙ',
    builder: GoogleFonts.grenzeGotisch,
    sizeFactor: 1.0,
    letterSpacing: 1.1,
    weight: FontWeight.w600,
  ),
  _TitleFontSpec(
    id: 'fraktur',
    name: 'Фрактура',
    tag: 'НЕМЕЦКАЯ ВЯЗЬ',
    builder: GoogleFonts.unifrakturMaguntia,
    sizeFactor: .98,
    letterSpacing: .6,
  ),
  _TitleFontSpec(
    id: 'pirata',
    name: 'Пирата',
    tag: 'ЧЁРНЫЙ ШРИФТ',
    builder: GoogleFonts.pirataOne,
    sizeFactor: 1.02,
    letterSpacing: .8,
  ),
  _TitleFontSpec(
    id: 'metamorphous',
    name: 'Метаморф',
    tag: 'ТЬМА · ФЭНТЕЗИ',
    builder: GoogleFonts.metamorphous,
    sizeFactor: .88,
    letterSpacing: .4,
  ),
  _TitleFontSpec(
    id: 'cinzel',
    name: 'Цинцель',
    tag: 'РИМСКИЕ КАПИТЕЛИ',
    builder: GoogleFonts.cinzel,
    sizeFactor: .86,
    letterSpacing: 1.0,
    weight: FontWeight.w700,
  ),
  _TitleFontSpec(
    id: 'oswald',
    name: 'Плакат',
    tag: 'УЗКИЙ · ЖЁСТКИЙ',
    builder: GoogleFonts.oswald,
    sizeFactor: 1.06,
    letterSpacing: 1.2,
    weight: FontWeight.w600,
  ),
  _TitleFontSpec(
    id: 'bebas',
    name: 'Стенд',
    tag: 'КАПС · ТАБЛО',
    builder: GoogleFonts.bebasNeue,
    sizeFactor: 1.1,
    letterSpacing: 1.6,
  ),
  _TitleFontSpec(
    id: 'alfa',
    name: 'Слэб',
    tag: 'ТЯЖЁЛЫЙ БРУС',
    builder: GoogleFonts.alfaSlabOne,
    sizeFactor: .74,
    letterSpacing: -.2,
  ),
  _TitleFontSpec(
    id: 'stalinist',
    name: 'Конструктивизм',
    tag: 'АГРЕССИЯ · ПЛАКАТ',
    builder: GoogleFonts.stalinistOne,
    sizeFactor: .68,
    letterSpacing: .2,
  ),
  _TitleFontSpec(
    id: 'glitch',
    name: 'Глитч',
    tag: 'ЦИФРОВОЙ ХАОС',
    builder: GoogleFonts.rubikGlitch,
    sizeFactor: .86,
    letterSpacing: .2,
  ),
];

class _Zal {
  static Color get canvas => Zal.canvas;
  static Color get paper => Zal.paper;
  static Color get paperAlt => Zal.paperAlt;
  static Color get ink => Zal.ink;
  static Color get muted => Zal.muted;
  static Color get line => Zal.line;
  static Color get forest => Zal.forest;
  static Color get forest2 => Zal.forest2;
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
  static Color get yellowSoft => Zal.yellowSoft;
  static Color get dark => Zal.dark;
  static Color get track => Zal.track;
  static Color get gold => Zal.gold;
}

const List<String> _heroBackgrounds = [
  'assets/images/nature_hero.jpg',
  'assets/images/doroga15.jpg',
  'assets/images/doroga16.jpg',
  'assets/images/doroga17.jpg',
  'assets/images/home1.jpg',
  'assets/images/home2.jpg',
  'assets/images/home3.jpg',
  'assets/images/home4.jpg',
];

const Map<String, String> _heroBackgroundLabels = {
  'assets/images/nature_hero.jpg': 'Тропа',
  'assets/images/nature_hero2.jpg': 'Закат 1',
  'assets/images/nature_hero3.jpg': 'Закат 2',
  'assets/images/nature_hero4.jpg': 'Закат 3',
  'assets/images/nature_hero5.jpg': 'Лес',
  'assets/images/nature_hero6.jpg': 'Горы',
  'assets/images/nature_hero7.jpg': 'Закат 4',
  'assets/images/nature_hero8.jpg': 'Рассвет',
  'assets/images/nature_hero9.jpg': 'Поле',
  'assets/images/nature_hero10.jpg': 'Река',
  'assets/images/nature_hero11.jpg': 'Озеро',
  'assets/images/nature_hero12.jpg': 'Море',
  'assets/images/nature_hero13.jpg': 'Пляж',
  'assets/images/nature_hero14.jpg': 'Пустыня',
  'assets/images/nature_hero15.jpg': 'Водопад',
  'assets/images/nature_hero16.jpg': 'Каньон',
  'assets/images/nature_hero17.jpg': 'Степь',
  'assets/images/nature_hero18.jpg': 'Тайга',
  'assets/images/nature_hero19.jpg': 'Луг',
  'assets/images/nature_hero20.jpg': 'Дюны',
  'assets/images/nature_hero21.jpg': 'Утёс',
  'assets/images/doroga.jpg': 'Дорога 1',
  'assets/images/doroga2.jpg': 'Дорога 2',
  'assets/images/doroga3.jpg': 'Дорога 3',
  'assets/images/doroga4.jpg': 'Дорога 4',
  'assets/images/doroga5.jpg': 'Дорога 5',
  'assets/images/doroga6.jpg': 'Дорога 6',
  'assets/images/doroga7.jpg': 'Дорога 7',
  'assets/images/doroga8.jpg': 'Дорога 8',
  'assets/images/doroga9.jpg': 'Дорога 9',
  'assets/images/doroga10.jpg': 'Дорога 10',
  'assets/images/doroga11.jpg': 'Дорога 11',
  'assets/images/doroga12.jpg': 'Дорога 12',
  'assets/images/doroga13.jpg': 'Дорога 13',
  'assets/images/doroga14.jpg': 'Дорога 14',
  'assets/images/doroga15.jpg': 'Дорога 15',
  'assets/images/doroga16.jpg': 'Дорога 16',
  'assets/images/doroga17.jpg': 'Дорога 17',
};

const ZalHeroBackgroundSpec _homeHeroSpec = ZalHeroBackgroundSpec(
  prefsPrefix: 'hero_bg_image',
  lightDefault: 'assets/images/home4.jpg',
  darkDefault: 'assets/images/home1.jpg',
  assets: _heroBackgrounds,
  labels: _heroBackgroundLabels,
  title: 'Фон главного экрана',
);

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
  return _Zal.sage;
}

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
  final monday =
  DateTime(today.year, today.month, today.day - today.weekday + 1);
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
  final monday =
  DateTime(today.year, today.month, today.day - today.weekday + 1);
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

List<Shadow> _photoShadow({double opacity = .55, double blur = 6}) => [
  Shadow(
    color: Colors.black.withOpacity(opacity),
    blurRadius: blur,
    offset: const Offset(0, 1),
  ),
];

// ═════════════════════════════════════════════════════════
//  ЭКРАН
// ═════════════════════════════════════════════════════════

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
  late final ZalHeroBackgroundController _heroBg =
  ZalHeroBackgroundController(_homeHeroSpec);

  bool? _weekGoalWasReached;
  String _profileName = 'Спортсмен';
  String? _avatarImagePath;
  String _titleFontId = 'grenze';

  String get _heroBackground => _heroBg.resolve(Zal.isDark);

  _TitleFontSpec get _titleFont => _titleFonts.firstWhere(
        (f) => f.id == _titleFontId,
    orElse: () => _titleFonts.first,
  );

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
    _heroBg.addListener(_onHeroBgChanged);
    _heroBg.load();
    _loadPreferences();
  }

  void _onHeroBgChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedAvatar = prefs.getString('avatar_image_path');
      final storedFont = prefs.getString(_titleFontPrefsKey);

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
        if (storedFont != null &&
            _titleFonts.any((f) => f.id == storedFont)) {
          _titleFontId = storedFont;
        }
      });
    } catch (_) {}
  }

  Future<void> _applyTitleFont(String id) async {
    HapticFeedback.selectionClick();
    if (mounted && _titleFontId != id) {
      setState(() => _titleFontId = id);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_titleFontPrefsKey, id);
    } catch (_) {}
  }

  @override
  void dispose() {
    _heroBg.removeListener(_onHeroBgChanged);
    _heroBg.dispose();
    _entranceController.dispose();
    _confettiController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<_ConfettiParticle> _makeConfetti() {
    final random = math.Random(73);
    final colors = [
      _Zal.limeDark,
      _Zal.peach,
      _Zal.rose,
      _Zal.blue,
      _Zal.yellow,
      _Zal.sage,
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
    context.watch<ZalThemeProvider>();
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
                  SliverToBoxAdapter(
                      child: _heroHeader(fitness, nutrition, pedometer)),
                  SliverToBoxAdapter(
                      child: _appear(0.10, _quickActionsRow(nutrition))),
                  SliverToBoxAdapter(
                      child: _appear(
                          0.18, _todayPairSection(fitness, nutrition))),
                  SliverToBoxAdapter(
                      child: _appear(
                          0.30, _nutritionDiarySection(nutrition))),
                  SliverToBoxAdapter(
                      child: _appear(0.46, _bodyReportSection(fitness))),

                  // 👇 НОВЫЙ БЛОК: Эволюция тела
                  SliverToBoxAdapter(
                      child: _appear(0.54, _bodyEvolutionSection(fitness))),

                  SliverToBoxAdapter(
                      child: _appear(0.64, _trophiesSection(fitness))), // Сдвинули с 0.58
                  SliverToBoxAdapter(
                      child: _appear(0.76, _wellnessSection(wellness, nutrition))), // Сдвинули с 0.70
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
  //  HERO — девиз вверху слева, статистика на границе фото и канвы
  // ═════════════════════════════════════════════════════════

  // ═════════════════════════════════════════════════════════
  //  HERO — девиз прижат к самой верхней кромке, слева
  // ═════════════════════════════════════════════════════════

  // ═════════════════════════════════════════════════════════
  //  HERO — фото без общего затемнения, девиз у верхней кромки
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
    final heroH = topInset + _heroBodyH;
    final font = _titleFont;

    return GestureDetector(
      onTap: _openProfileScreen,
      child: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: heroH,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _AppImage(
                    path: _heroBackground,
                    fit: BoxFit.cover,
                    fallback: ColoredBox(color: _Zal.forest),
                  ),

                  // Скрим только под девизом — фото ниже не тонировано.
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: topInset + 78,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(.34),
                              Colors.black.withOpacity(.15),
                              Colors.black.withOpacity(0),
                            ],
                            stops: const [0, .55, 1],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Локальная подложка под нижними показателями панели.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 96,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0),
                              Colors.black.withOpacity(.10),
                              Colors.black.withOpacity(.20),
                            ],
                            stops: const [0, .55, 1],
                          ),
                        ),
                      ),
                    ),
                  ),

                  Positioned(
                    right: -70,
                    top: 92,
                    child: IgnorePointer(
                      child: Container(
                        width: 264,
                        height: 264,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              _Zal.limeDark
                                  .withOpacity(Zal.isDark ? .20 : .14),
                              _Zal.limeDark.withOpacity(0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: _heroFadeH,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              _Zal.canvas.withOpacity(0),
                              _Zal.canvas.withOpacity(.28),
                              _Zal.canvas.withOpacity(.62),
                              _Zal.canvas.withOpacity(.88),
                              _Zal.canvas,
                            ],
                            stops: const [0, .30, .58, .82, 1],
                          ),
                        ),
                      ),
                    ),
                  ),

                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(14, topInset, 14, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topLeft,
                              child: Text(
                                'Nosce te ipsum',
                                maxLines: 1,
                                softWrap: false,
                                textAlign: TextAlign.left,
                                style: font.style(
                                  fontSize: 40 * font.sizeFactor,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withOpacity(.80),
                                      blurRadius: 22,
                                    ),
                                    Shadow(
                                      color: Colors.black.withOpacity(.50),
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Material(
                            color: Colors.black.withOpacity(.34),
                            shape: CircleBorder(
                              side: BorderSide(
                                  color: Colors.white.withOpacity(.30)),
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _openSettings,
                              child: const Padding(
                                padding: EdgeInsets.all(11),
                                child: Icon(Icons.tune_rounded,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: heroH - _statsOverlap),
                _heroStatsPanel(
                  steps: _compactNumber(pedometer.steps),
                  kcal: '${summary.calories.round()}',
                  workouts: '$weekly/$_weekGoal',
                  water: _formatWaterMl(summary.waterMl),
                  goals: '${targets.length}',
                  volume: _compactVolume(totalVolumeWeek),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroStatsPanel({
    required String steps,
    required String kcal,
    required String workouts,
    required String water,
    required String goals,
    required String volume,
  }) {
    const radius = BorderRadius.vertical(top: Radius.circular(26));
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          decoration: BoxDecoration(
            borderRadius: radius,
            // Почти невидимое стекло: еле заметный тинт сверху,
            // дальше — чистая прозрачность до самой канвы.
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(.05),
                Colors.black.withOpacity(.02),
                Colors.black.withOpacity(0),
                Colors.black.withOpacity(0),
              ],
              stops: const [0, .38, .62, 1],
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _heroEditorialMetric(
                        value: steps,
                        label: 'ШАГОВ',
                        accent: _Zal.blue,
                      ),
                      _heroMetricDivider(),
                      _heroEditorialMetric(
                        value: kcal,
                        label: 'ККАЛ',
                        accent: _Zal.rose,
                      ),
                      _heroMetricDivider(),
                      _heroEditorialMetric(
                        value: workouts,
                        label: 'ТРЕНИРОВОК',
                        accent: _Zal.limeDark,
                      ),
                    ],
                  ),
                  Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    color: _Zal.muted.withOpacity(.14),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _heroPanelMetric(Icons.water_drop_outlined,
                            water, 'ВОДА', _Zal.sage),
                      ),
                      Expanded(
                        child: _heroPanelMetric(
                            Icons.flag_outlined, goals, 'ЦЕЛИ', _Zal.peach),
                      ),
                      Expanded(
                        child: _heroPanelMetric(Icons.fitness_center_rounded,
                            volume, 'КГ ЗА НЕДЕЛЮ', _Zal.yellow),
                      ),
                    ],
                  ),
                ],
              ),
              // Световой кант по верхней кромке стекла.
              Positioned(
                top: -10,
                left: 4,
                right: 4,
                child: IgnorePointer(
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0),
                          Colors.white.withOpacity(.22),
                          Colors.white.withOpacity(0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Верхняя метрика — лежит на фото, поэтому белая с контактной тенью.
  Widget _heroEditorialMetric({
    required String value,
    required String label,
    required Color accent,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 3,
                decoration:
                BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white.withOpacity(.88),
                    fontSize: 6,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .8,
                    shadows: _photoShadow(opacity: .55, blur: 4),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
              color: Colors.white,
              fontSize: 15,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -.6,
              shadows: _photoShadow(opacity: .80, blur: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroMetricDivider() => Container(
    width: 1,
    height: 24,
    margin: const EdgeInsets.only(right: 10),
    color: Colors.white.withOpacity(.14),
  );

  /// Нижняя метрика — уже на канве, поэтому цвета из темы.
  Widget _heroPanelMetric(
      IconData icon, String value, String label, Color accent) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: accent.withOpacity(.16),
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: accent.withOpacity(.38)),
          ),
          child: Icon(icon, size: 9, color: accent),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 9.5,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  ПОКУПКИ / КЛАДОВАЯ — ДВЕ ДЕТАЛИ ПАЗЛА
  // ═════════════════════════════════════════════════════════

  Widget _quickActionsRow(NutritionProvider nutrition) {
    final shoppingCount = nutrition.activeShoppingList.length;
    final expiringCount = nutrition.expiringSoonItems.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: _PuzzleDuo(
        left: _PuzzleTileData(
          title: 'Покупки',
          subtitle:
          shoppingCount > 0 ? '$shoppingCount позиций' : 'Список пуст',
          badge: shoppingCount > 0 ? '$shoppingCount' : null,
          icon: Icons.shopping_bag_outlined,
          colors: const [
            Color(0xFF0A2E1B),
            Color(0xFF14532D),
            Color(0xFF1F7A3D),
          ],
          accent: const Color(0xFFA8E830),
          glow: const Color(0xFF7ED321),
          onTap: () => _openShoppingMode(nutrition),
        ),
        right: _PuzzleTileData(
          title: 'Кладовая',
          subtitle: expiringCount > 0
              ? '$expiringCount скоро истекают'
              : 'Запасы в порядке',
          badge: expiringCount > 0 ? '$expiringCount' : null,
          icon: Icons.kitchen_outlined,
          colors: const [
            Color(0xFF331A0A),
            Color(0xFF6B3413),
            Color(0xFFB0642A),
          ],
          accent: const Color(0xFFFFC26E),
          glow: const Color(0xFFFF9F40),
          onTap: () => _openAddPantry(nutrition),
        ),
      ),
    );
  }

  Widget _todayPairSection(
      FitnessProvider fitness, NutritionProvider nutrition) {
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
  //  02 · ДНЕВНИК ПИТАНИЯ
  // ═════════════════════════════════════════════════════════

  Widget _nutritionDiarySection(NutritionProvider nutrition) {
    final entries = nutrition.getEntriesForDate(DateTime.now()).length;
    return Padding(
      padding: const EdgeInsets.only(top: 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
            child: _sectionHeaderRow(
              number: '02',
              title: 'Дневник питания',
              subtitle: entries == 0
                  ? 'Сегодня ещё нет записей'
                  : '$entries ${_entryWord(entries)} за сегодня',
              accent: _Zal.rose,
              action: 'Открыть',
              onAction: _openNutritionDiary,
            ),
          ),
          // Убрали Padding с horizontal: 16 — карточка теперь на всю ширину
          NutritionHomeWidget(
            provider: nutrition,
            onOpen: _openNutritionDiary,
          ),
        ],
      ),
    );
  }

  String _entryWord(int count) {
    final mod10 = count % 10;
    final mod100 = count % 100;
    if (mod10 == 1 && mod100 != 11) return 'запись';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'записи';
    }
    return 'записей';
  }

  void _openNutritionDiary() {
    HapticFeedback.selectionClick();
    final nutrition = context.read<NutritionProvider>();
    if (nutrition.activeProgram != null) {
      _openPlanTracker();
    } else {
      _openProgramsHub();
    }
  }

  // ═════════════════════════════════════════════════════════
  //  02 · ОТЧЁТ ТЕЛА
  // ═════════════════════════════════════════════════════════

  Widget _bodyReportSection(FitnessProvider fitness) {
    return Padding(
      padding: const EdgeInsets.only(top: 38),
      child: FitnessHomeAnalytics(
        provider: fitness,
        onOpenLog: _openWorkoutLog,
        onOpenProgress: _openProgress,
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
//  03 · ЭВОЛЮЦИЯ ТЕЛА
// ═════════════════════════════════════════════════════════
  Widget _bodyEvolutionSection(FitnessProvider fitness) {
    return FitnessHomeBodyEvolution(
      provider: fitness,
      onOpenArchive: _openProgress,
    );
  }

  List<_AchievementData> _earnedBadges(Map<String, dynamic> stats) {
    final workouts = _statInt(stats, 'totalWorkouts');
    final streak = _statInt(stats, 'currentStreak');
    final volume = _statDouble(stats, 'totalVolume');
    final result = <_AchievementData>[];
    if (workouts >= 1) {
      result.add(_AchievementData(
          '🏅', 'Первый шаг', 'Первая тренировка', _Zal.peach));
    }
    if (streak >= 7) {
      result.add(
          _AchievementData('🔥', 'Неделя', '7 дней подряд', _Zal.rose));
    }
    if (workouts >= 10) {
      result.add(_AchievementData(
          '💪', 'Десятка', '10 тренировок', _Zal.limeDark));
    }
    if (volume >= 1000) {
      result.add(_AchievementData(
          '⚡', 'Тонна', '1 000 кг объёма', _Zal.yellow));
    }
    if (streak >= 30) {
      result.add(
          _AchievementData('👑', 'Месяц', '30 дней подряд', _Zal.sage));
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
      if (streak < 7) _NextPendingBadge('🔥', 'Неделя', streak / 7),
      if (workouts < 10)
        _NextPendingBadge('💪', 'Десятка', workouts / 10),
      if (volume < 1000)
        _NextPendingBadge('⚡', 'Тонна', volume / 1000),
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
      maxWorkoutVolume =
          math.max(maxWorkoutVolume, _logVolume(log)).toDouble();
      final date = _logDate(log);
      if (date == null) continue;
      final key = '${date.year}-${date.month}-${date.day}';
      byDay[key] = (byDay[key] ?? 0) + 1;
    }
    if (maxWorkoutVolume > 0) {
      records.add(_RecordData(
          '⚡', _compactVolume(maxWorkoutVolume), 'кг за трен.'));
    }
    if (byDay.isNotEmpty) {
      final maxPerDay = byDay.values.reduce((a, b) => a > b ? a : b);
      if (maxPerDay > 0) {
        records.add(_RecordData('🏋️', '$maxPerDay', 'за день'));
      }
    }
    final totalWorkouts = _statInt(stats, 'totalWorkouts');
    final totalVolume = _statDouble(stats, 'totalVolume');
    if (totalWorkouts > 0) {
      records
          .add(_RecordData('🎯', _compactNumber(totalWorkouts), 'всего'));
    }
    if (totalVolume > 0) {
      records.add(_RecordData(
          '🔥', '${_compactVolume(totalVolume)} кг', 'общий'));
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
            number: '04',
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
                _trophyTile(
                    value: '$streak',
                    label: 'ДНЕЙ ПОДРЯД',
                    emoji: '🔥',
                    accent: _Zal.peach),
              for (final b in badges)
                _trophyMedal(
                    emoji: b.emoji, name: b.title, accent: b.color),
              for (final r in records)
                _trophyPill(
                    emoji: r.emoji, value: r.value, label: r.label),
              if (nextBadge != null)
                _trophyNext(
                    emoji: nextBadge.emoji,
                    label: nextBadge.title,
                    progress: nextBadge.progress),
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
            color: Zal.cardShadow,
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
                  boxShadow: [
                    BoxShadow(
                        color: accent.withOpacity(0.7), blurRadius: 6)
                  ],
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
                    color: _Zal.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5)),
          ),
          const SizedBox(height: 2),
          Text(label,
              style: GoogleFonts.inter(
                  color: accent,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1)),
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
              color: accent.withOpacity(0.12),
              shape: BoxShape.circle,
              border:
              Border.all(color: accent.withOpacity(0.38), width: 1.5),
              boxShadow: [
                BoxShadow(
                    color: accent.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 28))),
          ),
          const SizedBox(height: 8),
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 9,
                  fontWeight: FontWeight.w800)),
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
        boxShadow: [
          BoxShadow(
            color: Zal.cardShadow,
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
                      color: _Zal.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.3)),
              const SizedBox(height: 1),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w700)),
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
                      backgroundColor: _Zal.track,
                      valueColor: AlwaysStoppedAnimation(_Zal.muted),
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
                    decoration: BoxDecoration(
                        color: _Zal.muted, shape: BoxShape.circle),
                    child: Icon(Icons.lock_rounded,
                        color: _Zal.canvas, size: 9),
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
                  color: _Zal.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  04 · ЗАБОТА
  // ═════════════════════════════════════════════════════════

  Widget _wellnessSection(
      WellnessProvider wellness, NutritionProvider nutrition) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 34, 18, 17),
          child: _sectionHeaderRow(
            number: '05',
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
                          color: accent,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4)),
                  const SizedBox(width: 8),
                  Container(
                      width: 22,
                      height: 1,
                      color: accent.withOpacity(.55)),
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
                      color: _Zal.ink,
                      fontSize: 25,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1)),
              const SizedBox(height: 6),
              Text(subtitle,
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 10, height: 1.3)),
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
                            color: accent,
                            fontSize: 9,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(width: 4),
                    Icon(Icons.arrow_outward_rounded,
                        color: accent, size: 12),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  НАСТРОЙКИ: стиль, фон шапки, шрифт девиза
  // ═════════════════════════════════════════════════════════

  Future<void> _openSettings() async {
    HapticFeedback.mediumImpact();
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _SettingsSheet(
        backgroundName: _homeHeroSpec.label(_heroBackground),
        fontName: _titleFont.name,
        isDark: Zal.isDark,
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'style':
        showHomeScreenStyleSelector(context);
        break;
      case 'background':
        await showZalHeroBackgroundPicker(context, _heroBg);
        break;
      case 'font':
        await _showFontPicker();
        break;
    }
  }

  Future<void> _showFontPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final current = _titleFont;
            return _SheetFrame(
              heightFactor: 0.88,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ОФОРМЛЕНИЕ',
                                style: GoogleFonts.inter(
                                    color: _Zal.sage,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4)),
                            const SizedBox(height: 5),
                            Text('Шрифт девиза',
                                style: GoogleFonts.manrope(
                                    color: _Zal.ink,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -.7)),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.pop(sheetContext),
                        child:
                        Icon(Icons.close_rounded, color: _Zal.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('10 характеров · применяются сразу',
                      style: GoogleFonts.inter(
                          color: _Zal.muted, fontSize: 10.5)),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 15, 18, 17),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_Zal.forest, _Zal.forest2],
                      ),
                      border: Border.all(
                          color: _Zal.limeDark.withOpacity(.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('ПРЕДПРОСМОТР',
                                style: GoogleFonts.inter(
                                    color: _Zal.lime,
                                    fontSize: 7,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.6)),
                            const Spacer(),
                            Flexible(
                              child: Text(current.tag,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                      color:
                                      Colors.white.withOpacity(.62),
                                      fontSize: 7,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: .8)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 62,
                          width: double.infinity,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.center,
                            child: SizedBox(
                              width: 320,
                              child: Text(
                                'Nosce te ipsum',
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: current.style(
                                  fontSize: 30 * current.sizeFactor,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color:
                                      Colors.black.withOpacity(.5),
                                      blurRadius: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Expanded(
                    child: ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 18),
                      itemCount: _titleFonts.length,
                      separatorBuilder: (_, __) =>
                      const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final spec = _titleFonts[index];
                        final selected = spec.id == _titleFontId;
                        return Material(
                          color: _Zal.paper,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              setSheetState(() {});
                              _applyTitleFont(spec.id);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 13, vertical: 11),
                              decoration: BoxDecoration(
                                borderRadius:
                                BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected
                                      ? _Zal.limeDark.withOpacity(.6)
                                      : _Zal.line,
                                  width: selected ? 1.4 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 104,
                                    height: 34,
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                        Alignment.centerLeft,
                                        child: Text(
                                          'Stärke',
                                          maxLines: 1,
                                          style: spec.style(
                                            fontSize:
                                            24 * spec.sizeFactor,
                                            color: _Zal.ink,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(spec.name,
                                            maxLines: 1,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: GoogleFonts.manrope(
                                                color: _Zal.ink,
                                                fontSize: 12.5,
                                                fontWeight:
                                                FontWeight.w800)),
                                        const SizedBox(height: 3),
                                        Text(spec.tag,
                                            maxLines: 1,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                                color: _Zal.muted,
                                                fontSize: 7.5,
                                                fontWeight:
                                                FontWeight.w800,
                                                letterSpacing: .7)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? _Zal.limeDark
                                          : _Zal.track,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      selected
                                          ? Icons.check_rounded
                                          : Icons.circle_outlined,
                                      size: selected ? 15 : 11,
                                      color: selected
                                          ? _Zal.forest
                                          : _Zal.muted,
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
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ═════════════════════════════════════════════════════════
  //  НАВИГАЦИЯ
  // ═════════════════════════════════════════════════════════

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

  void _openKnowledge() {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(
                value: context.read<WellnessProvider>()),
            ChangeNotifierProvider.value(
                value: context.read<NutritionProvider>()),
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
        child: WorkoutLogScreen(isDark: Zal.isDark),
      ),
    ),
  );

  void _openWellbeing() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: WellbeingScreen(isDark: Zal.isDark),
      ),
    ),
  );

  void _openProgress() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<FitnessProvider>(),
        child: ProgressScreen(),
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
              decoration: BoxDecoration(
                color: _Zal.canvas,
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(30)),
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
                            borderRadius: BorderRadius.circular(5)),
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
                            child: Icon(Icons.bolt_rounded,
                                color: _Zal.limeDark, size: 23),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text('Быстрая тренировка',
                                    style: GoogleFonts.manrope(
                                        color: _Zal.ink,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 2),
                                Text('Выбери упражнения для своей сессии',
                                    style: GoogleFonts.inter(
                                        color: _Zal.muted, fontSize: 10)),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 7),
                            decoration: BoxDecoration(
                                color: _Zal.paper,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: _Zal.line)),
                            child: Text(
                              '${selectedExercises.length} выбрано',
                              style: GoogleFonts.inter(
                                  color: _Zal.limeDark,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: searchController,
                        onChanged: (_) => setSheetState(() {}),
                        style: GoogleFonts.inter(
                            color: _Zal.ink, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Найти упражнение…',
                          hintStyle: GoogleFonts.inter(
                              color: _Zal.muted, fontSize: 12),
                          prefixIcon: Icon(Icons.search_rounded,
                              color: _Zal.muted, size: 20),
                          suffixIcon: searchController.text.isEmpty
                              ? null
                              : IconButton(
                            tooltip: 'Очистить поиск',
                            onPressed: () {
                              searchController.clear();
                              setSheetState(() {});
                              HapticFeedback.selectionClick();
                            },
                            icon: Icon(Icons.close_rounded,
                                color: _Zal.muted, size: 18),
                          ),
                          filled: true,
                          fillColor: _Zal.paper,
                          contentPadding:
                          const EdgeInsets.symmetric(vertical: 13),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(color: _Zal.line)),
                          focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: BorderSide(
                                  color: _Zal.limeDark, width: 1.3)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: filtered.isEmpty
                            ? Center(
                          child: Text('Упражнения не найдены',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted, fontSize: 12)),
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
                                exercise.muscleGroups.first)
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
                                          item.id == exercise.id);
                                    } else {
                                      selectedExercises.add(exercise);
                                    }
                                  });
                                },
                                child: Container(
                                  padding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 11,
                                      vertical: 9),
                                  decoration: BoxDecoration(
                                    borderRadius:
                                    BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? _Zal.limeDark
                                          .withOpacity(0.6)
                                          : _Zal.line,
                                      width:
                                      isSelected ? 1.3 : 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        clipBehavior:
                                        Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: muscleColor
                                              .withOpacity(0.10),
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
                                                        .exerciseType),
                                                style:
                                                const TextStyle(
                                                    fontSize:
                                                    21)),
                                          ),
                                        )
                                            : Center(
                                          child: Text(
                                              _exerciseEmoji(
                                                  exercise
                                                      .exerciseType),
                                              style:
                                              const TextStyle(
                                                  fontSize:
                                                  21)),
                                        ),
                                      ),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Text(exercise.name,
                                            maxLines: 2,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                                color: _Zal.ink,
                                                fontSize: 12,
                                                fontWeight:
                                                FontWeight.w700)),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        width: 28,
                                        height: 28,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? _Zal.limeDark
                                              : _Zal.track,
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
                            final timestamp = DateTime.now()
                                .millisecondsSinceEpoch;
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
                                          weight: 0)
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
                                          day: quickDay),
                                    ),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _Zal.limeDark,
                            disabledBackgroundColor: _Zal.track,
                            foregroundColor: _Zal.forest,
                            disabledForegroundColor: _Zal.muted,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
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
                                    letterSpacing: 0.7),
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
//  ПАЗЛ «ПОКУПКИ / КЛАДОВАЯ» — данные, точный шов, форма, фон
// ═════════════════════════════════════════════════════════

class _PuzzleTileData {
  final String title;
  final String subtitle;
  final String? badge;
  final IconData icon;
  final List<Color> colors;
  final Color accent;
  final Color glow;
  final VoidCallback onTap;

  const _PuzzleTileData({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.colors,
    required this.accent,
    required this.glow,
    required this.onTap,
  });
}

/// Края шва: одна центральная линия, смещённая по нормали на ±gap/2.
/// Зазор постоянен по всей длине — выступ и выемка совпадают идеально.
class _PuzzleSeam {
  final List<Offset> leftEdge;
  final List<Offset> rightEdge;
  const _PuzzleSeam(this.leftEdge, this.rightEdge);
}

_PuzzleSeam _buildPuzzleSeam({
  required double height,
  required double knobR,
  required double gap,
}) {
  final cy = height / 2;
  double x(double o) => o * knobR;
  double y(double a) => cy + a * knobR;

  // Центральная линия замка: узкая шейка, круглая голова.
  final center = Path()
    ..moveTo(0, 0)
    ..lineTo(0, y(-.55))
    ..cubicTo(x(.02), y(-.30), x(.30), y(-.44), x(.56), y(-.74))
    ..cubicTo(x(.98), y(-1.32), x(1.98), y(-1.06), x(1.98), y(0))
    ..cubicTo(x(1.98), y(1.06), x(.98), y(1.32), x(.56), y(.74))
    ..cubicTo(x(.30), y(.44), x(.02), y(.30), 0, y(.55))
    ..lineTo(0, height);

  final metric = center.computeMetrics().first;
  const samples = 200;
  final half = gap / 2;
  final left = <Offset>[];
  final right = <Offset>[];
  for (var i = 0; i <= samples; i++) {
    final tangent =
    metric.getTangentForOffset(metric.length * i / samples)!;
    final p = tangent.position;
    final v = tangent.vector;
    // Нормаль вправо по ходу пути (путь идёт сверху вниз).
    final n = Offset(v.dy, -v.dx);
    left.add(Offset(p.dx - n.dx * half, p.dy - n.dy * half));
    right.add(Offset(p.dx + n.dx * half, p.dy + n.dy * half));
  }
  return _PuzzleSeam(left, right);
}

class _PuzzleDuo extends StatelessWidget {
  final _PuzzleTileData left;
  final _PuzzleTileData right;

  const _PuzzleDuo({required this.left, required this.right});

  static const double height = 104;
  static const double knobR = 10;
  static const double gap = 4;
  static const double corner = 20;
  static double get depth => knobR * 2.4;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final s = w / 2;
        final d = depth;
        final seam =
        _buildPuzzleSeam(height: height, knobR: knobR, gap: gap);
        final leftEdge =
        seam.leftEdge.map((p) => Offset(p.dx + s, p.dy)).toList();
        final rightEdge =
        seam.rightEdge.map((p) => Offset(p.dx + d, p.dy)).toList();

        return SizedBox(
          width: w,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: 0,
                width: s + d,
                height: height,
                child: _PuzzlePiece(
                  data: left,
                  isLeft: true,
                  seam: leftEdge,
                  knobCenter: Offset(s + knobR * 1.25, height / 2),
                  knobR: knobR,
                  corner: corner,
                  depth: d,
                ),
              ),
              Positioned(
                left: s - d,
                top: 0,
                width: w - s + d,
                height: height,
                child: _PuzzlePiece(
                  data: right,
                  isLeft: false,
                  seam: rightEdge,
                  knobCenter: Offset(d + knobR * 1.25, height / 2),
                  knobR: knobR,
                  corner: corner,
                  depth: d,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PuzzlePiece extends StatelessWidget {
  final _PuzzleTileData data;
  final bool isLeft;
  final List<Offset> seam;
  final Offset knobCenter;
  final double knobR;
  final double corner;
  final double depth;

  const _PuzzlePiece({
    required this.data,
    required this.isLeft,
    required this.seam,
    required this.knobCenter,
    required this.knobR,
    required this.corner,
    required this.depth,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: data.colors.first,
      shape: _PuzzleShape(
        seam: seam,
        isLeft: isLeft,
        corner: corner,
        borderColor: data.accent.withOpacity(.55),
      ),
      clipBehavior: Clip.antiAlias,
      elevation: 9,
      shadowColor: data.glow.withOpacity(.32),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          data.onTap();
        },
        splashColor: data.glow.withOpacity(.18),
        highlightColor: data.glow.withOpacity(.08),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _PuzzleBgPainter(
                data: data,
                knobCenter: knobCenter,
                knobR: knobR,
                isLeft: isLeft,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                isLeft ? 14 : depth + 18,
                10,
                isLeft ? depth + 14 : 14,
                10,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(.13),
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                              color: Colors.white.withOpacity(.28)),
                        ),
                        child:
                        Icon(data.icon, size: 14, color: Colors.white),
                      ),
                      const Spacer(),
                      if (data.badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: data.accent,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: data.glow.withOpacity(.45),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Text(
                            data.badge!,
                            style: GoogleFonts.manrope(
                              color: data.colors.first,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        )
                      else
                        Icon(Icons.arrow_outward_rounded,
                            size: 14,
                            color: Colors.white.withOpacity(.75)),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    data.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.2,
                      shadows: [
                        Shadow(
                          color: Colors.black.withOpacity(.35),
                          blurRadius: 8,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    data.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(.78),
                      fontSize: 8,
                      fontWeight: FontWeight.w600,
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
}

/// Форма детали: край — полилиния из сэмплов шва, смещённых по нормали.
/// Левая деталь несёт выступ, правая — зеркальную выемку того же шва.
class _PuzzleShape extends ShapeBorder {
  final List<Offset> seam;
  final bool isLeft;
  final double corner;
  final Color borderColor;

  const _PuzzleShape({
    required this.seam,
    required this.isLeft,
    required this.corner,
    required this.borderColor,
  });

  Path _build(Rect rect) {
    final w = rect.width;
    final h = rect.height;
    final c = corner;
    final p = Path();
    if (isLeft) {
      p.moveTo(c, 0);
      p.lineTo(seam.first.dx, 0);
      for (final pt in seam) {
        p.lineTo(pt.dx, pt.dy);
      }
      p.lineTo(c, h);
      p.quadraticBezierTo(0, h, 0, h - c);
      p.lineTo(0, c);
      p.quadraticBezierTo(0, 0, c, 0);
    } else {
      p.moveTo(seam.first.dx, 0);
      p.lineTo(w - c, 0);
      p.quadraticBezierTo(w, 0, w, c);
      p.lineTo(w, h - c);
      p.quadraticBezierTo(w, h, w - c, h);
      p.lineTo(seam.last.dx, h);
      for (final pt in seam.reversed) {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    return p.shift(rect.topLeft);
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  ShapeBorder scale(double t) => this;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _build(rect);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      _build(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    canvas.drawPath(
      _build(rect),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = borderColor
        ..isAntiAlias = true,
    );
  }
}

/// Тематические фоны: «Покупки» — пакет и штрихкод, «Кладовая» — полки
/// с банками. Плюс глубокий градиент, свечение у замка и нижняя виньетка.
class _PuzzleBgPainter extends CustomPainter {
  final _PuzzleTileData data;
  final Offset knobCenter;
  final double knobR;
  final bool isLeft;

  const _PuzzleBgPainter({
    required this.data,
    required this.knobCenter,
    required this.knobR,
    required this.isLeft,
  });

  void _iconWatermark(Canvas canvas, IconData icon, double fontSize,
      Offset anchor, double angle, double opacity) {
    final tp = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: fontSize,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: Colors.white.withOpacity(opacity),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(angle);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }

  void _paintShopping(Canvas canvas, Size size) {
    // Точечная сетка в шахматном порядке.
    final dot = Paint()..color = Colors.white.withOpacity(.06);
    var row = 0;
    for (var y = 9.0; y < size.height; y += 14, row++) {
      for (var x = 9.0 + (row.isOdd ? 7.0 : 0);
      x < size.width;
      x += 14) {
        canvas.drawCircle(Offset(x, y), .9, dot);
      }
    }

    // Штрихкод у нижней правой кромки.
    final bar = Paint()..color = Colors.white.withOpacity(.09);
    const widths = [2.0, 1.0, 3.0, 1.0, 2.0, 4.0, 1.0, 2.0, 1.0, 3.0, 2.0];
    var bx = size.width - 78;
    for (final bw in widths) {
      if (bx + bw > size.width - 12) break;
      canvas.drawRect(
          Rect.fromLTWH(bx, size.height - 26, bw, 16), bar);
      bx += bw + 2.6;
    }

    // Водяной знак — пакет.
    _iconWatermark(canvas, Icons.shopping_bag_outlined, 88,
        Offset(size.width - 104, -14), -.14, .10);
  }

  void _paintPantry(Canvas canvas, Size size) {
    final shelf = Paint()
      ..color = Colors.white.withOpacity(.10)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    final jarFill = Paint()..color = Colors.white.withOpacity(.06);
    final jarStroke = Paint()
      ..color = Colors.white.withOpacity(.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    const heights = [20.0, 26.0, 16.0, 23.0, 18.0];
    const widths = [13.0, 16.0, 12.0, 15.0, 13.0];
    final x0 = size.width * .42;

    for (final sy in [size.height * .40, size.height * .76]) {
      canvas.drawLine(Offset(x0, sy), Offset(size.width - 8, sy), shelf);
      var jx = x0 + 8;
      for (var i = 0; i < heights.length; i++) {
        final jw = widths[i];
        if (jx + jw > size.width - 12) break;
        final body = RRect.fromLTRBR(
            jx, sy - heights[i], jx + jw, sy - 1, const Radius.circular(4));
        canvas.drawRRect(body, jarFill);
        canvas.drawRRect(body, jarStroke);
        final lid = RRect.fromLTRBR(jx + jw * .18, sy - heights[i] - 3.5,
            jx + jw * .82, sy - heights[i], const Radius.circular(1.5));
        canvas.drawRRect(lid, jarFill);
        jx += jw + 7;
      }
    }

    _iconWatermark(canvas, Icons.kitchen_outlined, 78,
        Offset(size.width - 88, -16), -.12, .08);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // Глубокий диагональный градиент.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: data.colors,
          stops: const [0, .55, 1],
        ).createShader(rect),
    );

    // Свечение вокруг замка пазла.
    final glowR = knobR * 4.8;
    canvas.drawCircle(
      knobCenter,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            data.glow.withOpacity(.34),
            data.glow.withOpacity(0),
          ],
        ).createShader(
            Rect.fromCircle(center: knobCenter, radius: glowR)),
    );

    // Верхний блик.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withOpacity(.08),
            Colors.white.withOpacity(0),
          ],
          stops: const [0, .4],
        ).createShader(rect),
    );

    if (isLeft) {
      _paintShopping(canvas, size);
    } else {
      _paintPantry(canvas, size);
    }

    // Нижняя виньетка — читаемость подписей.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0),
            Colors.black.withOpacity(.22),
          ],
          stops: const [.55, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _PuzzleBgPainter old) =>
      old.data.title != data.title ||
          old.data.subtitle != data.subtitle ||
          old.data.badge != data.badge ||
          old.data.icon != data.icon ||
          old.knobCenter != knobCenter ||
          old.knobR != knobR ||
          old.isLeft != isLeft;
}

// ═════════════════════════════════════════════════════════
//  ФОКУС-ПАРА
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

  String? _programImage(int index) {
    if (index == 0) {
      final session = widget.fitness.activeSession;
      if (session == null) return null;
      try {
        final p = widget.fitness.programs
            .firstWhere((p) => p.id == session.programId);
        final path = p.backgroundImage;
        return (path != null && path.isNotEmpty) ? path : null;
      } catch (_) {
        return null;
      }
    }
    final path = widget.nutrition.activeProgram?.backgroundImage;
    return (path != null && path.isNotEmpty) ? path : null;
  }

  Color _fg(bool onPhoto) => onPhoto ? Colors.white : _Zal.ink;
  Color _fgSoft(bool onPhoto) =>
      onPhoto ? Colors.white.withOpacity(.80) : _Zal.muted;
  List<Shadow>? _sh(bool onPhoto) =>
      onPhoto ? _photoShadow(opacity: .62, blur: 7) : null;

  @override
  Widget build(BuildContext context) {
    context.watch<ZalThemeProvider>();
    final photo0 = _programImage(0) != null;
    final photo1 = _programImage(1) != null;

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
              onTap: () {
                if (_focus == 0) {
                  _onWorkoutTap();
                } else {
                  _set(0);
                }
              },
              main: _workoutMain(photo0),
              idle: _workoutIdle(photo0),
            ),
            const SizedBox(width: _heroGap),
            _card(
              index: 1,
              width: _focus == 1 ? mainW : idleW,
              accent: _Zal.rose,
              onTap: () {
                if (_focus == 1) {
                  _onNutritionTap();
                } else {
                  _set(1);
                }
              },
              main: _nutritionMain(photo1),
              idle: _nutritionIdle(photo1),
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
              Positioned.fill(child: _pairBackground(index: index)),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    active ? 14 : 8, 12, active ? 14 : 8, 12),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(
                      scale:
                      Tween<double>(begin: .94, end: 1).animate(anim),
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

  Widget _pairBackground({required int index}) {
    final imagePath = _programImage(index);
    if (imagePath != null) {
      return _AppImage(
        path: imagePath,
        fit: BoxFit.cover,
        fallback: ColoredBox(color: _Zal.forest),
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

  Widget _workoutIdle(bool onPhoto) {
    final session = widget.fitness.activeSession;
    final progress =
    session == null ? 0.0 : _safeProgress(session.progressPercent);
    final dayText =
    session != null ? 'Д${session.currentDayIndex + 1}' : '—';
    return _idleShell(
      _Zal.limeDark,
      Icons.play_circle_fill_rounded,
      Text(session != null ? '${(progress * 100).round()}' : dayText,
          style: GoogleFonts.manrope(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: _fg(onPhoto),
              height: 1,
              shadows: _sh(onPhoto))),
      'ТРЕНИР.',
      onPhoto,
    );
  }

  Widget _nutritionIdle(bool onPhoto) {
    final summary = widget.nutrition.getSummaryForDate(DateTime.now());
    return _idleShell(
      _Zal.rose,
      Icons.restaurant_rounded,
      Text('${summary.calories.round()}',
          style: GoogleFonts.manrope(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: _fg(onPhoto),
              height: 1,
              shadows: _sh(onPhoto))),
      'ККАЛ',
      onPhoto,
    );
  }

  Widget _idleShell(Color accent, IconData icon, Widget value,
      String label, bool onPhoto) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: onPhoto
                ? Colors.white.withOpacity(.24)
                : accent.withOpacity(.14),
            shape: BoxShape.circle,
            border: Border.all(
                color: onPhoto
                    ? Colors.white.withOpacity(.55)
                    : accent.withOpacity(.35)),
          ),
          child:
          Icon(icon, size: 17, color: onPhoto ? Colors.white : accent),
        ),
        const SizedBox(height: 10),
        value,
        const SizedBox(height: 4),
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontSize: 7.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
                color: onPhoto ? Colors.white : accent,
                shadows: _sh(onPhoto))),
      ],
    );
  }

  Widget _workoutMain(bool onPhoto) {
    final fitness = widget.fitness;
    final session = fitness.activeSession;
    final wellbeing = fitness.getTodayWellbeing();

    WorkoutProgram? activeProgram;
    if (session != null) {
      try {
        activeProgram =
            fitness.programs.firstWhere((p) => p.id == session.programId);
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
              child: ActiveProgramScreen(
                  program: activeProgram!, isDark: Zal.isDark),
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
                color: onPhoto
                    ? Colors.white.withOpacity(.24)
                    : _Zal.limeDark.withOpacity(.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon,
                  size: 15,
                  color: onPhoto ? Colors.white : _Zal.limeDark),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(eyebrow,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      color: onPhoto ? Colors.white : _Zal.limeDark,
                      shadows: _sh(onPhoto))),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _fg(onPhoto),
                letterSpacing: -.4,
                shadows: _sh(onPhoto))),
        const SizedBox(height: 3),
        Text(description,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontSize: 11,
                color: _fgSoft(onPhoto),
                shadows: _sh(onPhoto))),
        const Spacer(),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(buttonLabel,
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: _fg(onPhoto),
                          shadows: _sh(onPhoto))),
                  const SizedBox(height: 4),
                  Text(
                      session != null
                          ? 'День ${session.currentDayIndex + 1}'
                          : 'Готов?',
                      style: GoogleFonts.inter(
                          fontSize: 9.5,
                          color: _fgSoft(onPhoto),
                          shadows: _sh(onPhoto))),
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
                        backgroundColor: onPhoto
                            ? Colors.white.withOpacity(.35)
                            : _Zal.track,
                        valueColor:
                        AlwaysStoppedAnimation(_Zal.limeDark),
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: _Zal.limeDark, shape: BoxShape.circle),
                    child: Icon(Icons.play_arrow_rounded,
                        color: _Zal.forest, size: 22),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _nutritionMain(bool onPhoto) {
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
                color: onPhoto
                    ? Colors.white.withOpacity(.24)
                    : _Zal.rose.withOpacity(.14),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(Icons.restaurant_rounded,
                  size: 15, color: onPhoto ? Colors.white : _Zal.rose),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text('ПИТАНИЕ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                      color: onPhoto ? Colors.white : _Zal.rose,
                      shadows: _sh(onPhoto))),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(program?.name ?? 'Твой план',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.manrope(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _fg(onPhoto),
                letterSpacing: -.4,
                shadows: _sh(onPhoto))),
        const SizedBox(height: 3),
        Text(
            over
                ? 'Перебор на ${(kcal - kcalGoal).round()} ккал'
                : 'Осталось $remaining ккал',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
                fontSize: 11,
                color: over && !onPhoto ? _Zal.rose : _fgSoft(onPhoto),
                shadows: _sh(onPhoto))),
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
                          color: _fg(onPhoto),
                          height: 1,
                          letterSpacing: -.8,
                          shadows: _sh(onPhoto))),
                  const SizedBox(height: 2),
                  Text('из ${kcalGoal.round()} ккал',
                      style: GoogleFonts.inter(
                          fontSize: 9.5,
                          color: _fgSoft(onPhoto),
                          shadows: _sh(onPhoto))),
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
                        backgroundColor: onPhoto
                            ? Colors.white.withOpacity(.35)
                            : _Zal.track,
                        valueColor: AlwaysStoppedAnimation(
                            over ? _Zal.peach : _Zal.rose),
                      ),
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                        color: over ? _Zal.peach : _Zal.rose,
                        shape: BoxShape.circle),
                    child: Icon(
                        over
                            ? Icons.warning_rounded
                            : Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 20),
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
      activeProgram =
          fitness.programs.firstWhere((p) => p.id == session.programId);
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
              program: activeProgram!, isDark: Zal.isDark),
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

// ═══════════════════════════════════════════════════════════
//  MUSCLE DONUT
// ═══════════════════════════════════════════════════════════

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
  return safe
      .map((value) => minSweep + (value / sum) * distributable)
      .toList();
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
        ..sort(
                (a, b) => math.sin(centers[a]).compareTo(math.sin(centers[b])));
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
      final circularDistance =
      math.min(difference, fullCircle - difference);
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
            color: selected
                ? _Zal.limeDark.withOpacity(.13)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selected
                    ? _Zal.limeDark.withOpacity(.45)
                    : Colors.transparent),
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
    context.watch<ZalThemeProvider>();
    final values = _activeValues;
    final selected = _macroMuscles[_selectedIndex];
    final selectedVolume = widget.muscleVolumes[_selectedIndex];
    final selectedSets = widget.muscleSets[_selectedIndex];
    final selectedExercises =
    widget.muscleExerciseEntries[_selectedIndex];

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
                        color: _Zal.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.05)),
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
                final size =
                Size(constraints.maxWidth, constraints.maxHeight);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) =>
                      _selectFromPosition(details.localPosition, size),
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
                                color: _Zal.ink,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                letterSpacing: .4)),
                      ),
                      Text(
                          values[_selectedIndex] > 0
                              ? 'ЕСТЬ НАГРУЗКА'
                              : 'БЕЗ НАГРУЗКИ',
                          style: GoogleFonts.inter(
                              color: values[_selectedIndex] > 0
                                  ? _Zal.limeDark
                                  : _Zal.muted,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .55)),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(
                          child: _prismValue(
                              'ОБЪЁМ', _formatVolume(selectedVolume))),
                      Expanded(
                          child: _prismValue(
                              'ПОДХОДЫ', selectedSets.round().toString())),
                      Expanded(
                          child: _prismValue('УПРАЖНЕНИЯ',
                              selectedExercises.round().toString())),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: _weekMiniStat('ОБЪЁМ НЕДЕЛИ',
                      _formatVolume(widget.totalVolumeWeek), _Zal.limeDark)),
              const SizedBox(width: 7),
              Expanded(
                  child: _weekMiniStat('АКТИВНЫХ ДНЕЙ',
                      '${widget.activeDaysWeek}/7', _Zal.sage)),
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
                textStyle: GoogleFonts.inter(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .8),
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
                color: _Zal.muted,
                fontSize: 7,
                fontWeight: FontWeight.w900,
                letterSpacing: .4)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w900)),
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
                  color: _Zal.muted,
                  fontSize: 7,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .4)),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: GoogleFonts.manrope(
                    color: accent,
                    fontSize: 14,
                    fontWeight: FontWeight.w900)),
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
  final Color trackSnapshot;
  final Color paperSnapshot;
  final Color inkSnapshot;
  final Color mutedSnapshot;

  _MuscleDonutPainter({
    required this.values,
    required this.selectedIndex,
    required this.metric,
  })  : trackSnapshot = _Zal.track,
        paperSnapshot = _Zal.paper,
        inkSnapshot = _Zal.ink,
        mutedSnapshot = _Zal.muted;

  // Яркая, сочная палитра вместо пастельной.
  static const List<Color> _colors = [
    Color(0xFF7ED321), // лайм
    Color(0xFF1FC9A0), // мята
    Color(0xFFFF9F40), // апельсин
    Color(0xFF4D9DFF), // небо
    Color(0xFFB27CFF), // фиалка
    Color(0xFFFF6B7F), // коралл
    Color(0xFF7C6BFF), // индиго
    Color(0xFF2BC8D6), // циан
  ];

  static const double ringWidth = 40;
  static const double gap = .05;

  static double ringRadiusFor(Size size) {
    return math.min(68.0, math.max(52.0, (size.width - 232) / 2));
  }

  double _safeValue(int index) {
    if (index >= values.length || !values[index].isFinite) return 0;
    return math.max(0, values[index]).toDouble();
  }

  String _valueLabel(int index) {
    final value = _safeValue(index);
    return metric == _RadialMetric.volume
        ? _formatVolume(value)
        : value.round().toString();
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
    final dim = selectedIndex >= 0 && !selected;

    const labelWidth = 92.0;
    const labelHeight = 34.0;
    final labelX = right ? size.width - labelWidth - 2 : 2.0;
    final labelRect =
    Rect.fromLTWH(labelX, labelTop, labelWidth, labelHeight);
    final labelCenterY = labelRect.center.dy;
    final labelEdgeX = right ? labelRect.left : labelRect.right;
    final side = right ? 1.0 : -1.0;

    final anchor = center + direction * (radius + ringWidth / 2 - 2);
    final end = Offset(labelEdgeX, labelCenterY);

    // Одна плавная кубическая кривая вместо «локтя» из отрезка + кривой.
    final control1 = anchor + direction * 22;
    final control2 = Offset(end.dx - side * 24, end.dy);
    final leader = Path()
      ..moveTo(anchor.dx, anchor.dy)
      ..cubicTo(control1.dx, control1.dy, control2.dx, control2.dy, end.dx,
          end.dy);

    canvas.drawPath(
      leader,
      Paint()
        ..color = color.withOpacity(dim ? .25 : (selected ? 1 : .8))
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.6 : 1.7
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    canvas.drawCircle(anchor, selected ? 4.2 : 3.0,
        Paint()..color = color.withOpacity(dim ? .35 : 1));
    canvas.drawCircle(end, selected ? 3.0 : 2.2,
        Paint()..color = color.withOpacity(dim ? .35 : 1));

    final capsule =
    RRect.fromRectAndRadius(labelRect, const Radius.circular(18));

    // Мягкая тень под капсулой.
    canvas.drawRRect(
      capsule.shift(const Offset(0, 3)),
      Paint()
        ..color = Colors.black.withOpacity(dim ? .05 : .10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Фон + лёгкая цветовая тонировка сегмента.
    canvas.drawRRect(capsule, Paint()..color = paperSnapshot);
    canvas.drawRRect(
      capsule,
      Paint()
        ..color = color.withOpacity(dim ? .04 : (selected ? .16 : .09)),
    );

    // Граница.
    canvas.drawRRect(
      capsule,
      Paint()
        ..color = color.withOpacity(dim ? .28 : (selected ? 1 : .72))
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.0 : 1.25
        ..isAntiAlias = true,
    );

    final namePainter = TextPainter(
      text: TextSpan(
        text: _macroMuscles[index].name.toUpperCase(),
        style: TextStyle(
          color: dim ? mutedSnapshot : inkSnapshot,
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
          color: color.withOpacity(dim ? .45 : 1),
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
        canvas,
        Offset(labelRect.center.dx - namePainter.width / 2,
            labelTop + 3.5));
    valuePainter.paint(
        canvas,
        Offset(labelRect.center.dx - valuePainter.width / 2,
            labelTop + 18));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = ringRadiusFor(size);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweeps = _muscleSliceSweeps(values);

    // Мягкая полупрозрачная подложка-кольцо.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackSnapshot.withOpacity(.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringWidth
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
        ..sort(
                (a, b) => math.sin(centers[a]).compareTo(math.sin(centers[b])));
      for (var slot = 0; slot < indices.length; slot++) {
        const top = 31.0;
        final bottom = size.height - 60.0;
        final y = indices.length <= 1
            ? (top + bottom) / 2
            : top + (bottom - top) * slot / (indices.length - 1);
        labelTops[indices[slot]] = y;
      }
    }

    // Сегменты: размытое свечение + чистая дуга сверху.
    for (var i = 0; i < sweeps.length; i++) {
      var segmentStart = -math.pi / 2 - sweeps.first / 2;
      for (var j = 0; j < i; j++) {
        segmentStart += sweeps[j];
      }
      final sweep = sweeps[i];
      final selected = i == selectedIndex;
      final dim = selectedIndex >= 0 && !selected;
      final color = _colors[i % _colors.length];
      final segStart = segmentStart + gap / 2;
      final segSweep = math.max(.003, sweep - gap).toDouble();
      final width = selected ? ringWidth + 6.0 : ringWidth;

      // Свечение (только для активных сегментов) — даёт объём и мягкость.
      if (!dim) {
        canvas.drawArc(
          rect,
          segStart,
          segSweep,
          false,
          Paint()
            ..color = color.withOpacity(selected ? .55 : .28)
            ..style = PaintingStyle.stroke
            ..strokeWidth = width + 9
            ..strokeCap = StrokeCap.butt
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 11)
            ..isAntiAlias = true,
        );
      }

      // Основной сегмент. Выбранный — чуть толще, без жёсткой обводки.
      canvas.drawArc(
        rect,
        segStart,
        segSweep,
        false,
        Paint()
          ..color = dim ? color.withOpacity(.26) : color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.butt
          ..isAntiAlias = true,
      );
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

    final total = List<double>.generate(8, _safeValue)
        .fold<double>(0, (sum, value) => sum + value);
    final centerCaption = switch (metric) {
      _RadialMetric.volume => 'ОБЩИЙ ОБЪЁМ',
      _RadialMetric.sets => 'ВСЕГО ПОДХОДОВ',
      _RadialMetric.exerciseEntries => 'УПРАЖНЕНИЙ',
    };
    final centerValue = metric == _RadialMetric.volume
        ? _formatVolume(total)
        : total.round().toString();

    final captionPainter = TextPainter(
      text: TextSpan(
        text: centerCaption,
        style: TextStyle(
            color: mutedSnapshot,
            fontSize: 8.0,
            fontWeight: FontWeight.w900,
            letterSpacing: .65),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 1,
    )..layout(maxWidth: radius * 1.12);

    final totalPainter = TextPainter(
      text: TextSpan(
        text: centerValue,
        style: TextStyle(
            color: inkSnapshot,
            fontSize: 21,
            fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: radius * 1.2);

    captionPainter.paint(canvas,
        Offset(center.dx - captionPainter.width / 2, center.dy - 16));
    totalPainter.paint(canvas,
        Offset(center.dx - totalPainter.width / 2, center.dy + 1));
  }

  @override
  bool shouldRepaint(covariant _MuscleDonutPainter old) =>
      old.values != values ||
          old.selectedIndex != selectedIndex ||
          old.metric != metric ||
          old.trackSnapshot != trackSnapshot ||
          old.paperSnapshot != paperSnapshot ||
          old.inkSnapshot != inkSnapshot ||
          old.mutedSnapshot != mutedSnapshot;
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
      return Image.asset(source,
          fit: fit, errorBuilder: (_, __, ___) => placeholder);
    }
    if (source.startsWith('http://') || source.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: source,
        fit: fit,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }
    return Image.file(File(source),
        fit: fit, errorBuilder: (_, __, ___) => placeholder);
  }
}

class _AchievementData {
  final String emoji;
  final String title;
  final String description;
  final Color color;
  const _AchievementData(
      this.emoji, this.title, this.description, this.color);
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
        ..color = particle.color.withOpacity(
            (1 - (progress * 0.75)).clamp(0.0, 1.0).toDouble());
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset.zero,
              width: particle.width,
              height: particle.height),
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
  final String fontName;
  final bool isDark;

  const _SettingsSheet({
    required this.backgroundName,
    required this.fontName,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return _SheetFrame(
      heightFactor: 0.50,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetHandle(),
          const SizedBox(height: 18),
          Text('Настроить Zal Life',
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text('Компоновка, фон шапки для каждой темы и шрифт девиза',
              style:
              GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
          const SizedBox(height: 20),
          _SettingsAction(
            icon: Icons.dashboard_customize_rounded,
            title: 'Стиль главного экрана',
            subtitle: 'Выбрать компоновку home',
            onTap: () => Navigator.pop(context, 'style'),
          ),
          const SizedBox(height: 9),
          _SettingsAction(
            icon: Icons.landscape_rounded,
            title: 'Фон главного экрана',
            subtitle:
            '${isDark ? 'Тёмная тема' : 'Светлая тема'} · $backgroundName',
            onTap: () => Navigator.pop(context, 'background'),
          ),
          const SizedBox(height: 9),
          _SettingsAction(
            icon: Icons.font_download_rounded,
            title: 'Шрифт девиза',
            subtitle: '10 характеров · сейчас «$fontName»',
            onTap: () => Navigator.pop(context, 'font'),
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
      decoration: BoxDecoration(
        color: _Zal.canvas,
        borderRadius:
        const BorderRadius.vertical(top: Radius.circular(30)),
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
          color: _Zal.line, borderRadius: BorderRadius.circular(5)),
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
          padding:
          const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                    color: _Zal.sageSoft,
                    borderRadius: BorderRadius.circular(13)),
                child: Icon(icon, color: _Zal.sage, size: 19),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: _Zal.muted, fontSize: 10)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: _Zal.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
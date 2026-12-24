// features/fitness/database/ui/screens/pedometer_screen.dart
//
// ZAL LIFE — PEDOMETER / EDITORIAL (глобальная тема Zal)
//   · Hero — затемнение в тёмной теме и забеление в светлой.
//   · Статистика опущена ниже; переключатель темы вынесен с экрана.
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zal_life/theme/zal_theme.dart';

import 'package:zal_life/features/fitness/providers/pedometer_provider.dart';
import 'package:zal_life/features/fitness/database/ui/screens/journey_view.dart'
    show JourneyView;
import 'package:zal_life/features/fitness/database/ui/screens/activity_log_screen.dart'
    show ActivityLogScreen;

// ═══════════════════════════════════════════════════════════════════
// ПАЛИТРА — фасады к глобальному Zal
// ═══════════════════════════════════════════════════════════════════
class _Zal {
  static Color get canvas => Zal.canvas;
  static Color get paper => Zal.paper;
  static Color get paperAlt => Zal.paperAlt;
  static Color get ink => Zal.ink;
  static Color get muted => Zal.muted;
  static Color get line => Zal.line;
  static Color get forest => Zal.forest;
  static Color get forest2 => Zal.forest2;
  static Color get cobalt => Zal.cobalt;
  static Color get cobaltSoft => Zal.blueSoft;
  static Color get cyan => Zal.cyan;
  static Color get cyanSoft => Zal.blueSoft;
  static Color get amber => Zal.amber;
  static Color get amberSoft => Zal.yellowSoft;
  static Color get coral => Zal.coral;
  static Color get coralSoft => Zal.roseSoft;
  static Color get violet => Zal.violet;
  static Color get violetSoft => Zal.paperAlt;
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

/// Высота нижнего градиента: фотография растворяется в канве под статистикой.
const double _heroFadeTail = 300.0;

/// Компактный интервал между шапкой и главным показателем.
const double _heroBreath = 48.0;

/// Тень под глифами поверх фото — вместо затемняющего/забеляющего слоя.
List<Shadow> _photoShadow({double opacity = .58, double blur = 7}) => [
  Shadow(
    color: Colors.black.withOpacity(opacity),
    blurRadius: blur,
    offset: const Offset(0, 1),
  ),
];

String _rankForLevel(int level) {
  if (level <= 1) return 'Новичок';
  if (level <= 3) return 'Ходок';
  if (level <= 6) return 'Атлет';
  if (level <= 10) return 'Спортсмен';
  if (level <= 20) return 'Профи';
  return 'Легенда';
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

// ═══════════════════════════════════════════════════════════════════
//  SCREEN
// ═══════════════════════════════════════════════════════════════════
class PedometerScreen extends StatefulWidget {
  final bool isDark;
  const PedometerScreen({super.key, this.isDark = true});

  @override
  State<PedometerScreen> createState() => _PedometerScreenState();
}

class _PedometerScreenState extends State<PedometerScreen>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _pulseController;
  late final AnimationController _shimmerController;
  late final AnimationController _entranceController;
  late final AnimationController _confettiController;
  late final List<_ConfettiParticle> _confettiParticles;

  bool _isMonthlyChart = false;
  int _journeyBackgroundIndex = 0;
  bool _reduceMotion = false;
  int _knownLevel = 0;
  bool _levelBaselineSet = false;
  PedometerProvider? _provider;
  String _heroBgImage = 'assets/images/nature_hero4.jpg';
  final Map<bool, String> _heroImagesByTheme = <bool, String>{};
  bool? _lastHeroThemeDark;
  bool _heroPrefsLoading = false;
  bool _heroInitialLoadStarted = false;

  static const _heroBackgrounds = [
    'assets/images/nature_hero.jpg',

    'assets/images/put.jpg',
    'assets/images/put2.jpg',
    'assets/images/shagi.jpg',
    'assets/images/shagi2.jpg',
    'assets/images/shagi3.jpg',
    'assets/images/shagi4.jpg',
    'assets/images/shagi5.jpg',
    'assets/images/shagi6.jpg',
    'assets/images/shagi7.jpg',
    'assets/images/shagi8.jpg',


  ];

  static const _heroBgLabels = {
    'assets/images/nature_hero.jpg': 'Тропа',

    'assets/images/put.jpg': 'Путь 1',
    'assets/images/put2.jpg': 'Путь 2',
  };

  Color get _timeAccent {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return _Zal.yellow;
    if (hour >= 12 && hour < 17) return _Zal.peach;
    if (hour >= 17 && hour < 21) return _Zal.rose;
    return _Zal.blue;
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'Доброй ночи';
    if (hour < 12) return 'Доброе утро';
    if (hour < 17) return 'Добрый день';
    return 'Добрый вечер';
  }

  String get _dateLabel {
    const months = [
      'января', 'февраля', 'марта', 'апреля', 'мая', 'июня',
      'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
    ];
    const days = [
      'Понедельник', 'Вторник', 'Среда', 'Четверг',
      'Пятница', 'Суббота', 'Воскресенье',
    ];
    final now = DateTime.now();
    return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
    _shimmerController =
    AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat();
    _entranceController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1250))
      ..forward();
    _confettiController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200));
    _confettiParticles = _makeConfetti();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<PedometerProvider>();
      _provider = p;
      if (p.isDataLoaded) {
        _knownLevel = p.level;
        _levelBaselineSet = true;
      }
      p.addListener(_onProviderUpdate);
      p.checkPermissionStatus();
    });
  }

  String _heroBackgroundKey(bool isDark) =>
      'pedometer_hero_bg_${isDark ? 'dark' : 'light'}';

  String _defaultHeroBackground(bool isDark) => isDark
      ? 'assets/images/nature_hero4.jpg'
      : 'assets/images/nature_hero3.jpg';

  Future<void> _loadHeroBg() async {
    if (_heroPrefsLoading) return;
    _heroPrefsLoading = true;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final legacy = prefs.getString('pedometer_hero_bg');
    final darkImage = prefs.getString(_heroBackgroundKey(true)) ??
        (isDark ? legacy : null) ?? _defaultHeroBackground(true);
    final lightImage = prefs.getString(_heroBackgroundKey(false)) ??
        (!isDark ? legacy : null) ?? _defaultHeroBackground(false);
    setState(() {
      _heroImagesByTheme[true] = darkImage;
      _heroImagesByTheme[false] = lightImage;
      _heroBgImage = isDark ? darkImage : lightImage;
      _lastHeroThemeDark = isDark;
      _journeyBackgroundIndex =
          (prefs.getInt('pedometer_journey_bg_index') ?? 0).clamp(0, 1).toInt();
    });
    _heroPrefsLoading = false;
  }

  Future<void> _syncHeroBackgroundForTheme() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_lastHeroThemeDark == isDark) return;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || (Theme.of(context).brightness == Brightness.dark) != isDark) {
      return;
    }
    final image = prefs.getString(_heroBackgroundKey(isDark)) ??
        _defaultHeroBackground(isDark);
    if (!mounted) return;
    setState(() {
      _heroImagesByTheme[isDark] = image;
      _heroBgImage = image;
      _lastHeroThemeDark = isDark;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!_heroInitialLoadStarted) {
      _heroInitialLoadStarted = true;
      _loadHeroBg();
    } else {
      _syncHeroBackgroundForTheme();
    }
  }

  @override
  void dispose() {
    _provider?.removeListener(_onProviderUpdate);
    _scrollController.dispose();
    _pulseController.dispose();
    _shimmerController.dispose();
    _entranceController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  Duration _dur(int ms) =>
      _reduceMotion ? Duration.zero : Duration(milliseconds: ms);

  void _onProviderUpdate() {
    if (!mounted) return;
    final p = _provider;
    if (p == null) return;
    if (!_levelBaselineSet) {
      if (p.isDataLoaded) {
        _knownLevel = p.level;
        _levelBaselineSet = true;
      }
      return;
    }
    if (p.level > _knownLevel) {
      _knownLevel = p.level;
      _showLevelUpDialog(p.level);
      _confettiController.forward(from: 0);
    }
    final m = p.pendingMilestone;
    if (m != null) {
      _showMilestoneSnackbar(m);
      p.acknowledgeMilestone(m);
    }
    final newA = p.newAchievements;
    if (newA.isNotEmpty) {
      p.acknowledgeAchievements();
      Future<void>.delayed(const Duration(milliseconds: 3600), () {
        if (mounted) _queueAchievements(newA);
      });
    }
  }

  Future<void> _queueAchievements(List<Achievement> list) async {
    for (final a in list) {
      if (!mounted) return;
      _showAchievementSnackbar(a);
      await Future<void>.delayed(const Duration(seconds: 4));
    }
  }

  List<_ConfettiParticle> _makeConfetti() {
    final random = math.Random(73);
    final colors = [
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

  void _openJournal(PedometerProvider pedo, {int initialTab = 0}) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ActivityLogScreen(
          history: pedo.history,
          achievements: pedo.achievements,
          goal: pedo.goal,
          currentStreak: pedo.currentStreak,
          level: pedo.level,
          achievementPoints: pedo.achievementPoints,
          levelProgress: pedo.levelProgress,
          heightCm: pedo.heightCm,
          weightKg: pedo.weightKg,
          accentColor: _timeAccent,
          initialTab: initialTab,
        ),
      ),
    );
  }

  void _openJourney(PedometerProvider pedo) {
    HapticFeedback.mediumImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JourneyView(
          walkedKm: pedo.totalDistanceKmAllTime,
          totalSteps: pedo.totalStepsAllTime,
          onBack: () => Navigator.pop(context),
        ),
      ),
    );
  }

  Future<void> _refresh() async {
    HapticFeedback.mediumImpact();
    try {
      await _provider?.refreshFromNative();
    } catch (_) {}
    if (mounted) setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 350));
    HapticFeedback.lightImpact();
  }

  // ═════════════════════════════════════════════════════════
  //  SETTINGS + BACKGROUND PICKER
  // ═════════════════════════════════════════════════════════
  String _heroImageForTheme(bool isDark) =>
      _heroImagesByTheme[isDark] ?? _defaultHeroBackground(isDark);

  Widget _heroPreview(String path) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(
      width: 44,
      height: 44,
      child: _AppImage(
        path: path,
        fit: BoxFit.cover,
        fallback: ColoredBox(color: _Zal.sageSoft),
      ),
    ),
  );

  Future<void> _openSettings() async {
    HapticFeedback.selectionClick();
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _SheetFrame(
        heightFactor: 0.68,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHandle(),
            const SizedBox(height: 18),
            Text('НАСТРОЙКИ ЭКРАНА',
                style: GoogleFonts.inter(
                    color: _Zal.sage,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.8)),
            const SizedBox(height: 4),
            Text('Шагомер',
                style: GoogleFonts.manrope(
                    color: _Zal.ink, fontSize: 21, fontWeight: FontWeight.w900)),
            const SizedBox(height: 18),
            _SettingsAction(
              icon: Icons.dark_mode_rounded,
              title: 'Фон тёмной темы',
              subtitle: 'Сейчас: ${_heroBgLabels[_heroImageForTheme(true)] ?? 'Закат 3'}',
              trailing: _heroPreview(_heroImageForTheme(true)),
              onTap: () => Navigator.pop(ctx, 'background_dark'),
            ),
            const SizedBox(height: 9),
            _SettingsAction(
              icon: Icons.light_mode_rounded,
              title: 'Фон светлой темы',
              subtitle: 'Сейчас: ${_heroBgLabels[_heroImageForTheme(false)] ?? 'Закат 2'}',
              trailing: _heroPreview(_heroImageForTheme(false)),
              onTap: () => Navigator.pop(ctx, 'background_light'),
            ),
            const SizedBox(height: 9),
            _SettingsAction(
              icon: Icons.straighten_rounded,
              title: 'Калибровка',
              subtitle: 'Рост и вес для расчётов',
              onTap: () => Navigator.pop(ctx, 'calibration'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'background_dark') {
      await _openBackgroundPicker(true);
    } else if (action == 'background_light') {
      await _openBackgroundPicker(false);
    } else if (action == 'calibration') {
      final p = _provider;
      if (p != null) _showCalibration(p);
    }
  }

  Future<void> _openBackgroundPicker(bool isDark) async {
    HapticFeedback.selectionClick();
    final currentImage = _heroImageForTheme(isDark);
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _BackgroundPickerSheet(
        selected: currentImage,
        backgrounds: _heroBackgrounds,
        labels: _heroBgLabels,
        title: isDark ? 'Фон тёмной темы' : 'Фон светлой темы',
      ),
    );
    if (result != null && result != currentImage) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_heroBackgroundKey(isDark), result);
      // Legacy key оставляем для совместимости со старыми версиями экрана.
      if (isDark == (Theme.of(context).brightness == Brightness.dark)) {
        await prefs.setString('pedometer_hero_bg', result);
      }
      if (mounted) {
        setState(() {
          _heroImagesByTheme[isDark] = result;
          if (isDark == (Theme.of(context).brightness == Brightness.dark)) {
            _heroBgImage = result;
          }
        });
      }
      HapticFeedback.lightImpact();
    }
  }

  // ═════════════════════════════════════════════════════════
  //  BUILD
  // ═════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    // Подписка на глобальную тему — весь экран пересобирается.
    context.watch<ZalThemeProvider>();

    final pedo = context.watch<PedometerProvider>();
    final accent = pedo.goalReached ? _Zal.limeDark : _timeAccent;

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
              onRefresh: _refresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(child: _hero(pedo, accent)),
                  SliverToBoxAdapter(child: _appear(.12, _metricStrip(pedo))),
                  if (pedo.isContinuousWalk)
                    SliverToBoxAdapter(
                        child: _appear(.16, Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                          child: _activeWalkBanner(pedo),
                        ))),
                  SliverToBoxAdapter(child: _appear(.22, _progressSection(pedo))),
                  SliverToBoxAdapter(child: _appear(.34, _journeySection(pedo))),
                  SliverToBoxAdapter(child: _appear(.52, _detailsSection(pedo))),
                  SliverToBoxAdapter(child: _appear(.68, _rewardsSection(pedo))),
                  if (pedo.permissionDenied)
                    SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                          child: _permissionCard(pedo),
                        )),
                  SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 36, 20, 132),
                        child: Row(children: [
                          Container(
                              width: 24,
                              height: 1,
                              color: _Zal.sage.withOpacity(.55)),
                          const SizedBox(width: 10),
                          Text('MOVE WITH INTENTION',
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.8)),
                          const Spacer(),
                          Text('Z / 01',
                              style: GoogleFonts.manrope(
                                  color: _Zal.muted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2)),
                        ]),
                      )),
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
    if (_reduceMotion) return child;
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
              offset: Offset(0, 25 * (1 - eased)), child: content),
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
            painter: _ConfettiPainter(progress, _confettiParticles));
      },
    );
  }

  // ═════════════════════════════════════════════════════════
  //  HERO
  //  Фото остаётся натуральным. В канву растворяется только нижний край.
  // ═════════════════════════════════════════════════════════
  Widget _hero(PedometerProvider pedo, Color accent) {
    final pct = (pedo.progress * 100).round();
    final ratio = pedo.progress.clamp(0.0, 1.0).toDouble();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final heroText = isDark ? Colors.white : const Color(0xFF17231D);
    final heroMuted = isDark
        ? Colors.white.withOpacity(.78)
        : const Color(0xFF263B30).withOpacity(.72);
    final heroLine = isDark
        ? Colors.white.withOpacity(.30)
        : const Color(0xFF263B30).withOpacity(.22);
    final heroShadow = isDark
        ? _photoShadow(opacity: .48, blur: 8)
        : _photoShadow(opacity: .42, blur: 7);

    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          Positioned.fill(
            child: _AppImage(
              path: _heroBgImage,
              fit: BoxFit.cover,
              fallback: ColoredBox(color: _Zal.forest),
            ),
          ),
          // Нижний градиент расположен ПОВЕРХ фото и проходит за метриками:
          // последняя строка статистики визуально стоит у нижнего края шапки.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: _heroFadeTail,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _Zal.canvas.withOpacity(0),
                      _Zal.canvas.withOpacity(.12),
                      _Zal.canvas.withOpacity(.34),
                      _Zal.canvas.withOpacity(.66),
                      _Zal.canvas.withOpacity(.88),
                      _Zal.canvas,
                    ],
                    stops: const [0, .12, .32, .56, .80, 1],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: -72,
            top: 105,
            child: IgnorePointer(
              child: CustomPaint(
                size: const Size(300, 300),
                painter: _TopographicPainter(
                  color: heroText.withOpacity(isDark ? .10 : .075),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ZAL / MOVEMENT',
                            style: GoogleFonts.inter(
                              color: heroMuted,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.0,
                              shadows: heroShadow,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'ШАГОМЕР',
                            style: GoogleFonts.manrope(
                              color: heroText,
                              fontSize: 21,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.8,
                              shadows: heroShadow,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      _glassBtn(Icons.tune_rounded, _openSettings),
                    ],
                  ),
                  SizedBox(height: _heroBreath),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'ШАГИ СЕГОДНЯ',
                              style: GoogleFonts.inter(
                                color: heroMuted,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                                shadows: heroShadow,
                              ),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _fmt(pedo.steps),
                                style: GoogleFonts.manrope(
                                  color: heroText,
                                  fontSize: 58,
                                  height: 1,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -3.8,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  shadows: heroShadow,
                                ),
                              ),
                            ),
                            const SizedBox(height: 9),
                            Row(
                              children: [
                                Text(
                                  _fmt(pedo.goal),
                                  style: GoogleFonts.inter(
                                    color: heroText.withOpacity(.94),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    shadows: heroShadow,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'ДНЕВНАЯ ЦЕЛЬ',
                                  style: GoogleFonts.inter(
                                    color: heroMuted,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                    shadows: heroShadow,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 4,
                        child: SizedBox(
                          height: 142,
                          child: CustomPaint(
                            painter: _SwissGaugePainter(
                              progress: ratio,
                              track: heroText.withOpacity(.22),
                              active: _Zal.lime,
                              tickColor: heroText.withOpacity(.58),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '$pct%',
                                  style: GoogleFonts.manrope(
                                    color: heroText,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -1.5,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    shadows: heroShadow,
                                  ),
                                ),
                                Text(
                                  pedo.goalReached ? 'ГОТОВО' : 'ВЫПОЛНЕНО',
                                  style: GoogleFonts.inter(
                                    color: heroMuted,
                                    fontSize: 8,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1,
                                    shadows: heroShadow,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  Container(height: 1, color: heroLine),
                  const SizedBox(height: 13),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _heroMeta(
                          '01', '${pedo.activeMinutes} МИН',
                          'АКТИВНОЕ ВРЕМЯ', isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: _heroMeta(
                          '02', '${pedo.distanceKm.toStringAsFixed(2)} КМ',
                          'ДИСТАНЦИЯ', isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: _heroMeta(
                          '03', '${pedo.calories.round()} ККАЛ',
                          'ЭНЕРГИЯ', isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: _heroMeta(
                          '04', '${pedo.averageSpeed.toStringAsFixed(1)} КМ/Ч',
                          'СРЕДНИЙ ТЕМП', isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroMeta(
      String index,
      String value,
      String label, {
        required bool isDark,
      }) {
    final primary = isDark ? Colors.white : _Zal.ink;
    final secondary = isDark
        ? Colors.white.withOpacity(.72)
        : _Zal.ink.withOpacity(.66);
    final shadows = isDark ? _photoShadow(opacity: .38, blur: 5) : <Shadow>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          index,
          style: GoogleFonts.inter(
            color: _Zal.lime,
            fontSize: 8,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            shadows: shadows,
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: GoogleFonts.manrope(
              color: primary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
              shadows: shadows,
            ),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 2,
          style: GoogleFonts.inter(
            color: secondary,
            fontSize: 7,
            fontWeight: FontWeight.w700,
            letterSpacing: .65,
            height: 1.2,
            shadows: shadows,
          ),
        ),
      ],
    );
  }

  Widget _glassBtn(IconData icon, VoidCallback onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark ? Colors.white : _Zal.ink;
    return Material(
      color: (isDark ? Colors.black : Colors.white).withOpacity(.22),
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            border: Border.all(color: foreground.withOpacity(.28)),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: foreground, size: 17),
        ),
      ),
    );
  }

  Widget _heroRing(PedometerProvider pedo, Color accent, int goalPct) {
    const size = 256.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.05),
              border:
              Border.all(color: Colors.white.withOpacity(0.12), width: 1.2),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: _dur(1400),
            curve: Curves.easeOutExpo,
            builder: (_, v, __) => CustomPaint(
              size: const Size(size, size),
              painter: _MultiRingPainter(
                stepProgress: pedo.progress * v,
                distanceProgress:
                (pedo.distanceKm / 8.0).clamp(0.0, 1.0).toDouble() * v,
                calorieProgress:
                (pedo.calories / 500.0).clamp(0.0, 1.0).toDouble() * v,
                activeProgress:
                (pedo.activeMinutes / 30.0).clamp(0.0, 1.0).toDouble() * v,
                stepColor: accent,
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.directions_walk_rounded, color: accent, size: 20),
              const SizedBox(height: 4),
              SizedBox(
                width: 116,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: pedo.steps.toDouble()),
                    duration: _dur(1000),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) => Text(
                      _number(v.round()),
                      style: GoogleFonts.manrope(
                        color: Colors.white,
                        fontSize: 44,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2.0,
                        height: 1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        shadows: [
                          Shadow(
                              color: Colors.black.withOpacity(0.45),
                              blurRadius: 12),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'из ${_fmt(pedo.goal)} · $goalPct%',
                style: GoogleFonts.inter(
                  color: Colors.white.withOpacity(0.78),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroPills(PedometerProvider pedo) {
    final active = pedo.isWalking;
    final goalReached = pedo.goalReached;
    final remaining = (pedo.goal - pedo.steps).clamp(0, pedo.goal).toInt();
    return Wrap(
      alignment: WrapAlignment.center,
      runSpacing: 8,
      spacing: 8,
      children: [
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, _) => _glassChip(
            leading: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: active ? _Zal.lime : Colors.white.withOpacity(0.65),
                shape: BoxShape.circle,
                boxShadow: active
                    ? [
                  BoxShadow(
                    color: _Zal.lime.withOpacity(
                        0.35 + _pulseController.value * 0.35),
                    blurRadius: 8,
                    spreadRadius: 1,
                  )
                ]
                    : null,
              ),
            ),
            text: active
                ? 'В ДВИЖЕНИИ'
                : (goalReached ? 'ЦЕЛЬ ДОСТИГНУТА' : 'СЕГОДНЯ'),
          ),
        ),
        if (pedo.currentStreak > 0)
          _glassChip(
            leading: const Text('🔥', style: TextStyle(fontSize: 11)),
            text: '${pedo.currentStreak} ДН.',
          ),
        _glassChip(
          leading: Icon(
            goalReached ? Icons.check_circle_rounded : Icons.flag_outlined,
            size: 12,
            color: goalReached ? _Zal.lime : Colors.white,
          ),
          text: goalReached ? 'ЦЕЛЬ ДНЯ' : 'ЕЩЁ ${_fmt(remaining)}',
        ),
      ],
    );
  }

  Widget _glassChip({Widget? leading, required String text}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.32),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Colors.white.withOpacity(0.16), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 6)],
          Text(
            text,
            style: GoogleFonts.inter(
              color: Colors.white,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: .6,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  METRIC STRIP + EDITORIAL ACTIONS
  // ═════════════════════════════════════════════════════════
  Widget _metricStrip(PedometerProvider pedo) {
    final leftColor = _Zal.lime;
    final rightColor = _Zal.paper;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
      child: SizedBox(
        height: 66,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              children: [
                Expanded(
                  child: Material(
                    color: leftColor,
                    borderRadius:
                    const BorderRadius.horizontal(left: Radius.circular(15)),
                    child: InkWell(
                      borderRadius:
                      const BorderRadius.horizontal(left: Radius.circular(15)),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _openJournal(pedo);
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 20, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.menu_book_rounded,
                                color: _Zal.forest, size: 18),
                            const SizedBox(width: 9),
                            Flexible(
                                child: Text('ОТКРЫТЬ ЖУРНАЛ',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                        color: _Zal.forest,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: .65))),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Material(
                    color: rightColor,
                    borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(15)),
                    child: InkWell(
                      borderRadius:
                      const BorderRadius.horizontal(right: Radius.circular(15)),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _editGoal(pedo);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(15)),
                          border: Border.all(color: _Zal.line),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.tune_rounded, color: _Zal.ink, size: 18),
                            const SizedBox(width: 9),
                            Flexible(
                                child: Text('ИЗМЕНИТЬ ЦЕЛЬ',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                        color: _Zal.ink,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: .65))),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            IgnorePointer(
              child: Container(
                width: 25,
                height: 25,
                decoration: BoxDecoration(
                  color: rightColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: _Zal.line, width: 1),
                  boxShadow: [
                    BoxShadow(color: Zal.cardShadow, blurRadius: 5)
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _editorialAction(
      IconData icon, String label, VoidCallback onTap, bool filled) {
    final fg = filled ? _Zal.forest : _Zal.ink;
    return Material(
      color: filled ? _Zal.lime : _Zal.paper,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: filled ? _Zal.lime : _Zal.line),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 8),
              Text(label,
                  style: GoogleFonts.inter(
                      color: fg,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .65)),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  ACTIVE WALK BANNER
  // ═════════════════════════════════════════════════════════
  Widget _activeWalkBanner(PedometerProvider pedo) {
    return Container(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
        decoration: BoxDecoration(
            color: _Zal.sageSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _Zal.sage.withOpacity(.30)),
            boxShadow: [
              BoxShadow(
                  color: Zal.cardShadow,
                  blurRadius: 18,
                  offset: const Offset(0, 7)),
            ]),
        child: Row(children: [
          AnimatedBuilder(
              animation: _pulseController,
              builder: (_, __) => Transform.scale(
                  scale: 1 + _pulseController.value * .08,
                  child: Icon(Icons.directions_walk_rounded,
                      color: _Zal.sage, size: 22))),
          const SizedBox(width: 12),
          Expanded(
              child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('LIVE SESSION',
                    style: GoogleFonts.inter(
                        color: _Zal.sage,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5)),
                const SizedBox(height: 3),
                Text('Прогулка продолжается',
                    style: GoogleFonts.manrope(
                        color: _Zal.ink, fontSize: 13, fontWeight: FontWeight.w700))
              ])),
          Text(
              '${pedo.walkDuration.inMinutes.toString().padLeft(2, '0')}:${(pedo.walkDuration.inSeconds % 60).toString().padLeft(2, '0')}',
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ]));
  }

  Widget _editorialHeading(
      String number, String title, String subtitle, Color accent) =>
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(number,
                style: GoogleFonts.manrope(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1))),
        const SizedBox(width: 12),
        Expanded(
            child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.1)),
              const SizedBox(height: 3),
              Text(subtitle,
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 10, fontWeight: FontWeight.w500))
            ])),
        Container(
            width: 28,
            height: 1,
            margin: const EdgeInsets.only(top: 17),
            color: accent.withOpacity(.7)),
      ]);

  Widget _statTiles(PedometerProvider pedo) {
    final cadence = pedo.cadence;
    return Row(
      children: [
        Expanded(
          child: _statTile(
            Icons.speed_rounded,
            '$cadence',
            'ШАГ/МИН',
            _Zal.rose,
            hint: cadence >= 100 ? 'темп ✓' : 'спокойно',
            onTap: () => _openJournal(pedo),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _statTile(
            Icons.local_fire_department_rounded,
            '${pedo.currentStreak}',
            'СЕРИЯ',
            _Zal.peach,
            hint: pedo.currentStreak > 0 ? 'дней' : '—',
            onTap: () => _openJournal(pedo, initialTab: 1),
          ),
        ),
      ],
    );
  }

  Widget _statTile(IconData icon, String value, String label, Color accent,
      {String? hint, VoidCallback? onTap}) {
    return _PressCard(
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                    color: accent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(9)),
                child: Icon(icon, color: accent, size: 14)),
            const Spacer(),
            Icon(Icons.arrow_outward_rounded, color: _Zal.muted, size: 12),
          ]),
          const SizedBox(height: 10),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.7,
                  height: 1,
                  fontFeatures: const [FontFeature.tabularFigures()])),
          const SizedBox(height: 3),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .6)),
          if (hint != null) ...[
            const SizedBox(height: 3),
            Text(hint,
                style: GoogleFonts.inter(
                    color: accent,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()])),
          ],
        ],
      ),
    );
  }

  Widget _activityTimeCard(PedometerProvider pedo) {
    final rate = pedo.steps > 0
        ? (pedo.activeMinutes / (pedo.steps / 1000)).toStringAsFixed(1)
        : '—';
    return _PressCard(
      onTap: () => _openJournal(pedo, initialTab: 0),
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          _TinyIcon(
              icon: Icons.timer_rounded,
              color: _Zal.sage,
              background: _Zal.sageSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('АКТИВНОЕ ВРЕМЯ',
                    style: GoogleFonts.inter(
                        color: _Zal.sage,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4)),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('${pedo.activeMinutes} мин',
                        style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text('· $rate мин/1000',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: _Zal.paperAlt,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: _Zal.line)),
            child: Text('История',
                style: GoogleFonts.inter(
                    color: _Zal.sage, fontSize: 10, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _goalCard(PedometerProvider pedo) {
    const presets = [5000, 8000, 10000, 12000];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.line),
        boxShadow: [
          BoxShadow(
              color: Zal.cardShadow,
              blurRadius: 18,
              offset: const Offset(0, 7)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: _Zal.peachSoft,
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.flag_rounded, color: _Zal.peach, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ДНЕВНАЯ ЦЕЛЬ',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2)),
                    const SizedBox(height: 2),
                    Text('${_fmt(pedo.goal)} шагов',
                        style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.4,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                  ],
                ),
              ),
              Material(
                color: _Zal.peachSoft,
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _editGoal(pedo);
                  },
                  child: Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text('Изменить',
                        style: GoogleFonts.inter(
                            color: _Zal.peach,
                            fontSize: 11,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets.map((p) {
              final selected = pedo.goal == p;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  HapticFeedback.selectionClick();
                  pedo.setGoal(p);
                },
                child: AnimatedContainer(
                  duration: _dur(160),
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? _Zal.lime : _Zal.paperAlt,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: selected ? _Zal.lime : _Zal.line, width: 1.2),
                  ),
                  child: Text(_fmt(p),
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected ? _Zal.forest : _Zal.muted,
                          fontFeatures: const [FontFeature.tabularFigures()])),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  01 · ПРОГРЕСС
  // ═════════════════════════════════════════════════════════
  Widget _unifiedSectionHeading(String number, String title, String subtitle,
      {Color? accent}) {
    final acc = accent ?? _Zal.cobalt;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(number,
            style: GoogleFonts.manrope(
              color: acc.withOpacity(.62),
              fontSize: 34,
              height: .95,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
            )),
        const SizedBox(width: 13),
        Expanded(
            child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title.toUpperCase(),
                  style: GoogleFonts.inter(
                    color: acc,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.8,
                  )),
              const SizedBox(height: 5),
              Text(subtitle,
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 20,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.65,
                  )),
            ])),
      ],
    );
  }

  Widget _unifiedSurface(
      {required Widget child, EdgeInsets padding = const EdgeInsets.all(16)}) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.transparent, width: 0),
      ),
      child: child,
    );
  }

  Widget _progressSurface({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
    bool secondary = false,
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: _Zal.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: secondary ? _Zal.line : _Zal.cobalt.withOpacity(.35),
          width: secondary ? 1 : 1.25,
        ),
        boxShadow: [
          BoxShadow(
            color: Zal.cardShadow,
            blurRadius: secondary ? 14 : 22,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _unifiedDivider() => Container(
    height: 1,
    margin: const EdgeInsets.symmetric(vertical: 17),
    color: _Zal.line,
  );

  Widget _progressSection(PedometerProvider pedo) {
    final rank = _rankForLevel(pedo.level);
    final unlocked = pedo.achievements.where((a) => a.unlocked).length;
    final total = pedo.achievements.length;
    final progress = pedo.levelProgress.clamp(0.0, 1.0).toDouble();

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 38, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _unifiedSectionHeading('01', 'Твой прогресс',
            'Результат, который складывается из каждого дня',
            accent: _Zal.cobalt),
        const SizedBox(height: 18),
        _progressSurface(
          padding: const EdgeInsets.fromLTRB(17, 17, 17, 16),
          child: Column(children: [
            Row(children: [
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(alignment: Alignment.center, children: [
                  Positioned.fill(
                      child: CustomPaint(
                          painter: _SwissGaugePainter(
                            progress: progress,
                            track: _Zal.track,
                            active: _Zal.cobalt,
                            tickColor: _Zal.muted.withOpacity(.65),
                          ))),
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${pedo.level}',
                        style: GoogleFonts.manrope(
                          color: _Zal.ink,
                          fontSize: 27,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        )),
                    const SizedBox(height: 3),
                    Text('УРОВЕНЬ',
                        style: GoogleFonts.inter(
                          color: _Zal.cobalt,
                          fontSize: 6.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        )),
                  ]),
                ]),
              ),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ТЕКУЩИЙ РАНГ',
                            style: GoogleFonts.inter(
                              color: _Zal.cobalt,
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.35,
                            )),
                        const SizedBox(height: 4),
                        Text(rank.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.manrope(
                              color: _Zal.ink,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -.6,
                            )),
                        const SizedBox(height: 4),
                        Text('${_fmt(pedo.stepsToNextLevel)} шагов до следующего уровня',
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                            )),
                      ])),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: _Zal.track,
                        valueColor: AlwaysStoppedAnimation(_Zal.cobalt),
                      ))),
              const SizedBox(width: 10),
              Text('${(progress * 100).round()}%',
                  style: GoogleFonts.manrope(
                    color: _Zal.cobalt,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )),
            ]),
            _unifiedDivider(),
            Row(children: [
              Icon(Icons.bolt_rounded, color: _Zal.cobalt, size: 18),
              const SizedBox(width: 7),
              Text('${pedo.achievementPoints}',
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )),
              const SizedBox(width: 6),
              Expanded(
                  child: Text('ОЧКОВ РАЗВИТИЯ',
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .9,
                      ))),
              Text('$unlocked/$total',
                  style: GoogleFonts.manrope(
                    color: _Zal.cobalt,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )),
              const SizedBox(width: 4),
              Text('НАГРАД',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 7,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .5,
                  )),
            ]),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: total > 0 ? unlocked / total : 0,
                minHeight: 3,
                backgroundColor: _Zal.track,
                valueColor: AlwaysStoppedAnimation(_Zal.cobalt),
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: () => _openJournal(pedo, initialTab: 1),
              borderRadius: BorderRadius.circular(10),
              child: Row(children: [
                Expanded(
                    child: Text('Открыть коллекцию достижений',
                        style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ))),
                Icon(Icons.arrow_forward_rounded, color: _Zal.cobalt, size: 17),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        _progressSurface(
          secondary: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _comparisonCard(pedo),
            _unifiedDivider(),
            _forecastCard(pedo),
            if (pedo.bestDaySteps > 0) ...[
              _unifiedDivider(),
              _recordCard(pedo),
            ],
            _unifiedDivider(),
            _weeklySummary(pedo),
          ]),
        ),
      ]),
    );
  }

  Widget _comparisonCard(PedometerProvider pedo) {
    final diff = pedo.weekDiffPercent;
    final positive = diff >= 0;
    final color = positive ? _Zal.cobalt : _Zal.coral;
    final thisWeek = pedo.weeklySteps;
    final lastWeek = pedo.lastWeekSteps;
    final maxVal = math.max(thisWeek, lastWeek).clamp(1, 1 << 30).toInt();

    Widget bar(String label, int value, Color tint) {
      final fraction = (value / maxVal).clamp(0.0, 1.0).toDouble();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(label,
              style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 8,
                fontWeight: FontWeight.w800,
                letterSpacing: .8,
              )),
          const Spacer(),
          Text(_number(value),
              style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              )),
        ]),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(children: [
            Container(height: 6, color: _Zal.track),
            FractionallySizedBox(
                widthFactor: fraction,
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                )),
          ]),
        ),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
            child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('СРАВНЕНИЕ НЕДЕЛЬ',
                  style: GoogleFonts.inter(
                    color: _Zal.cobalt,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  )),
              const SizedBox(height: 4),
              Text('Твой темп',
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                  )),
            ])),
        Text('${positive ? '+' : ''}$diff%',
            style: GoogleFonts.manrope(
              color: color,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
              fontFeatures: const [FontFeature.tabularFigures()],
            )),
        const SizedBox(width: 3),
        Icon(positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: color, size: 19),
      ]),
      const SizedBox(height: 17),
      bar('ЭТА НЕДЕЛЯ', thisWeek, _Zal.cobalt),
      const SizedBox(height: 12),
      bar('ПРОШЛАЯ НЕДЕЛЯ', lastWeek, _Zal.muted),
      const SizedBox(height: 10),
      Text(
        positive
            ? 'Активность растёт относительно прошлой недели.'
            : 'Сравни темп и постепенно возвращай регулярность.',
        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 9.5, height: 1.4),
      ),
    ]);
  }

  Widget _comparisonBar(String label, String value, double fraction, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text(label,
              style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1)),
          const Spacer(),
          Text(value,
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ]),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(children: [
            Container(height: 9, color: _Zal.track),
            FractionallySizedBox(
              widthFactor: fraction.clamp(0.0, 1.0).toDouble(),
              child: Container(
                  height: 9,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient:
                    LinearGradient(colors: [color.withOpacity(.45), color]),
                  )),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _forecastCard(PedometerProvider pedo) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInMonth - now.day;
    final projection = pedo.monthlyProjection;
    final monthProgress = (now.day / daysInMonth).clamp(0.0, 1.0).toDouble();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ПРОГНОЗ МЕСЯЦА',
                  style: GoogleFonts.inter(
                    color: _Zal.cobalt,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.3,
                  )),
              const SizedBox(height: 4),
              Text('Если сохранить темп',
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                  )),
            ])),
        SizedBox(
            width: 48,
            height: 48,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: monthProgress,
                    strokeWidth: 3,
                    backgroundColor: _Zal.track,
                    valueColor: AlwaysStoppedAnimation(_Zal.cobalt),
                  )),
              Text('${(monthProgress * 100).round()}%',
                  style: GoogleFonts.manrope(
                    color: _Zal.cobalt,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  )),
            ])),
      ]),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(projection.toStringAsFixed(0),
            style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 37,
              height: .95,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.8,
              fontFeatures: const [FontFeature.tabularFigures()],
            )),
        const SizedBox(width: 8),
        Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('КМ К КОНЦУ МЕСЯЦА',
                style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .7,
                ))),
      ]),
      const SizedBox(height: 13),
      Row(
          children: List.generate(
              daysInMonth,
                  (i) => Expanded(
                child: Container(
                  height: i == now.day - 1 ? 10 : 5,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: i < now.day
                        ? _Zal.cobalt.withOpacity(.75)
                        : _Zal.track,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ))),
      const SizedBox(height: 8),
      Text('$daysLeft ДНЕЙ ДО КОНЦА МЕСЯЦА',
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: 7.5,
            fontWeight: FontWeight.w800,
            letterSpacing: .8,
          )),
    ]);
  }

  Widget _recordCard(PedometerProvider pedo) {
    String dateStr = '';
    try {
      final best =
      pedo.history.where((h) => h.steps == pedo.bestDaySteps).toList();
      if (best.isNotEmpty) {
        final d = best.first.date;
        dateStr = '${d.day}.${d.month.toString().padLeft(2, '0')}';
      }
    } catch (_) {}

    return InkWell(
      onTap: () => _openJournal(pedo, initialTab: 2),
      borderRadius: BorderRadius.circular(12),
      child: Row(children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: _Zal.amberSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(Icons.emoji_events_rounded, color: _Zal.amber, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
            child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ЛИЧНЫЙ РЕКОРД',
                  style: GoogleFonts.inter(
                    color: _Zal.amber,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  )),
              const SizedBox(height: 3),
              Text('${_fmt(pedo.bestDaySteps)} шагов',
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )),
              if (dateStr.isNotEmpty)
                Text('Установлен $dateStr',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 8.5,
                      fontWeight: FontWeight.w500,
                    )),
            ])),
        Icon(Icons.arrow_forward_rounded, color: _Zal.muted, size: 18),
      ]),
    );
  }

  Widget _weeklySummary(PedometerProvider pedo) {
    final last7 = pedo.history.length >= 7
        ? pedo.history.sublist(pedo.history.length - 7)
        : pedo.history;
    final maxSteps =
    last7.map((d) => d.steps).fold<int>(0, (m, v) => math.max(m, v));
    const days = ['П', 'В', 'С', 'Ч', 'П', 'С', 'В'];

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
            child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('НЕДЕЛЬНЫЙ РИТМ',
                  style: GoogleFonts.inter(
                    color: _Zal.cobalt,
                    fontSize: 8,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  )),
              const SizedBox(height: 4),
              Text('Движение по дням',
                  style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.5,
                  )),
            ])),
        Text('${pedo.weeklyDistance.toStringAsFixed(1)} км',
            style: GoogleFonts.manrope(
              color: _Zal.cobalt,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            )),
      ]),
      const SizedBox(height: 4),
      Text('ПРОЙДЕНО ЗА 7 ДНЕЙ',
          style: GoogleFonts.inter(
            color: _Zal.muted,
            fontSize: 7,
            fontWeight: FontWeight.w800,
            letterSpacing: .8,
          )),
      if (last7.isNotEmpty) ...[
        const SizedBox(height: 16),
        SizedBox(
            height: 78,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(last7.length, (i) {
                final d = last7[i];
                final frac = maxSteps > 0 ? d.steps / maxSteps : 0.0;
                final reached = d.steps >= pedo.goal;
                return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < last7.length - 1 ? 7 : 0),
                      child:
                      Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                        Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: AnimatedContainer(
                                duration: _dur(420 + i * 35),
                                width: double.infinity,
                                height: 62 * frac + 3,
                                decoration: BoxDecoration(
                                  color: reached
                                      ? _Zal.cobalt
                                      : _Zal.cobalt.withOpacity(.22 + .48 * frac),
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(5)),
                                ),
                              ),
                            )),
                        const SizedBox(height: 6),
                        Text(days[d.date.weekday - 1],
                            style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                            )),
                      ]),
                    ));
              }),
            )),
      ],
    ]);
  }

  Widget _activityScore(PedometerProvider pedo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          SizedBox(
            width: 66,
            height: 66,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: (pedo.activityScore / 100).clamp(0.0, 1.0).toDouble(),
                    strokeWidth: 4,
                    backgroundColor: _Zal.track,
                    valueColor: AlwaysStoppedAnimation(_timeAccent),
                  )),
              Text('${pedo.activityScore}',
                  style: GoogleFonts.manrope(
                    color: _timeAccent,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  )),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
              child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('ИНДЕКС АКТИВНОСТИ',
                    style: GoogleFonts.inter(
                      color: _timeAccent,
                      fontSize: 8,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    )),
                const SizedBox(height: 3),
                Text('Твой сегодняшний импульс',
                    style: GoogleFonts.manrope(
                      color: _Zal.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    )),
                Text('из 100 возможных баллов',
                    style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                    )),
              ])),
        ]),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          _miniStat('🔥', '${pedo.calories.round()}', 'ККАЛ', _Zal.peach),
          _miniStat('⏱', '${pedo.activeMinutes}', 'МИН', _Zal.rose),
          _miniStat('↗', pedo.averageSpeed.toStringAsFixed(1), 'КМ/Ч', _Zal.blue),
          _miniStat('✦', _fmt(pedo.bestDaySteps), 'РЕКОРД', _Zal.yellow),
        ]),
      ],
    );
  }

  Widget _miniStat(String emoji, String value, String label, Color color) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 5),
        Text(value,
            style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                letterSpacing: -.4,
                fontFeatures: const [FontFeature.tabularFigures()])),
        const SizedBox(height: 2),
        Text(label,
            style: GoogleFonts.inter(
                color: color,
                fontSize: 8.5,
                fontWeight: FontWeight.w800,
                letterSpacing: .4)),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════
  //  02 · ПУТЬ — ТРАНССИБ (фото без забеления)
  // ═════════════════════════════════════════════════════════
  static const List<String> _journeyBackgrounds = [
    'assets/images/put.jpg',
    'assets/images/put2.jpg',
  ];

  Future<void> _toggleJourneyBackground() async {
    final next = (_journeyBackgroundIndex + 1) % _journeyBackgrounds.length;
    if (mounted) setState(() => _journeyBackgroundIndex = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('pedometer_journey_bg_index', next);
  }

  Widget _journeySection(PedometerProvider pedo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 42, 20, 18),
          child: _editorialHeading(
            '02',
            'МАРШРУТ',
            'Большая дистанция начинается с одного шага',
            _Zal.sage,
          ),
        ),
        _transsibCard(pedo),
      ],
    );
  }

  Widget _transsibCard(PedometerProvider pedo) {
    const totalRoute = 9300.0;
    final walked = pedo.totalDistanceKmAllTime;
    final progress = (walked / totalRoute).clamp(0.0, 1.0).toDouble();
    final remaining = (totalRoute - walked).clamp(0.0, totalRoute).toDouble();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openJourney(pedo),
      child: Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: _Zal.forest,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _Zal.line),
          boxShadow: [
            BoxShadow(
                color: Zal.cardShadow,
                blurRadius: 20,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Stack(
          children: [
            // Фото как есть. Никакого забеления/затемнения.
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  _journeyBackgrounds[_journeyBackgroundIndex],
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  errorBuilder: (_, __, ___) => DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_Zal.forest, _Zal.forest2],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter:
                  _TopographicPainter(color: Colors.white.withOpacity(.09)),
                ),
              ),
            ),
            Positioned(
              right: -42,
              top: 72,
              child: IgnorePointer(
                child: Text(
                  'Транссиб',
                  style: GoogleFonts.manrope(
                    color: Colors.white.withOpacity(.07),
                    fontSize: 74,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -5,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 15, 20, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _Zal.lime,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                                color: _Zal.lime.withOpacity(.55),
                                blurRadius: 9),
                          ],
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'ТРАНССИБИРСКАЯ МАГИСТРАЛЬ',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            color: _Zal.lime,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.55,
                            shadows: _photoShadow(opacity: .6, blur: 5),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _toggleJourneyBackground,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(.38),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: Colors.white.withOpacity(.30)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.wallpaper_rounded,
                                  color: Colors.white, size: 13),
                              const SizedBox(width: 5),
                              Text(
                                '${_journeyBackgroundIndex + 1}/2',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: .5,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.swap_horiz_rounded,
                                  color: Colors.white, size: 13),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Icon(Icons.north_east_rounded,
                          color: Colors.white.withOpacity(.85), size: 19),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Text(
                    'МОСКВА',
                    style: GoogleFonts.inter(
                      color: Colors.white.withOpacity(.72),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3.2,
                      shadows: _photoShadow(opacity: .55, blur: 5),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'ВЛАДИВОСТОК',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontSize: 30,
                      height: 1.02,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1.35,
                      shadows: _photoShadow(opacity: .65, blur: 12),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '9 300 КМ  ·  ОТ МОСКВЫ ДО ТИХОГО ОКЕАНА',
                    style: GoogleFonts.inter(
                      color: _Zal.lime,
                      fontSize: 7,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .8,
                      shadows: _photoShadow(opacity: .6, blur: 5),
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'ТВОЙ ПУТЬ',
                        style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(.75),
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.8,
                          shadows: _photoShadow(opacity: .55, blur: 5),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${(progress * 100).toStringAsFixed(2)}%',
                        style: GoogleFonts.manrope(
                          color: _Zal.lime,
                          fontSize: 19,
                          height: 1,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -.8,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          shadows: _photoShadow(opacity: .6, blur: 7),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: 43,
                    width: double.infinity,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _RouteLinePainter(
                              progress: progress,
                              active: _Zal.lime,
                              inactive: Colors.white.withOpacity(.38),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment(progress * 2 - 1, .05),
                          child: Transform.rotate(
                            angle: .72,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: _Zal.lime,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: _Zal.lime.withOpacity(.45),
                                    blurRadius: 16,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(Icons.navigation_rounded,
                                  color: _Zal.forest, size: 11),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _routeStation('МОСКВА', 'СТАРТ', true),
                      _routeStation('ЕКАТЕРИНБУРГ', 'УРАЛ', progress >= .25),
                      _routeStation('НОВОСИБИРСК', 'СИБИРЬ', progress >= .5),
                      _routeStation('ИРКУТСК', 'БАЙКАЛ', progress >= .75),
                      _routeStation('ВЛАДИВОСТОК', 'ФИНИШ', progress >= 1),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Container(
                      height: 1, color: Colors.white.withOpacity(.28)),
                  const SizedBox(height: 9),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              walked.toStringAsFixed(1),
                              style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: 28,
                                height: .98,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.8,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                                shadows: _photoShadow(opacity: .62, blur: 10),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'КИЛОМЕТРОВ ПРОЙДЕНО',
                              style: GoogleFonts.inter(
                                color: _Zal.lime,
                                fontSize: 8,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.15,
                                shadows: _photoShadow(opacity: .6, blur: 5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            remaining >= 1000
                                ? '${(remaining / 1000).toStringAsFixed(2)} тыс. км'
                                : '${remaining.toStringAsFixed(0)} км',
                            style: GoogleFonts.manrope(
                              color: Colors.white.withOpacity(.92),
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                              shadows: _photoShadow(opacity: .58, blur: 6),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'ДО ТИХОГО ОКЕАНА',
                            style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(.68),
                              fontSize: 7,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.05,
                              shadows: _photoShadow(opacity: .5, blur: 4),
                            ),
                          ),
                        ],
                      ),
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

  Widget _routeStation(String city, String region, bool reached) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: reached ? _Zal.lime : Colors.white.withOpacity(.45),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            city,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: GoogleFonts.inter(
              color: reached ? Colors.white : Colors.white.withOpacity(.62),
              fontSize: 6.5,
              fontWeight: FontWeight.w900,
              letterSpacing: .15,
              shadows: _photoShadow(opacity: .58, blur: 4),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            region,
            style: GoogleFonts.inter(
              color: Colors.white.withOpacity(.58),
              fontSize: 6,
              fontWeight: FontWeight.w700,
              letterSpacing: .55,
              shadows: _photoShadow(opacity: .5, blur: 3),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  03 · АНАЛИТИКА
  // ═════════════════════════════════════════════════════════
  Widget _detailsSection(PedometerProvider pedo) {
    final hasZones =
        (pedo.zone1Minutes + pedo.zone2Minutes + pedo.zone3Minutes) > 0;
    final hasHours = pedo.hourlySteps.isNotEmpty;
    final avg = pedo.history.isEmpty
        ? 0
        : pedo.history.fold<int>(0, (sum, day) => sum + day.steps) /
        pedo.history.length;
    final activeDays = pedo.history.where((d) => d.steps >= pedo.goal).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 38, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _unifiedSectionHeading('03', 'Аналитика',
            'Твой рисунок активности за день и за месяц',
            accent: _Zal.cyan),
        const SizedBox(height: 18),
        _unifiedSurface(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: _analyticsKpi(
                      'СРЕДНЕЕ / ДЕНЬ', _fmt(avg.round()), 'шагов', _Zal.cyan)),
              const SizedBox(width: 12),
              Expanded(
                  child: _analyticsKpi(
                      'ДНЕЙ С ЦЕЛЬЮ', '$activeDays', 'за период', _Zal.cyan)),
            ]),
            _unifiedDivider(),
            Row(children: [
              Text('01',
                  style: GoogleFonts.manrope(
                      color: _Zal.cyan,
                      fontSize: 10,
                      fontWeight: FontWeight.w900)),
              const SizedBox(width: 9),
              Text('КАРТА ПРИВЫЧКИ',
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  )),
              const Spacer(),
              Text('28 ДНЕЙ',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .8,
                  )),
            ]),
            const SizedBox(height: 12),
            _heatmap(pedo),
            if (hasHours) ...[
              _unifiedDivider(),
              Row(children: [
                Text('02',
                    style: GoogleFonts.manrope(
                        color: _Zal.cyan,
                        fontSize: 10,
                        fontWeight: FontWeight.w900)),
                const SizedBox(width: 9),
                Text('АКТИВНОСТЬ ПО ЧАСАМ',
                    style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    )),
              ]),
              const SizedBox(height: 12),
              _hourly(pedo),
            ],
            if (hasZones) ...[
              _unifiedDivider(),
              Row(children: [
                Text('03',
                    style: GoogleFonts.manrope(
                        color: _Zal.cyan,
                        fontSize: 10,
                        fontWeight: FontWeight.w900)),
                const SizedBox(width: 9),
                Text('ИНТЕНСИВНОСТЬ',
                    style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    )),
              ]),
              const SizedBox(height: 12),
              _cadenceZones(pedo),
            ],
            _unifiedDivider(),
            Row(children: [
              Text('04',
                  style: GoogleFonts.manrope(
                      color: _Zal.cyan,
                      fontSize: 10,
                      fontWeight: FontWeight.w900)),
              const SizedBox(width: 9),
              Text('ДИНАМИКА ШАГОВ',
                  style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  )),
              const Spacer(),
              Text('ЦЕЛЬ / ДЕНЬ',
                  style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 7,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .7,
                  )),
            ]),
            const SizedBox(height: 12),
            _chartCard(pedo),
          ]),
        ),
      ]),
    );
  }

  Widget _analyticsKpi(String label, String value, String unit, Color accent) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(height: 2, width: 30, color: accent),
      const SizedBox(height: 9),
      Text(label,
          style: GoogleFonts.inter(
              color: _Zal.muted,
              fontSize: 7,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1)),
      const SizedBox(height: 3),
      Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.1,
                        fontFeatures: const [FontFeature.tabularFigures()]))),
            const SizedBox(width: 5),
            Text(unit,
                style: GoogleFonts.inter(
                    color: accent, fontSize: 8, fontWeight: FontWeight.w800)),
          ]),
    ]);
  }

  Widget _cadenceZones(PedometerProvider pedo) {
    final z1 = pedo.zone1Minutes;
    final z2 = pedo.zone2Minutes;
    final z3 = pedo.zone3Minutes;
    final total = z1 + z2 + z3;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Row(children: [
                  if (z1 > 0)
                    Expanded(
                        flex: math.max(1, (z1 * 100).round()),
                        child: Container(height: 9, color: _Zal.cyan)),
                  if (z2 > 0)
                    Expanded(
                        flex: math.max(1, (z2 * 100).round()),
                        child: Container(height: 9, color: _Zal.cobalt)),
                  if (z3 > 0)
                    Expanded(
                        flex: math.max(1, (z3 * 100).round()),
                        child: Container(height: 9, color: _Zal.amber)),
                ]))),
        const SizedBox(width: 12),
        Text('${total.round()}′',
            style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 19,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
      const SizedBox(height: 14),
      _zoneRow('Спокойный шаг', '< 100 шаг/мин', z1, _Zal.cyan),
      const SizedBox(height: 11),
      _zoneRow('Активный шаг', '100–120 шаг/мин', z2, _Zal.cobalt),
      const SizedBox(height: 11),
      _zoneRow('Быстрый темп', '> 120 шаг/мин', z3, _Zal.amber),
    ]);
  }

  Widget _zoneRow(String title, String subtitle, double minutes, Color accent) {
    return Row(
      children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 1),
              Text(subtitle,
                  style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10.5)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8)),
          child: Text('${minutes.round()} мин',
              style: GoogleFonts.inter(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ),
      ],
    );
  }

  Widget _heatmap(PedometerProvider pedo) {
    List<StepDay> data;
    if (pedo.history.length >= 28) {
      data = pedo.history.sublist(pedo.history.length - 28);
    } else {
      data = List.generate(28, (i) {
        final d = DateTime.now().subtract(Duration(days: 27 - i));
        return pedo.history.firstWhere(
                (h) =>
            h.date.year == d.year &&
                h.date.month == d.month &&
                h.date.day == d.day,
            orElse: () => StepDay(date: d, steps: 0));
      });
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС']
              .map((d) => SizedBox(
              width: 25,
              child: Text(d,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 8,
                      fontWeight: FontWeight.w800))))
              .toList()),
      const SizedBox(height: 9),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            crossAxisSpacing: 7,
            mainAxisSpacing: 7,
            childAspectRatio: 1),
        itemCount: data.length,
        itemBuilder: (context, index) {
          final day = data[index];
          final ratio = pedo.goal > 0 ? day.steps / pedo.goal : 0.0;
          final color = ratio >= 1
              ? _Zal.cyan
              : ratio >= .5
              ? _Zal.cyan.withOpacity(.48)
              : ratio > 0
              ? _Zal.cyan.withOpacity(.20)
              : _Zal.track;
          final isToday = index == data.length - 1;
          return Tooltip(
              message: '${day.date.day}.${day.date.month} — ${day.steps} шагов',
              triggerMode: TooltipTriggerMode.tap,
              child: Container(
                  decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(5),
                      border: isToday
                          ? Border.all(color: _Zal.ink, width: 1.4)
                          : null)));
        },
      ),
      const SizedBox(height: 11),
      Row(children: [
        Text('МЕНЬШЕ',
            style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 7,
                fontWeight: FontWeight.w800,
                letterSpacing: .7)),
        const SizedBox(width: 7),
        ...[
          _Zal.track,
          _Zal.cyan.withOpacity(.20),
          _Zal.cyan.withOpacity(.48),
          _Zal.cyan,
          _Zal.cyan
        ].map((c) => Container(
            width: 14,
            height: 7,
            margin: const EdgeInsets.only(right: 4),
            decoration:
            BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)))),
        const Spacer(),
        Text('БОЛЬШЕ',
            style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 7,
                fontWeight: FontWeight.w800,
                letterSpacing: .7)),
      ]),
    ]);
  }

  Widget _legendBox(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Row(
        children: [
          Container(
              width: 8,
              height: 8,
              decoration:
              BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.inter(
                  color: _Zal.muted, fontSize: 9, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _hourly(PedometerProvider pedo) {
    final hours = pedo.hourlySteps.keys.toList()..sort();
    final maxSteps = hours.isEmpty
        ? 0
        : hours.map((h) => pedo.hourlySteps[h] ?? 0).reduce(math.max);
    final peak = hours.isEmpty
        ? -1
        : hours.firstWhere((h) => (pedo.hourlySteps[h] ?? 0) == maxSteps,
        orElse: () => -1);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (peak >= 0)
        Text('ПИК АКТИВНОСТИ  ·  $peak:00',
            style: GoogleFonts.inter(
                color: _Zal.cyan,
                fontSize: 8,
                fontWeight: FontWeight.w900,
                letterSpacing: 1)),
      const SizedBox(height: 9),
      SizedBox(
          height: 112,
          child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: hours.length,
              itemBuilder: (context, index) {
                final h = hours[index];
                final steps = pedo.hourlySteps[h] ?? 0;
                final frac = maxSteps > 0 ? steps / maxSteps : 0.0;
                final isPeak = h == peak;
                return SizedBox(
                    width: 42,
                    child: Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(steps > 0 ? _fmt(steps) : '·',
                                  style: GoogleFonts.manrope(
                                      color: isPeak ? _Zal.cyan : _Zal.muted,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 5),
                              Expanded(
                                  child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: Container(
                                          width: 17,
                                          height: 72 * frac + 2,
                                          decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                  begin: Alignment.bottomCenter,
                                                  end: Alignment.topCenter,
                                                  colors: isPeak
                                                      ? [
                                                    _Zal.cyan
                                                        .withOpacity(.35),
                                                    _Zal.cyan
                                                  ]
                                                      : [
                                                    _Zal.cyan
                                                        .withOpacity(.18),
                                                    _Zal.cyan
                                                        .withOpacity(.8)
                                                  ]),
                                              borderRadius:
                                              const BorderRadius.vertical(
                                                  top: Radius.circular(4)))))),
                              const SizedBox(height: 6),
                              Text('$h',
                                  style: GoogleFonts.inter(
                                      color: isPeak ? _Zal.ink : _Zal.muted,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w800)),
                            ])));
              })),
    ]);
  }

  Widget _chartCard(PedometerProvider pedo) {
    final data = _isMonthlyChart
        ? pedo.history
        : (pedo.history.length >= 7
        ? pedo.history.sublist(pedo.history.length - 7)
        : pedo.history);
    final safeData = data.isEmpty
        ? List.generate(
        7,
            (i) => StepDay(
            date: DateTime.now().subtract(Duration(days: 6 - i)), steps: 0))
        : data;
    final maxData =
    safeData.fold<double>(0, (m, d) => d.steps > m ? d.steps.toDouble() : m);
    final maxY = math.max(maxData, pedo.goal.toDouble()) * 1.2;
    final spots = List.generate(
        safeData.length, (i) => FlSpot(i.toDouble(), safeData[i].steps.toDouble()));
    final bestIdx = safeData.indexWhere((d) => d.steps == maxData.round());

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(_isMonthlyChart ? '30 ДНЕЙ' : '7 ДНЕЙ',
            style: GoogleFonts.manrope(
                color: _Zal.ink,
                fontSize: 17,
                fontWeight: FontWeight.w900,
                letterSpacing: -.4)),
        const Spacer(),
        GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _isMonthlyChart = !_isMonthlyChart);
            },
            child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                    border: Border.all(color: _Zal.line),
                    borderRadius: BorderRadius.circular(20)),
                child: Text(_isMonthlyChart ? '7 ДН' : '30 ДН',
                    style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 8,
                        fontWeight: FontWeight.w900)))),
      ]),
      const SizedBox(height: 15),
      SizedBox(
          height: 174,
          child: LineChart(LineChartData(
            minX: 0,
            maxX: (safeData.length - 1).toDouble(),
            minY: 0,
            maxY: maxY <= 0 ? 1 : maxY,
            lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => _Zal.paper,
                    tooltipRoundedRadius: 8,
                    getTooltipItems: (spots) => spots.map((s) {
                      final d = safeData[s.x.toInt()];
                      return LineTooltipItem(
                          '${_fmt(d.steps)} шагов\n${d.date.day}.${d.date.month}',
                          GoogleFonts.inter(
                              color: _Zal.ink,
                              fontSize: 10,
                              fontWeight: FontWeight.w700));
                    }).toList())),
            extraLinesData: ExtraLinesData(horizontalLines: [
              HorizontalLine(
                  y: pedo.goal.toDouble(),
                  color: _Zal.cyan.withOpacity(.55),
                  strokeWidth: 1.2,
                  dashArray: [5, 5])
            ]),
            titlesData: FlTitlesData(
                leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 23,
                        interval: _isMonthlyChart ? 5 : 1,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= safeData.length) {
                            return const SizedBox.shrink();
                          }
                          final d = safeData[i].date;
                          return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                  _isMonthlyChart
                                      ? '${d.day}'
                                      : [
                                    'ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'
                                  ][d.weekday - 1],
                                  style: GoogleFonts.inter(
                                      color: i == safeData.length - 1
                                          ? _Zal.cyan
                                          : _Zal.muted,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700)));
                        }))),
            gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: (maxY <= 0 ? 1 : maxY) / 4,
                getDrawingHorizontalLine: (_) =>
                    FlLine(color: _Zal.line, strokeWidth: .6)),
            borderData: FlBorderData(show: false),
            lineBarsData: [
              LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: .4,
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        final last = index == safeData.length - 1;
                        final best = index == bestIdx && maxData > 0;
                        return FlDotCirclePainter(
                            radius: last || best ? 4 : 2.5,
                            color: last
                                ? _Zal.cyan
                                : (best ? _Zal.cyan : _Zal.paper),
                            strokeWidth: 2,
                            strokeColor: _Zal.cyan);
                      }),
                  belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            _Zal.cyan.withOpacity(.2),
                            _Zal.cyan.withOpacity(0)
                          ])),
                  gradient: LinearGradient(
                      colors: [_Zal.cyan.withOpacity(.5), _Zal.cyan])),
            ],
          ))),
      const SizedBox(height: 8),
      Row(children: [
        Container(width: 17, height: 2, color: _Zal.cyan),
        const SizedBox(width: 6),
        Text('ЦЕЛЬ НА ДЕНЬ',
            style: GoogleFonts.inter(
                color: _Zal.muted,
                fontSize: 7,
                fontWeight: FontWeight.w800,
                letterSpacing: .8)),
        const Spacer(),
        Text('${_fmt(pedo.goal)} ШАГОВ',
            style: GoogleFonts.inter(
                color: _Zal.cyan, fontSize: 8, fontWeight: FontWeight.w900)),
      ]),
    ]);
  }

  Widget _rewardsSection(PedometerProvider pedo) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 38, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _unifiedSectionHeading(
            '04', 'Вызовы', 'Небольшие шаги к большой привычке',
            accent: _Zal.amber),
        const SizedBox(height: 18),
        _unifiedSurface(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _quests(pedo),
            _unifiedDivider(),
            _achievementsStrip(pedo),
          ]),
        ),
      ]),
    );
  }

  Widget _quests(PedometerProvider pedo) {
    final quests = pedo.quests;
    final allDone = quests.isNotEmpty && quests.every((q) => q.isCompleted);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('МИССИИ НА СЕГОДНЯ',
            style: GoogleFonts.inter(
              color: _Zal.amber,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            )),
        const Spacer(),
        if (allDone)
          Text('ВСЕ ВЫПОЛНЕНЫ ✓',
              style: GoogleFonts.inter(
                color: _Zal.amber,
                fontSize: 7.5,
                fontWeight: FontWeight.w900,
                letterSpacing: .6,
              )),
      ]),
      const SizedBox(height: 13),
      ...List.generate(quests.length, (index) {
        final q = quests[index];
        final done = q.isCompleted;
        return Padding(
          padding: EdgeInsets.only(bottom: index == quests.length - 1 ? 0 : 17),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? _Zal.amber : _Zal.track,
                border: Border.all(color: done ? _Zal.amber : _Zal.line),
              ),
              child: Icon(done ? Icons.check_rounded : Icons.arrow_upward_rounded,
                  color: done ? _Zal.paper : _Zal.muted, size: 14),
            ),
            const SizedBox(width: 11),
            Expanded(
                child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                        child: Text(q.title,
                            style: GoogleFonts.manrope(
                              color: done ? _Zal.muted : _Zal.ink,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              decoration: done ? TextDecoration.lineThrough : null,
                            ))),
                    Text('${(q.progress * 100).round()}%',
                        style: GoogleFonts.manrope(
                          color: done ? _Zal.amber : _Zal.ink,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        )),
                  ]),
                  const SizedBox(height: 3),
                  Text(q.subtitle,
                      style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                      )),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: q.progress.clamp(0.0, 1.0).toDouble(),
                      minHeight: 3,
                      backgroundColor: _Zal.track,
                      valueColor: AlwaysStoppedAnimation(_Zal.amber),
                    ),
                  ),
                ])),
          ]),
        );
      }),
    ]);
  }

  Widget _achievementsStrip(PedometerProvider pedo) {
    final achievements = pedo.achievements;
    final unlocked = achievements.where((a) => a.unlocked).length;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('КОЛЛЕКЦИЯ ДОСТИЖЕНИЙ',
            style: GoogleFonts.inter(
              color: _Zal.violet,
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            )),
        const Spacer(),
        Text('$unlocked / ${achievements.length}',
            style: GoogleFonts.manrope(
              color: _Zal.muted,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            )),
      ]),
      const SizedBox(height: 13),
      SizedBox(
        height: 112,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: achievements.length,
          itemBuilder: (context, index) {
            final a = achievements[index];
            return SizedBox(
              width: 82,
              child: Padding(
                padding: const EdgeInsets.only(right: 10),
                child: Column(children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: a.unlocked ? _Zal.violetSoft : _Zal.track,
                      border: Border.all(
                        color:
                        a.unlocked ? _Zal.violet.withOpacity(.45) : _Zal.line,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Opacity(
                      opacity: a.unlocked ? 1 : .35,
                      child: Text(a.emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(a.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: a.unlocked ? _Zal.ink : _Zal.muted,
                        fontSize: 8.5,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                      )),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }

  Widget _permissionCard(PedometerProvider pedo) {
    return _PressCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: _Zal.roseSoft,
                    borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: Icon(Icons.shield_outlined, color: _Zal.rose, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text('Нет доступа к датчику движения',
                    style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.1)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: _permBtn('НАСТРОЙКИ', _Zal.roseSoft, _Zal.rose,
                          () => pedo.openSystemSettings())),
              const SizedBox(width: 8),
              Expanded(
                  child: _permBtn('БАТАРЕЯ', _Zal.yellowSoft, _Zal.yellow,
                          () => pedo.requestBatteryOptimization())),
              const SizedBox(width: 8),
              Expanded(
                  child: _permBtn('ПОВТОРИТЬ', _Zal.paperAlt, _Zal.ink,
                          () => pedo.retryPermission())),
            ],
          ),
        ],
      ),
    );
  }

  Widget _permBtn(String label, Color bg, Color fg, VoidCallback onTap) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: _Zal.line)),
          child: Text(label,
              style: GoogleFonts.inter(
                  color: fg,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .4)),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  SNACKBARS / DIALOGS
  // ═════════════════════════════════════════════════════════
  void _showMilestoneSnackbar(int milestone) {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(
          children: [
            Container(
                width: 40,
                height: 40,
                decoration:
                BoxDecoration(color: _Zal.yellowSoft, shape: BoxShape.circle),
                child:
                Icon(Icons.emoji_events_rounded, color: _Zal.yellow, size: 22)),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('ВЕХА ДНЯ',
                      style: GoogleFonts.inter(
                          color: _Zal.yellow,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2)),
                  Text('Достигнуто ${_fmt(milestone)} шагов 🎉',
                      style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: _Zal.paper,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))));
  }

  void _showAchievementSnackbar(Achievement a) {
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(
          children: [
            Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                    color: _Zal.yellowSoft,
                    borderRadius: BorderRadius.circular(13)),
                alignment: Alignment.center,
                child: Text(a.emoji, style: const TextStyle(fontSize: 22))),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('ДОСТИЖЕНИЕ',
                      style: GoogleFonts.inter(
                          color: _Zal.yellow,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2)),
                  Text(a.title,
                      style: GoogleFonts.inter(
                          color: _Zal.ink,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                  Text(a.description,
                      style: GoogleFonts.inter(color: _Zal.muted, fontSize: 11)),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: _Zal.paper,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))));
  }

  void _showLevelUpDialog(int level) {
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.45),
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 28),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: _dur(600),
            curve: Curves.elasticOut,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: _Zal.lime.withOpacity(0.45)),
                boxShadow: [
                  BoxShadow(
                      color: _Zal.sage.withOpacity(.18),
                      blurRadius: 30,
                      offset: const Offset(0, 12)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.arrow_upward_rounded, color: _Zal.sage, size: 42),
                  const SizedBox(height: 10),
                  Text('УРОВЕНЬ ПОВЫШЕН',
                      style: GoogleFonts.inter(
                          color: _Zal.sage,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2)),
                  const SizedBox(height: 16),
                  Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                        color: _Zal.sageSoft,
                        shape: BoxShape.circle,
                        border:
                        Border.all(color: _Zal.sage.withOpacity(0.3))),
                    alignment: Alignment.center,
                    child: Text('$level',
                        style: GoogleFonts.manrope(
                            color: _Zal.sage,
                            fontSize: 64,
                            fontWeight: FontWeight.w900,
                            height: 1,
                            fontFeatures: const [FontFeature.tabularFigures()])),
                  ),
                  const SizedBox(height: 8),
                  Text(_rankForLevel(level),
                      style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: FilledButton.styleFrom(
                        backgroundColor: _Zal.lime,
                        foregroundColor: _Zal.forest,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15)),
                      ),
                      child: Text('Продолжить',
                          style: GoogleFonts.inter(
                              fontSize: 13, fontWeight: FontWeight.w800)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  InputDecoration _inputDec({String? label, String? suffix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: 12),
      suffixText: suffix,
      suffixStyle: GoogleFonts.inter(color: _Zal.muted, fontSize: 13),
      filled: true,
      fillColor: _Zal.paperAlt,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _Zal.line, width: 1)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _Zal.sage, width: 1.3)),
    );
  }

  Future<void> _editGoal(PedometerProvider pedo) async {
    final ctrl = TextEditingController(text: pedo.goal.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Zal.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Дневная цель',
            style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _Zal.ink,
                letterSpacing: -.5)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          cursorColor: _Zal.sage,
          style: GoogleFonts.manrope(
              color: _Zal.ink, fontSize: 16, fontWeight: FontWeight.w800),
          decoration: _inputDec(suffix: 'шагов'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v != null && v >= 100) Navigator.pop(ctx, v);
            },
            child: Text('Сохранить',
                style: GoogleFonts.inter(
                    color: _Zal.sage,
                    fontSize: 14,
                    fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null) await pedo.setGoal(result);
  }

  Future<void> _showCalibration(PedometerProvider pedo) async {
    final hCtrl = TextEditingController(text: pedo.heightCm.round().toString());
    final wCtrl = TextEditingController(text: pedo.weightKg.round().toString());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Zal.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Калибровка',
            style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _Zal.ink,
                letterSpacing: -.5)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: hCtrl,
              keyboardType: TextInputType.number,
              cursorColor: _Zal.sage,
              style:
              GoogleFonts.manrope(color: _Zal.ink, fontWeight: FontWeight.w800),
              decoration: _inputDec(label: 'Рост (см)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: wCtrl,
              keyboardType: TextInputType.number,
              cursorColor: _Zal.sage,
              style:
              GoogleFonts.manrope(color: _Zal.ink, fontWeight: FontWeight.w800),
              decoration: _inputDec(label: 'Вес (кг)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () {
              final h = double.tryParse(hCtrl.text);
              final w = double.tryParse(wCtrl.text);
              if (h != null && w != null && h > 50 && w > 20) {
                pedo.setCalibration(h, w);
                Navigator.pop(ctx);
              }
            },
            child: Text('Сохранить',
                style: GoogleFonts.inter(
                    color: _Zal.sage,
                    fontSize: 14,
                    fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    hCtrl.dispose();
    wCtrl.dispose();
  }

  String _fmt(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }
}

// ═══════════════════════════════════════════════════════════════════
//  SHARED WIDGETS
// ═══════════════════════════════════════════════════════════════════
class _SectionBlock extends StatelessWidget {
  final String number, title, subtitle;
  final Color accent;
  final String? action;
  final VoidCallback? onAction;
  final List<Widget> children;

  const _SectionBlock({
    required this.number,
    required this.title,
    required this.subtitle,
    required this.accent,
    this.action,
    this.onAction,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final cb = onAction;
    final label = action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 30, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                  width: 3,
                  height: 35,
                  decoration: BoxDecoration(
                      color: accent, borderRadius: BorderRadius.circular(4))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(number,
                            style: GoogleFonts.inter(
                                color: accent,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.manrope(
                                  color: _Zal.ink,
                                  fontSize: 21,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -.7)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(subtitle,
                        style: GoogleFonts.inter(
                            color: _Zal.muted, fontSize: 10, height: 1.2)),
                  ],
                ),
              ),
              if (cb != null && label != null)
                Material(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(30),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      cb();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: _Zal.line),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(label,
                            style: GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 9,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(width: 5),
                        Icon(Icons.arrow_outward_rounded,
                            color: _Zal.muted, size: 12),
                      ]),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 17),
          ...children,
        ],
      ),
    );
  }
}

class _PressCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsets padding;

  const _PressCard({
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? _Zal.paper;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap == null
            ? null
            : () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _Zal.line, width: 1),
              boxShadow: [
                BoxShadow(
                    color: Zal.cardShadow,
                    blurRadius: 18,
                    offset: const Offset(0, 7)),
              ]),
          child: child,
        ),
      ),
    );
  }
}

class _ProgressTrack extends StatelessWidget {
  final double value;
  final Color color, trackColor;
  final double height;

  const _ProgressTrack({
    required this.value,
    required this.color,
    required this.trackColor,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    final progress = value.clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: trackColor)),
              AnimatedContainer(
                duration: const Duration(milliseconds: 750),
                curve: Curves.easeOutCubic,
                width: constraints.maxWidth * progress,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(99)),
              ),
              if (progress > 0.025)
                Positioned(
                  left: (constraints.maxWidth * progress - height * 0.72)
                      .clamp(0.0, constraints.maxWidth)
                      .toDouble(),
                  top: height * 0.16,
                  child: Container(
                      width: height * 0.68,
                      height: height * 0.68,
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TinyIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;

  const _TinyIcon(
      {required this.icon, required this.color, required this.background});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _Zal.line)),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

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
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30))),
      child: SafeArea(
        top: false,
        child: Padding(
            padding: const EdgeInsets.fromLTRB(19, 10, 19, 10), child: child),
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
            color: _Zal.line, borderRadius: BorderRadius.circular(5))),
  );
}

class _SettingsAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _SettingsAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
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
                      color: _Zal.sageSoft,
                      borderRadius: BorderRadius.circular(13)),
                  child: Icon(icon, color: _Zal.sage, size: 19)),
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
                        style: GoogleFonts.inter(color: _Zal.muted, fontSize: 10)),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
              Icon(Icons.chevron_right_rounded, color: _Zal.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackgroundPickerSheet extends StatelessWidget {
  final String selected;
  final List<String> backgrounds;
  final Map<String, String> labels;
  final String title;

  const _BackgroundPickerSheet({
    required this.selected,
    required this.backgrounds,
    required this.labels,
    required this.title,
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
          Text(title,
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
                final label = labels[path] ?? '';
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
                            fallback: ColoredBox(color: _Zal.sageSoft)),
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
                          child: Row(children: [
                            Expanded(
                              child: Text(label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800)),
                            ),
                            if (isSelected)
                              Icon(Icons.check_circle_rounded,
                                  color: _Zal.limeDark, size: 15),
                          ]),
                        ),
                        if (isSelected)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border:
                                Border.all(color: _Zal.limeDark, width: 3),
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

// ═══════════════════════════════════════════════════════════════════
//  PAINTERS
// ═══════════════════════════════════════════════════════════════════
class _MultiRingPainter extends CustomPainter {
  final double stepProgress;
  final double distanceProgress;
  final double calorieProgress;
  final double activeProgress;
  final Color stepColor;
  final Color distanceSnapshot;
  final Color calorieSnapshot;
  final Color activeSnapshot;

  _MultiRingPainter({
    required this.stepProgress,
    required this.distanceProgress,
    required this.calorieProgress,
    required this.activeProgress,
    required this.stepColor,
  })  : distanceSnapshot = _Zal.blue,
        calorieSnapshot = _Zal.peach,
        activeSnapshot = _Zal.rose;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final s = size.width;
    final stroke = s * 0.034;
    _drawRing(canvas, center, s * 0.460, stroke, stepProgress, stepColor);
    _drawRing(
        canvas, center, s * 0.390, stroke, distanceProgress, distanceSnapshot);
    _drawRing(
        canvas, center, s * 0.320, stroke, calorieProgress, calorieSnapshot);
    _drawRing(canvas, center, s * 0.250, stroke, activeProgress, activeSnapshot);
  }

  void _drawRing(Canvas canvas, Offset center, double radius, double stroke,
      double progress, Color color) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color.withOpacity(0.16),
    );
    if (progress <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 1.6
        ..strokeCap = StrokeCap.round
        ..color = color.withOpacity(0.30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    canvas.drawArc(
      rect,
      startAngle,
      sweepAngle * 0.08,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 0.38
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withOpacity(0.5),
    );
  }

  @override
  bool shouldRepaint(covariant _MultiRingPainter old) =>
      old.stepProgress != stepProgress ||
          old.distanceProgress != distanceProgress ||
          old.calorieProgress != calorieProgress ||
          old.activeProgress != activeProgress ||
          old.stepColor != stepColor ||
          old.distanceSnapshot != distanceSnapshot ||
          old.calorieSnapshot != calorieSnapshot ||
          old.activeSnapshot != activeSnapshot;
}

class _SwissGaugePainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color active;
  final Color tickColor;

  const _SwissGaugePainter({
    required this.progress,
    required this.track,
    required this.active,
    required this.tickColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) * .39).toDouble();
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.square;
    canvas.drawArc(Rect.fromCircle(center: c, radius: radius), -math.pi * .78,
        math.pi * 1.56, false, p..color = track);
    canvas.drawArc(Rect.fromCircle(center: c, radius: radius), -math.pi * .78,
        math.pi * 1.56 * progress, false, p..color = active);
    final tick = Paint()
      ..color = tickColor
      ..strokeWidth = 1;
    for (var i = 0; i <= 20; i++) {
      final a = -math.pi * .78 + math.pi * 1.56 * i / 20;
      final inner = radius + 10;
      final outer = inner + (i % 5 == 0 ? 6 : 3);
      canvas.drawLine(
          Offset(c.dx + math.cos(a) * inner, c.dy + math.sin(a) * inner),
          Offset(c.dx + math.cos(a) * outer, c.dy + math.sin(a) * outer),
          tick);
    }
  }

  @override
  bool shouldRepaint(covariant _SwissGaugePainter old) =>
      old.progress != progress ||
          old.track != track ||
          old.active != active ||
          old.tickColor != tickColor;
}

class _TopographicPainter extends CustomPainter {
  final Color color;
  const _TopographicPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = color;
    for (var i = 0; i < 9; i++) {
      final rect = Rect.fromCenter(
          center: Offset(size.width * .52, size.height * .5),
          width: size.width * (.25 + i * .12),
          height: size.height * (.2 + i * .105));
      canvas.drawOval(
          rect.shift(Offset(math.sin(i * .8) * 9, math.cos(i * .6) * 7)), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _TopographicPainter old) => old.color != color;
}

class _RouteLinePainter extends CustomPainter {
  final double progress;
  final Color active;
  final Color inactive;

  const _RouteLinePainter(
      {required this.progress, required this.active, required this.inactive});

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * .58;
    final path = Path()..moveTo(8, y);
    path.cubicTo(size.width * .25, y - 24, size.width * .3, y + 20,
        size.width * .52, y - 2);
    path.cubicTo(size.width * .72, y - 22, size.width * .76, y + 16,
        size.width - 8, y - 8);
    final metric = path.computeMetrics().first;
    final full = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = inactive;
    canvas.drawPath(path, full);
    final activePath = metric.extractPath(0, metric.length * progress);
    canvas.drawPath(
        activePath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = active);
    for (final t in [0.0, .25, .5, .75, 1.0]) {
      final tangent = metric.getTangentForOffset(metric.length * t)!;
      canvas.drawCircle(tangent.position, 2.5,
          Paint()..color = t <= progress ? active : inactive);
    }
  }

  @override
  bool shouldRepaint(covariant _RouteLinePainter old) =>
      old.progress != progress ||
          old.active != active ||
          old.inactive != inactive;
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
                  center: Offset.zero,
                  width: particle.width,
                  height: particle.height),
              const Radius.circular(2)),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
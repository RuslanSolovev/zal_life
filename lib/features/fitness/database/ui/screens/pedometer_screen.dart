// features/fitness/database/ui/screens/pedometer_screen.dart
//
// ZAL LIFE — EDITORIAL DARK REDESIGN
// — Вся функциональность исходного шагомера сохранена полностью.
// — Визуальный язык приведён к эталону FitnessDashboard / HomeScreen:
//   тёмная палитра _Zal, Manrope + Inter, нумерованные секции,
//   _PressCard / _ProgressTrack / _ProgressRing / _AppImage / _SheetFrame.
// — Фото-hero с настраиваемым фоном (21 сюжет), glass-чипы, мульти-кольца.
// — Конфетти собственным CustomPainter (как в эталоне, без внешних пакетов).
// ═══════════════════════════════════════════════════════════════════
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zal_life/features/fitness/providers/pedometer_provider.dart';
import 'package:zal_life/features/nutrition/providers/nutrition_provider.dart';
import 'package:zal_life/features/fitness/database/ui/screens/journey_view.dart'
    show JourneyView;
import 'package:zal_life/features/fitness/database/ui/screens/activity_log_screen.dart'
    show ActivityLogScreen;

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
  bool _reduceMotion = false;
  int _knownLevel = 0;
  bool _levelBaselineSet = false;
  PedometerProvider? _provider;

  String _heroBgImage = 'assets/images/nature_hero.jpg';

  static const _heroBackgrounds = [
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

  static const _heroBgLabels = {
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
    _loadHeroBg();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<PedometerProvider>();
      _provider = p;
      _knownLevel = p.level;
      _levelBaselineSet = true;
      p.addListener(_onProviderUpdate);
      p.checkPermissionStatus();
    });
  }

  Future<void> _loadHeroBg() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _heroBgImage =
          prefs.getString('pedometer_hero_bg') ?? 'assets/images/nature_hero.jpg';
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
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
    if (!mounted || !_levelBaselineSet) return;
    final p = _provider;
    if (p == null) return;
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
      _showAchievementSnackbar(newA.last);
      p.acknowledgeAchievements();
    }
  }

  List<_ConfettiParticle> _makeConfetti() {
    final random = math.Random(73);
    const colors = [
      _Zal.lime, _Zal.peach, _Zal.rose, _Zal.blue, _Zal.yellow, _Zal.sage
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
    if (mounted) setState(() {});
    await Future<void>.delayed(const Duration(milliseconds: 350));
    HapticFeedback.lightImpact();
  }

  // ═════════════════════════════════════════════════════════
  //  SETTINGS + BACKGROUND PICKER
  // ═════════════════════════════════════════════════════════
  Future<void> _openSettings() async {
    HapticFeedback.selectionClick();
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _SheetFrame(
        heightFactor: 0.48,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetHandle(),
            const SizedBox(height: 18),
            Text('НАСТРОЙКИ ЭКРАНА',
                style: GoogleFonts.inter(
                    color: _Zal.limeDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.8)),
            const SizedBox(height: 4),
            Text('Шагомер',
                style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 18),
            _SettingsAction(
              icon: Icons.wallpaper_rounded,
              title: 'Фон шапки',
              subtitle: 'Текущий: ${_heroBgLabels[_heroBgImage] ?? 'Тропа'}',
              trailing: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 40,
                  height: 40,
                  child: _AppImage(
                    path: _heroBgImage,
                    fit: BoxFit.cover,
                    fallback: const ColoredBox(color: _Zal.forest2),
                  ),
                ),
              ),
              onTap: () => Navigator.pop(ctx, 'background'),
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
    if (action == 'background') {
      await _openBackgroundPicker();
    } else if (action == 'calibration') {
      final p = _provider;
      if (p != null) _showCalibration(p);
    }
  }

  Future<void> _openBackgroundPicker() async {
    HapticFeedback.selectionClick();
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => _BackgroundPickerSheet(
        selected: _heroBgImage,
        backgrounds: _heroBackgrounds,
        labels: _heroBgLabels,
      ),
    );
    if (result != null && result != _heroBgImage) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pedometer_hero_bg', result);
      if (mounted) setState(() => _heroBgImage = result);
      HapticFeedback.lightImpact();
    }
  }

  // ═════════════════════════════════════════════════════════
  //  BUILD
  // ═════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final pedo = context.watch<PedometerProvider>();
    final nutrition = context.watch<NutritionProvider>();
    final accent = pedo.goalReached ? _Zal.limeDark : _timeAccent;
    final waterToday = nutrition.getWaterForDate(DateTime.now());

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
              child: RawScrollbar(
                controller: _scrollController,
                thickness: 3,
                radius: const Radius.circular(3),
                thumbColor: _Zal.limeDark.withOpacity(0.35),
                child: CustomScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics()),
                  slivers: [
                    SliverToBoxAdapter(child: _hero(pedo, accent)),
                    SliverToBoxAdapter(
                        child: _appear(0.10, _metricStrip(pedo))),
                    if (pedo.isContinuousWalk)
                      SliverToBoxAdapter(
                        child: _appear(
                          0.16,
                          Padding(
                            padding:
                            const EdgeInsets.fromLTRB(18, 14, 18, 0),
                            child: _activeWalkBanner(pedo),
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                        child: _appear(
                            0.22,
                            _todaySection(
                                pedo, accent, nutrition, waterToday))),
                    SliverToBoxAdapter(
                        child: _appear(0.34, _progressSection(pedo))),
                    SliverToBoxAdapter(
                        child: _appear(0.46, _journeySection(pedo))),
                    SliverToBoxAdapter(
                        child: _appear(0.58, _detailsSection(pedo))),
                    SliverToBoxAdapter(
                        child: _appear(0.70, _rewardsSection(pedo))),
                    if (pedo.permissionDenied)
                      SliverToBoxAdapter(
                        child: _appear(
                          0.78,
                          Padding(
                            padding:
                            const EdgeInsets.fromLTRB(18, 26, 18, 0),
                            child: _permissionCard(pedo),
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding:
                        const EdgeInsets.fromLTRB(18, 40, 18, 132),
                        child: Center(
                          child: Text(
                            'Маленькие шаги. Большие перемены.',
                            style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 10,
                                letterSpacing: .2),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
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
  //  HERO — фото + editorial dark
  // ═════════════════════════════════════════════════════════
  Widget _hero(PedometerProvider pedo, Color accent) {
    final goalPct = (pedo.progress * 100).round();
    final screenH = MediaQuery.sizeOf(context).height;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: screenH * 0.58),
      child: Stack(
        children: [
          Positioned.fill(
            child: _AppImage(
              path: _heroBgImage,
              fit: BoxFit.cover,
              fallback: const ColoredBox(color: _Zal.forest),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.18),
                    Colors.black.withOpacity(0.42),
                    Colors.black.withOpacity(0.88),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 70,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      _Zal.canvas.withOpacity(0.0),
                      _Zal.canvas,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (Navigator.of(context).canPop()) ...[
                        _glassBtn(Icons.arrow_back_ios_new_rounded,
                                () => Navigator.pop(context)),
                        const SizedBox(width: 10),
                      ],
                      Text('Шагомер',
                          style: GoogleFonts.manrope(
                              color: Colors.white,
                              fontSize: 25,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.8)),
                      const SizedBox(width: 5),
                      Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                              color: _Zal.lime, shape: BoxShape.circle)),
                      const Spacer(),
                      _glassBtn(Icons.wallpaper_rounded,
                          _openBackgroundPicker),
                      const SizedBox(width: 8),
                      _glassBtn(Icons.tune_rounded, _openSettings),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Container(
                          width: 5,
                          height: 5,
                          decoration: const BoxDecoration(
                              color: _Zal.lime, shape: BoxShape.circle)),
                      const SizedBox(width: 7),
                      Text('ТРЕКЕР АКТИВНОСТИ',
                          style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(0.72),
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(_greeting,
                      style: GoogleFonts.manrope(
                          color: Colors.white,
                          fontSize: 28,
                          height: 1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2)),
                  const SizedBox(height: 6),
                  Text(_dateLabel,
                      style: GoogleFonts.inter(
                          color: Colors.white.withOpacity(0.7),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          letterSpacing: .2)),
                  const SizedBox(height: 20),
                  Center(child: _heroRing(pedo, accent, goalPct)),
                  const SizedBox(height: 16),
                  _heroPills(pedo),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassBtn(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.black.withOpacity(0.3),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: Colors.white, size: 17),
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
              border: Border.all(
                  color: Colors.white.withOpacity(0.12), width: 1.2),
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
                (pedo.activeMinutes / 30.0).clamp(0.0, 1.0).toDouble() *
                    v,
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
            goalReached
                ? Icons.check_circle_rounded
                : Icons.flag_outlined,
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
        border:
        Border.all(color: Colors.white.withOpacity(0.16), width: 1),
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
    Widget metric(String value, String label, Color accent,
        {VoidCallback? onTap}) {
      return Expanded(
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                        color: _Zal.ink,
                        fontSize: 22,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
                const SizedBox(height: 7),
                Row(children: [
                  Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                          color: accent, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .8)),
                  ),
                ]),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
          child: Row(children: [
            metric(pedo.distanceKm.toStringAsFixed(2), 'КИЛОМЕТРЫ',
                _Zal.blue,
                onTap: () => _openJournal(pedo)),
            Container(width: 1, height: 37, color: _Zal.line),
            metric('${pedo.calories.round()}', 'КАЛОРИИ', _Zal.peach,
                onTap: () => _openJournal(pedo)),
            Container(width: 1, height: 37, color: _Zal.line),
            metric('${pedo.activeMinutes}', 'МИНУТЫ', _Zal.rose,
                onTap: () => _openJournal(pedo)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
          child: Row(children: [
            Expanded(
                child: _editorialAction(Icons.book_rounded, 'ЖУРНАЛ',
                        () => _openJournal(pedo), true)),
            const SizedBox(width: 9),
            Expanded(
                child: _editorialAction(Icons.flag_rounded, 'ЦЕЛЬ ДНЯ',
                        () => _editGoal(pedo), false)),
          ]),
        ),
      ],
    );
  }

  Widget _editorialAction(
      IconData icon, String label, VoidCallback onTap, bool filled) {
    final fg = filled ? const Color(0xFF10160D) : _Zal.ink;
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
          padding:
          const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border:
              Border.all(color: filled ? _Zal.lime : _Zal.line)),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_Zal.forest, _Zal.forest2]),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Zal.limeDark.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
              color: _Zal.lime.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, child) => Transform.scale(
              scale: 1.0 + _pulseController.value * 0.12,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: _Zal.lime.withOpacity(0.16),
                    shape: BoxShape.circle),
                child: const Icon(Icons.directions_walk_rounded,
                    color: _Zal.lime, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('АКТИВНАЯ ПРОГУЛКА',
                    style: GoogleFonts.inter(
                        color: _Zal.lime,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                        letterSpacing: 1.2)),
                const SizedBox(height: 2),
                Text('Не забудь про воду',
                    style: GoogleFonts.inter(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 11)),
              ],
            ),
          ),
          Text(
            '${pedo.walkDuration.inMinutes.toString().padLeft(2, '0')}:${(pedo.walkDuration.inSeconds % 60).toString().padLeft(2, '0')}',
            style: GoogleFonts.manrope(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
                fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  01 · СЕГОДНЯ
  // ═════════════════════════════════════════════════════════
  Widget _todaySection(PedometerProvider pedo, Color accent,
      NutritionProvider nutrition, num waterToday) {
    return _SectionBlock(
      number: '01',
      title: 'Сегодня',
      subtitle: 'Пульс твоего дня',
      accent: accent,
      action: 'Журнал',
      onAction: () => _openJournal(pedo),
      children: [
        _statTiles(pedo),
        const SizedBox(height: 13),
        _activityTimeCard(pedo),
        const SizedBox(height: 13),
        _goalCard(pedo),
        if (pedo.steps > 3000 && waterToday < 1000) ...[
          const SizedBox(height: 13),
          _waterPrompt(nutrition),
        ],
      ],
    );
  }

  Widget _statTiles(PedometerProvider pedo) {
    return Row(
      children: [
        Expanded(
          child: _statTile(
            Icons.straighten_rounded,
            pedo.distanceKm.toStringAsFixed(2),
            'КМ',
            _Zal.blue,
            hint:
            '${((pedo.distanceKm / 8) * 100).clamp(0, 999).round()}%',
            onTap: () => _openJournal(pedo),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _statTile(
            Icons.speed_rounded,
            '${pedo.cadence}',
            'ШАГ/МИН',
            _Zal.rose,
            hint: pedo.cadence >= 100 ? 'темп ✓' : 'спокойно',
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
            const Icon(Icons.arrow_outward_rounded,
                color: _Zal.muted, size: 12),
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
          const _TinyIcon(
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
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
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
            padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: _Zal.canvas,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: _Zal.line)),
            child: Text('История',
                style: GoogleFonts.inter(
                    color: _Zal.sage,
                    fontSize: 10,
                    fontWeight: FontWeight.w700)),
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
                child: const Icon(Icons.flag_rounded,
                    color: _Zal.peach, size: 20),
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
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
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
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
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
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? _Zal.lime : _Zal.canvas,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: selected ? _Zal.lime : _Zal.line,
                        width: 1.2),
                  ),
                  child: Text(_fmt(p),
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: selected
                              ? const Color(0xFF10160D)
                              : _Zal.muted,
                          fontFeatures: const [
                            FontFeature.tabularFigures()
                          ])),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _waterPrompt(NutritionProvider nutrition) {
    return _PressCard(
      color: _Zal.paper,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: _Zal.blue.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: const Text('💧', style: TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Ты прошёл 3000 шагов.\nПора выпить стакан воды!',
                style: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.4)),
          ),
          const SizedBox(width: 8),
          Material(
            color: _Zal.blue,
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () {
                HapticFeedback.mediumImpact();
                nutrition.addWater(250);
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                child: Text('+250',
                    style: GoogleFonts.inter(
                        color: _Zal.canvas,
                        fontWeight: FontWeight.w900,
                        fontSize: 12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  02 · ПРОГРЕСС
  // ═════════════════════════════════════════════════════════
  Widget _progressSection(PedometerProvider pedo) {
    return _SectionBlock(
      number: '02',
      title: 'Прогресс',
      subtitle: 'Каждый день — шаг вперёд',
      accent: _Zal.blue,
      action: 'Рекорды',
      onAction: () => _openJournal(pedo, initialTab: 2),
      children: [
        _levelCard(pedo),
        const SizedBox(height: 13),
        _achievementsMini(pedo),
        const SizedBox(height: 13),
        _comparisonCard(pedo),
        const SizedBox(height: 13),
        _forecastCard(pedo),
        if (pedo.bestDaySteps > 0) ...[
          const SizedBox(height: 13),
          _recordCard(pedo),
        ],
        const SizedBox(height: 13),
        _weeklySummary(pedo),
        const SizedBox(height: 13),
        _activityScore(pedo),
      ],
    );
  }

  Widget _levelCard(PedometerProvider pedo) {
    final rank = _rankForLevel(pedo.level);
    return _PressCard(
      onTap: () => _openJournal(pedo, initialTab: 1),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_Zal.blue, Color(0xFF6FA0FF)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: _Zal.blue.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4)),
                  ],
                ),
                alignment: Alignment.center,
                child: Text('${pedo.level}',
                    style: GoogleFonts.manrope(
                        color: _Zal.canvas,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(rank.toUpperCase(),
                            style: GoogleFonts.inter(
                                color: _Zal.blue,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4)),
                        const SizedBox(width: 6),
                        Text('· ур. ${pedo.level}',
                            style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                        '${_fmt(pedo.stepsToNextLevel)} шагов до ${pedo.level + 1}',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: _Zal.yellow.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded,
                        size: 12, color: _Zal.yellow),
                    const SizedBox(width: 3),
                    Text('${pedo.achievementPoints} AP',
                        style: GoogleFonts.inter(
                            color: _Zal.yellow,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _ProgressTrack(
              value: pedo.levelProgress,
              color: _Zal.blue,
              trackColor: _Zal.line,
              height: 6),
        ],
      ),
    );
  }

  Widget _achievementsMini(PedometerProvider pedo) {
    final unlocked = pedo.achievements.where((a) => a.unlocked).length;
    final total = pedo.achievements.length;
    final pct = total > 0 ? unlocked / total : 0.0;
    final goalsDone =
        pedo.history.where((h) => h.steps >= pedo.goal).length;
    return _PressCard(
      onTap: () => _openJournal(pedo, initialTab: 1),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                    color: _Zal.yellow.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.emoji_events_rounded,
                    color: _Zal.yellow, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ДОСТИЖЕНИЯ',
                        style: GoogleFonts.inter(
                            color: _Zal.yellow,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4)),
                    const SizedBox(height: 2),
                    Text('Открыто $unlocked из $total',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              ),
              SizedBox(
                width: 38,
                height: 38,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 38,
                      height: 38,
                      child: CircularProgressIndicator(
                        value: pct,
                        strokeWidth: 3,
                        backgroundColor: _Zal.line,
                        valueColor:
                        const AlwaysStoppedAnimation(_Zal.yellow),
                      ),
                    ),
                    Text('${(pct * 100).round()}',
                        style: GoogleFonts.inter(
                            color: _Zal.yellow,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.chevron_right_rounded,
                  color: _Zal.muted, size: 20),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _miniAchievement(
                  Icons.local_fire_department_rounded,
                  '${pedo.currentStreak}',
                  'Серия',
                  pedo.currentStreak >= 3),
              const SizedBox(width: 8),
              _miniAchievement(Icons.emoji_events_rounded,
                  _fmt(pedo.bestDaySteps), 'Рекорд',
                  pedo.bestDaySteps >= pedo.goal),
              const SizedBox(width: 8),
              _miniAchievement(Icons.flag_rounded, '$goalsDone', 'Цели',
                  goalsDone >= 3),
              const SizedBox(width: 8),
              _miniAchievement(
                  Icons.map_rounded,
                  pedo.totalDistanceKmAllTime.toStringAsFixed(0),
                  'Км',
                  pedo.totalDistanceKmAllTime >= 5),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniAchievement(
      IconData icon, String value, String label, bool unlocked) {
    return Expanded(
      child: Container(
        padding:
        const EdgeInsets.symmetric(vertical: 10, horizontal: 3),
        decoration: BoxDecoration(
          color: unlocked ? _Zal.yellow.withOpacity(0.10) : _Zal.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: unlocked
                  ? _Zal.yellow.withOpacity(0.3)
                  : _Zal.line,
              width: 0.8),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: unlocked ? _Zal.yellow : _Zal.muted, size: 18),
            const SizedBox(height: 5),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.manrope(
                    color: unlocked ? _Zal.ink : _Zal.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 1),
            Text(label,
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _comparisonCard(PedometerProvider pedo) {
    final diff = pedo.weekDiffPercent;
    final positive = diff >= 0;
    final color = positive ? _Zal.limeDark : _Zal.rose;
    final thisWeek = pedo.weeklySteps;
    final lastWeek = pedo.lastWeekSteps;
    final maxVal = math.max(thisWeek, lastWeek).clamp(1, 1 << 30).toInt();
    final thisPct = thisWeek / maxVal;
    final lastPct = lastWeek / maxVal;

    Widget side(String title, String value, Color c, double barPct) {
      return Expanded(
        child: Column(
          children: [
            Text(value,
                style: GoogleFonts.manrope(
                    color: _Zal.ink,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.8,
                    fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 6),
            _ProgressTrack(
                value: barPct, color: c, trackColor: _Zal.line, height: 5),
            const SizedBox(height: 4),
            Text(title,
                style: GoogleFonts.inter(
                    color: c, fontSize: 10, fontWeight: FontWeight.w800)),
          ],
        ),
      );
    }

    return _PressCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: color.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(
                    positive
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                    color: color,
                    size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('НЕДЕЛЯ VS ПРОШЛАЯ',
                        style: GoogleFonts.inter(
                            color: color,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3)),
                    const SizedBox(height: 2),
                    Text('Сравнение активности',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: color.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(9)),
                child: Text('${positive ? '+' : ''}$diff%',
                    style: GoogleFonts.inter(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              side('Эта', _number(thisWeek), _Zal.peach, thisPct),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                      color: _Zal.canvas,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: _Zal.line)),
                  child: Text('vs',
                      style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 9,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              side('Прошлая', _number(lastWeek), _Zal.muted, lastPct),
            ],
          ),
        ],
      ),
    );
  }

  Widget _forecastCard(PedometerProvider pedo) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInMonth - now.day;
    return _PressCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: _Zal.blue.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12)),
            child:
            const Icon(Icons.insights_rounded, color: _Zal.blue, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ПРОГНОЗ НА МЕСЯЦ',
                    style: GoogleFonts.inter(
                        color: _Zal.blue,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3)),
                const SizedBox(height: 3),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(pedo.monthlyProjection.toStringAsFixed(0),
                        style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.6,
                            height: 1,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                    const SizedBox(width: 3),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text('км',
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text('при текущем темпе · $daysLeft дн. осталось',
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          SizedBox(
            width: 60,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 3,
              runSpacing: 3,
              children: List.generate(
                daysInMonth,
                    (i) => Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < now.day
                        ? _Zal.blue.withOpacity(0.6)
                        : _Zal.line,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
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
    return _PressCard(
      onTap: () => _openJournal(pedo, initialTab: 2),
      color: _Zal.yellow.withOpacity(0.07),
      padding: const EdgeInsets.all(15),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: _Zal.yellow, borderRadius: BorderRadius.circular(13)),
            child: const Icon(Icons.workspace_premium_rounded,
                color: _Zal.canvas, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ЛИЧНЫЙ РЕКОРД',
                    style: GoogleFonts.inter(
                        color: _Zal.yellow,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3)),
                const SizedBox(height: 3),
                Text('${_fmt(pedo.bestDaySteps)} шагов за день',
                    style: GoogleFonts.inter(
                        color: _Zal.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
                if (dateStr.isNotEmpty)
                  Text('установлен $dateStr',
                      style: GoogleFonts.inter(
                          color: _Zal.muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              color: _Zal.muted, size: 20),
        ],
      ),
    );
  }

  Widget _weeklySummary(PedometerProvider pedo) {
    final last7 = pedo.history.length >= 7
        ? pedo.history.sublist(pedo.history.length - 7)
        : pedo.history;
    final maxSteps =
    last7.map((d) => d.steps).fold<int>(0, (m, v) => math.max(m, v));
    const days = ['П', 'В', 'С', 'Ч', 'П', 'С', 'В'];
    return _PressCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                    color: _Zal.roseSoft,
                    borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.date_range_rounded,
                    color: _Zal.rose, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ИТОГИ ЗА 7 ДНЕЙ',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Flexible(
                          child: Text('${_number(pedo.weeklySteps)} шагов',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                  color: _Zal.ink,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ])),
                        ),
                        const SizedBox(width: 6),
                        const Text('·',
                            style: TextStyle(
                                color: _Zal.muted,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(width: 6),
                        Text(
                            '${pedo.weeklyDistance.toStringAsFixed(1)} км',
                            style: GoogleFonts.inter(
                                color: _Zal.rose,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (last7.isNotEmpty) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 44,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(last7.length, (i) {
                  final d = last7[i];
                  final frac = maxSteps > 0 ? d.steps / maxSteps : 0.0;
                  final reached = d.steps >= pedo.goal;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          right: i < last7.length - 1 ? 4 : 0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: 28 * frac + 3,
                            decoration: BoxDecoration(
                              color: reached
                                  ? _Zal.rose
                                  : _Zal.rose.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(days[d.date.weekday - 1],
                              style: GoogleFonts.inter(
                                  color: _Zal.muted,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _activityScore(PedometerProvider pedo) {
    return _PressCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 46,
                height: 46,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 46,
                      height: 46,
                      child: CircularProgressIndicator(
                        value:
                        (pedo.activityScore / 100).clamp(0.0, 1.0).toDouble(),
                        strokeWidth: 4,
                        backgroundColor: _Zal.line,
                        valueColor: AlwaysStoppedAnimation(_timeAccent),
                      ),
                    ),
                    Text('${pedo.activityScore}',
                        style: GoogleFonts.inter(
                            color: _timeAccent,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ИНДЕКС АКТИВНОСТИ',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3)),
                    const SizedBox(height: 2),
                    Text('из 100 · сегодня',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _miniStat('🔥', '${pedo.calories.round()}', 'ККАЛ', _Zal.peach),
              _miniStat('⏱', '${pedo.activeMinutes}', 'МИН', _Zal.rose),
              _miniStat('🚀', pedo.averageSpeed.toStringAsFixed(1), 'КМ/Ч',
                  _Zal.blue),
              _miniStat(
                  '🏆', _fmt(pedo.bestDaySteps), 'РЕКОРД', _Zal.yellow),
            ],
          ),
        ],
      ),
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
  //  03 · ПУТЬ — ТРАНССИБ
  // ═════════════════════════════════════════════════════════
  Widget _journeySection(PedometerProvider pedo) {
    return _SectionBlock(
      number: '03',
      title: 'Путь',
      subtitle: 'Москва → Владивосток · 9 300 км',
      accent: _Zal.limeDark,
      action: 'Карта',
      onAction: () => _openJourney(pedo),
      children: [_transsibCard(pedo)],
    );
  }

  Widget _transsibCard(PedometerProvider pedo) {
    const double totalRoute = 9300;
    final walked = pedo.totalDistanceKmAllTime;
    final progress = (walked / totalRoute).clamp(0.0, 1.0).toDouble();
    final remaining =
    (totalRoute - walked).clamp(0.0, totalRoute).toDouble();
    return GestureDetector(
      onTap: () => _openJourney(pedo),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_Zal.forest, _Zal.dark]),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: _Zal.line.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
                color: _Zal.lime.withOpacity(0.04),
                blurRadius: 24,
                offset: const Offset(0, 10)),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: -60,
              right: -60,
              child: IgnorePointer(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      _Zal.lime.withOpacity(0.09),
                      _Zal.lime.withOpacity(0.0),
                    ]),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                              color: Colors.white.withOpacity(0.16),
                              width: 0.8),
                        ),
                        alignment: Alignment.center,
                        child:
                        const Text('🚂', style: TextStyle(fontSize: 22)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ТРАНССИБ',
                                style: GoogleFonts.inter(
                                    color: _Zal.lime,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.4)),
                            const SizedBox(height: 2),
                            Text('Москва → Владивосток',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.manrope(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.2)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(9)),
                        child: Text(
                            '${(progress * 100).toStringAsFixed(1)}%',
                            style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ])),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(left: 56),
                    child: Text('Исследуй 30 городов России',
                        style: GoogleFonts.inter(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 11,
                            fontWeight: FontWeight.w500)),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 32,
                    child: LayoutBuilder(
                      builder: (ctx, constraints) {
                        final w = constraints.maxWidth;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 14,
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                    color:
                                    Colors.white.withOpacity(0.14),
                                    borderRadius:
                                    BorderRadius.circular(3)),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              top: 14,
                              width: w * progress,
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                      colors: [
                                        _Zal.lime,
                                        _Zal.limeDark
                                      ]),
                                  borderRadius:
                                  BorderRadius.circular(3),
                                ),
                              ),
                            ),
                            Positioned(
                              left: (w * progress)
                                  .clamp(0.0, w - 28)
                                  .toDouble(),
                              top: -2,
                              child: const Text('🚂',
                                  style: TextStyle(fontSize: 22)),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text('${walked.toStringAsFixed(1)} км пройдено',
                          style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                      const Spacer(),
                      Text('${remaining.toStringAsFixed(0)} км до цели',
                          style: GoogleFonts.inter(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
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
  //  04 · ДЕТАЛИ
  // ═════════════════════════════════════════════════════════
  Widget _detailsSection(PedometerProvider pedo) {
    final hasZones =
        (pedo.zone1Minutes + pedo.zone2Minutes + pedo.zone3Minutes) > 0;
    final hasHours = pedo.hourlySteps.isNotEmpty;
    return _SectionBlock(
      number: '04',
      title: 'Детали',
      subtitle: 'Ритм, часы и динамика',
      accent: _Zal.sage,
      children: [
        if (hasZones) ...[
          _cadenceZones(pedo),
          const SizedBox(height: 13),
        ],
        _heatmap(pedo),
        if (hasHours) ...[
          const SizedBox(height: 17),
          _hourly(pedo),
        ],
        const SizedBox(height: 13),
        _chartCard(pedo),
      ],
    );
  }

  Widget _cadenceZones(PedometerProvider pedo) {
    final z1 = pedo.zone1Minutes;
    final z2 = pedo.zone2Minutes;
    final z3 = pedo.zone3Minutes;
    final total = z1 + z2 + z3;
    return _PressCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('ЗОНЫ ИНТЕНСИВНОСТИ',
                  style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3)),
              const Spacer(),
              Text('${total.round()} мин',
                  style: GoogleFonts.inter(
                      color: _Zal.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ],
          ),
          const SizedBox(height: 14),
          _zoneRow('🐢 Прогулочная', '< 100 шаг/мин', z1, _Zal.blue),
          const SizedBox(height: 11),
          _zoneRow('🚶 Активная', '100–120 шаг/мин', z2, _Zal.yellow),
          const SizedBox(height: 11),
          _zoneRow('🏃 Быстрая', '> 120 шаг/мин', z3, _Zal.rose),
        ],
      ),
    );
  }

  Widget _zoneRow(
      String title, String subtitle, double minutes, Color accent) {
    return Row(
      children: [
        Container(
            width: 10,
            height: 10,
            decoration:
            BoxDecoration(color: accent, shape: BoxShape.circle)),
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
                  style: GoogleFonts.inter(
                      color: _Zal.muted, fontSize: 10.5)),
            ],
          ),
        ),
        Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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
        final existing = pedo.history.firstWhere(
              (h) =>
          h.date.year == d.year &&
              h.date.month == d.month &&
              h.date.day == d.day,
          orElse: () => StepDay(date: d, steps: 0),
        );
        return existing;
      });
    }
    final daysWithGoal = data.where((d) => d.steps >= pedo.goal).length;
    final now = DateTime.now();
    const months = [
      '', 'янв', 'фев', 'мар', 'апр', 'мая', 'июн',
      'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'
    ];
    const daysOfWeek = ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС'];
    return _PressCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📅', style: TextStyle(fontSize: 15)),
              const SizedBox(width: 8),
              Expanded(
                child: Text('КАЛЕНДАРЬ АКТИВНОСТИ',
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: _Zal.limeDark.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(7)),
                child: Text('$daysWithGoal из 28 с целью',
                    style: GoogleFonts.inter(
                        color: _Zal.limeDark,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('${months[now.month]} ${now.year}',
              style: GoogleFonts.inter(
                  color: _Zal.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: daysOfWeek
                .map((day) => Text(day,
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w700)))
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 7,
              mainAxisSpacing: 7,
              childAspectRatio: 1,
            ),
            itemCount: data.length,
            itemBuilder: (context, index) {
              final day = data[index];
              final ratio = pedo.goal > 0 ? day.steps / pedo.goal : 0.0;
              Color cellColor;
              Color borderColor = Colors.transparent;
              if (ratio >= 1.5) {
                cellColor = _Zal.peach.withOpacity(0.8);
              } else if (ratio >= 1.0) {
                cellColor = _Zal.limeDark.withOpacity(0.85);
              } else if (ratio >= 0.5) {
                cellColor = _Zal.limeDark.withOpacity(0.45);
              } else if (ratio > 0) {
                cellColor = _Zal.limeDark.withOpacity(0.2);
              } else {
                cellColor = _Zal.forest2;
              }
              if (index == 27) borderColor = _Zal.ink;
              return Tooltip(
                message:
                '${day.date.day}.${day.date.month} — ${day.steps} шагов',
                triggerMode: TooltipTriggerMode.tap,
                decoration: BoxDecoration(
                    color: _Zal.forest2,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _Zal.line)),
                textStyle: GoogleFonts.inter(
                    color: _Zal.ink,
                    fontSize: 10,
                    fontWeight: FontWeight.w600),
                child: Container(
                  decoration: BoxDecoration(
                    color: cellColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: borderColor, width: 1.5),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _legendBox(_Zal.forest2, '0'),
              _legendBox(_Zal.limeDark.withOpacity(0.2), 'Мало'),
              _legendBox(_Zal.limeDark.withOpacity(0.45), '50%'),
              _legendBox(_Zal.limeDark.withOpacity(0.85), '100%'),
              _legendBox(_Zal.peach.withOpacity(0.8), '150%+'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendBox(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Row(
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                  color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 4),
          Text(label,
              style: GoogleFonts.inter(
                  color: _Zal.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _hourly(PedometerProvider pedo) {
    final sortedHours = pedo.hourlySteps.keys.toList()..sort();
    final maxSteps =
    sortedHours.map((h) => pedo.hourlySteps[h] ?? 0).reduce(math.max);
    int peakHour = -1;
    for (final h in sortedHours) {
      if ((pedo.hourlySteps[h] ?? 0) == maxSteps && maxSteps > 0) {
        peakHour = h;
        break;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('⏱', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text('ПО ЧАСАМ',
                style: GoogleFonts.inter(
                    color: _Zal.muted,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3)),
            if (peakHour >= 0) ...[
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: _timeAccent.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(7)),
                child: Text('пик · $peakHour:00',
                    style: GoogleFonts.inter(
                        color: _timeAccent,
                        fontSize: 9,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 104,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: sortedHours.length,
            itemBuilder: (context, index) {
              final hour = sortedHours[index];
              final steps = pedo.hourlySteps[hour] ?? 0;
              final heightFactor = maxSteps > 0 ? steps / maxSteps : 0.0;
              final isPeak = hour == peakHour;
              return Container(
                width: 60,
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _Zal.paper,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: isPeak ? _timeAccent : _Zal.line,
                      width: isPeak ? 1.4 : 1),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 24,
                      height: 40 * heightFactor + 4,
                      decoration: BoxDecoration(
                          color: _timeAccent,
                          borderRadius: BorderRadius.circular(5)),
                    ),
                    const SizedBox(height: 7),
                    Text('$hour:00',
                        style: GoogleFonts.inter(
                            color: _Zal.muted,
                            fontSize: 9,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('$steps',
                        style: GoogleFonts.manrope(
                            color: _Zal.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -.2,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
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
        date: DateTime.now().subtract(Duration(days: 6 - i)),
        steps: 0,
      ),
    )
        : data;
    final maxData = safeData.fold<double>(
        0, (m, d) => d.steps > m ? d.steps.toDouble() : m);
    final maxY = math.max(maxData, pedo.goal.toDouble()) * 1.2;
    final avg = safeData.isEmpty
        ? 0.0
        : safeData.fold<int>(0, (s, d) => s + d.steps) / safeData.length;
    final spots = List.generate(
        safeData.length,
            (i) => FlSpot(i.toDouble(), safeData[i].steps.toDouble()));
    final bestIdx =
    safeData.indexWhere((d) => d.steps == maxData.round());
    return _PressCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                    color: _timeAccent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(9)),
                alignment: Alignment.center,
                child: const Text('📈', style: TextStyle(fontSize: 14)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ПУЛЬС НЕДЕЛИ',
                        style: GoogleFonts.inter(
                            color: _timeAccent,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3)),
                    if (avg > 0)
                      Text('среднее ${_fmt(avg.round())}',
                          style: GoogleFonts.inter(
                              color: _Zal.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ])),
                  ],
                ),
              ),
              Material(
                color: _Zal.canvas,
                borderRadius: BorderRadius.circular(9),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isMonthlyChart = !_isMonthlyChart);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: _Zal.line)),
                    child: Text(_isMonthlyChart ? '7 дней' : '30 дней',
                        style: GoogleFonts.inter(
                            color: _Zal.ink,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 170,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: (safeData.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => _Zal.forest2,
                    tooltipRoundedRadius: 8,
                    getTooltipItems: (touchedSpots) =>
                        touchedSpots.map((s) {
                          final d = safeData[s.x.toInt()];
                          return LineTooltipItem(
                            '${d.steps} шагов\n${d.date.day}.${d.date.month}',
                            GoogleFonts.inter(
                                color: _Zal.ink,
                                fontSize: 11,
                                fontWeight: FontWeight.w700),
                          );
                        }).toList(),
                  ),
                ),
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    HorizontalLine(
                      y: pedo.goal.toDouble(),
                      color: _Zal.limeDark.withOpacity(0.45),
                      strokeWidth: 1.4,
                      dashArray: [6, 6],
                      label: HorizontalLineLabel(
                        show: true,
                        alignment: Alignment.topRight,
                        style: GoogleFonts.inter(
                            color: _Zal.limeDark,
                            fontSize: 9,
                            fontWeight: FontWeight.w800),
                        labelResolver: (_) => 'ЦЕЛЬ',
                      ),
                    ),
                    if (avg > 0)
                      HorizontalLine(
                        y: avg,
                        color: _Zal.muted.withOpacity(0.35),
                        strokeWidth: 1,
                        dashArray: [3, 5],
                      ),
                  ],
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: _isMonthlyChart ? 5 : 1,
                      getTitlesWidget: (value, _) {
                        final i = value.toInt();
                        if (i < 0 || i >= safeData.length) {
                          return const SizedBox.shrink();
                        }
                        final d = safeData[i].date;
                        final text = _isMonthlyChart
                            ? '${d.day}'
                            : ['ПН', 'ВТ', 'СР', 'ЧТ', 'ПТ', 'СБ', 'ВС']
                        [d.weekday - 1];
                        final isLast = i == safeData.length - 1;
                        return Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(text,
                              style: GoogleFonts.inter(
                                  color: isLast
                                      ? _timeAccent
                                      : _Zal.muted,
                                  fontSize: 10,
                                  fontWeight: isLast
                                      ? FontWeight.w800
                                      : FontWeight.w500)),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (_) =>
                  const FlLine(color: _Zal.line, strokeWidth: 0.6),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.4,
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter:
                          (spot, percent, barData, index) {
                        final isLast = index == safeData.length - 1;
                        final isBest = index == bestIdx && maxData > 0;
                        return FlDotCirclePainter(
                          radius:
                          isLast ? 4.5 : (isBest ? 4.5 : 3.5),
                          color: isLast
                              ? _timeAccent
                              : (isBest ? _Zal.limeDark : _Zal.paper),
                          strokeWidth: 2,
                          strokeColor: isBest && !isLast
                              ? _Zal.limeDark
                              : _timeAccent,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _timeAccent.withOpacity(0.22),
                          _timeAccent.withOpacity(0.0),
                        ],
                      ),
                    ),
                    gradient: LinearGradient(
                      colors: [
                        _timeAccent.withOpacity(0.55),
                        _timeAccent
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═════════════════════════════════════════════════════════
  //  05 · НАГРАДЫ
  // ═════════════════════════════════════════════════════════
  Widget _rewardsSection(PedometerProvider pedo) {
    final quests = pedo.quests;
    return _SectionBlock(
      number: '05',
      title: 'Награды',
      subtitle: 'Квесты и достижения',
      accent: _Zal.yellow,
      action: 'Все',
      onAction: () => _openJournal(pedo, initialTab: 1),
      children: [
        if (quests.isNotEmpty) ...[
          _quests(pedo),
          const SizedBox(height: 17),
        ],
        _achievementsStrip(pedo),
      ],
    );
  }

  Widget _quests(PedometerProvider pedo) {
    final quests = pedo.quests;
    final allDone = quests.every((q) => q.isCompleted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 9),
          child: Row(
            children: [
              const Text('🎯', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Text('ЕЖЕДНЕВНЫЕ КВЕСТЫ',
                  style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3)),
              const Spacer(),
              if (allDone)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: _Zal.limeDark.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(7)),
                  child: Text('ВСЕ ✓',
                      style: GoogleFonts.inter(
                          color: _Zal.limeDark,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .6)),
                ),
            ],
          ),
        ),
        ...quests.map(
              (q) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _Zal.paper,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: q.isCompleted
                        ? _Zal.limeDark.withOpacity(0.3)
                        : _Zal.line),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                        color: q.isCompleted
                            ? _Zal.sageSoft
                            : _Zal.canvas,
                        borderRadius: BorderRadius.circular(13)),
                    alignment: Alignment.center,
                    child: Icon(
                        q.isCompleted
                            ? Icons.check_rounded
                            : Icons.flag_rounded,
                        color: q.isCompleted
                            ? _Zal.limeDark
                            : _Zal.muted,
                        size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(q.title,
                            style: GoogleFonts.inter(
                                color: q.isCompleted
                                    ? _Zal.muted
                                    : _Zal.ink,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.2,
                                decoration: q.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null)),
                        const SizedBox(height: 3),
                        Text(q.subtitle,
                            style: GoogleFonts.inter(
                                color: _Zal.muted,
                                fontSize: 11)),
                        if (!q.isCompleted) ...[
                          const SizedBox(height: 8),
                          _ProgressTrack(
                              value: q.progress,
                              color: _timeAccent,
                              trackColor: _Zal.line,
                              height: 5),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${(q.progress * 100).round()}%',
                      style: GoogleFonts.manrope(
                          color: q.isCompleted
                              ? _Zal.limeDark
                              : _timeAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.3,
                          fontFeatures: const [
                            FontFeature.tabularFigures()
                          ])),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _achievementsStrip(PedometerProvider pedo) {
    final achievements = pedo.achievements;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 9),
          child: Row(
            children: [
              const Text('🏆', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 8),
              Text('ДОСТИЖЕНИЯ',
                  style: GoogleFonts.inter(
                      color: _Zal.muted,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.3)),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                    color: _Zal.canvas,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: _Zal.line)),
                child: Text(
                    '${achievements.where((a) => a.unlocked).length}/${achievements.length}',
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [
                          FontFeature.tabularFigures()
                        ])),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 132,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: achievements.length,
            itemBuilder: (context, index) {
              final a = achievements[index];
              return Container(
                width: 100,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.symmetric(
                    vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: a.unlocked
                      ? _Zal.yellow.withOpacity(0.09)
                      : _Zal.paper,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: a.unlocked
                          ? _Zal.yellow.withOpacity(0.35)
                          : _Zal.line),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(a.emoji,
                            style: TextStyle(
                                fontSize: 26,
                                color:
                                a.unlocked ? null : _Zal.muted)),
                        const SizedBox(height: 6),
                        Text(a.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                                color:
                                a.unlocked ? _Zal.ink : _Zal.muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                height: 1.2)),
                        if (!a.unlocked) ...[
                          const SizedBox(height: 4),
                          Container(
                            height: 3,
                            decoration: BoxDecoration(
                                color: _Zal.line,
                                borderRadius:
                                BorderRadius.circular(2)),
                          ),
                        ],
                      ],
                    ),
                    if (a.unlocked && !_reduceMotion)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: AnimatedBuilder(
                            animation: _shimmerController,
                            builder: (context, child) {
                              return FractionallySizedBox(
                                widthFactor: 0.5,
                                child: Transform.translate(
                                  offset: Offset(
                                      (_shimmerController.value * 3 -
                                          1.5) *
                                          100,
                                      0),
                                  child: Transform.rotate(
                                    angle: math.pi / 4,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end:
                                          Alignment.bottomRight,
                                          colors: [
                                            Colors.white
                                                .withOpacity(0.0),
                                            Colors.white
                                                .withOpacity(0.14),
                                            Colors.white
                                                .withOpacity(0.0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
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
  //  PERMISSION
  // ═════════════════════════════════════════════════════════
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
                child: const Icon(Icons.shield_outlined,
                    color: _Zal.rose, size: 20),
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
                  child: _permBtn(
                      'БАТАРЕЯ',
                      _Zal.yellow.withOpacity(0.12),
                      _Zal.yellow,
                          () => pedo.requestBatteryOptimization())),
              const SizedBox(width: 8),
              Expanded(
                  child: _permBtn('ПОВТОРИТЬ', _Zal.canvas, _Zal.ink,
                          () => pedo.retryPermission())),
            ],
          ),
        ],
      ),
    );
  }

  Widget _permBtn(
      String label, Color bg, Color fg, VoidCallback onTap) {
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
            decoration: BoxDecoration(
                color: _Zal.yellow.withOpacity(0.18),
                shape: BoxShape.circle),
            child: const Icon(Icons.emoji_events_rounded,
                color: _Zal.yellow, size: 22),
          ),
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
      backgroundColor: _Zal.forest2,
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ));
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
                color: _Zal.yellow.withOpacity(0.18),
                borderRadius: BorderRadius.circular(13)),
            alignment: Alignment.center,
            child: Text(a.emoji, style: const TextStyle(fontSize: 22)),
          ),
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
                    style: GoogleFonts.inter(
                        color: _Zal.muted,
                        fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: _Zal.forest2,
      duration: const Duration(seconds: 4),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape:
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ));
  }

  void _showLevelUpDialog(int level) {
    HapticFeedback.heavyImpact();
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
          const EdgeInsets.symmetric(horizontal: 28),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: _dur(600),
            curve: Curves.elasticOut,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_Zal.forest, _Zal.dark]),
                borderRadius: BorderRadius.circular(30),
                border:
                Border.all(color: _Zal.lime.withOpacity(0.25)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.arrow_upward_rounded,
                      color: _Zal.lime, size: 42),
                  const SizedBox(height: 10),
                  Text('УРОВЕНЬ ПОВЫШЕН',
                      style: GoogleFonts.inter(
                          color: _Zal.lime,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2)),
                  const SizedBox(height: 16),
                  Container(
                    width: 116,
                    height: 116,
                    decoration: BoxDecoration(
                      color: _Zal.lime.withOpacity(0.08),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _Zal.lime.withOpacity(0.3)),
                    ),
                    alignment: Alignment.center,
                    child: Text('$level',
                        style: GoogleFonts.manrope(
                            color: _Zal.lime,
                            fontSize: 64,
                            fontWeight: FontWeight.w900,
                            height: 1,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ])),
                  ),
                  const SizedBox(height: 8),
                  Text(_rankForLevel(level),
                      style: GoogleFonts.inter(
                          color: Colors.white70,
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
                            borderRadius:
                            BorderRadius.circular(15)),
                      ),
                      child: Text('Продолжить',
                          style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w800)),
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
      labelStyle:
      GoogleFonts.inter(color: _Zal.muted, fontSize: 12),
      suffixText: suffix,
      suffixStyle:
      GoogleFonts.inter(color: _Zal.muted, fontSize: 13),
      filled: true,
      fillColor: _Zal.canvas,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _Zal.line, width: 1)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
          const BorderSide(color: _Zal.limeDark, width: 1.3)),
    );
  }

  Future<void> _editGoal(PedometerProvider pedo) async {
    final ctrl =
    TextEditingController(text: pedo.goal.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Zal.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22)),
        title: Text('Дневная цель',
            style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _Zal.ink,
                letterSpacing: -.5)),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          cursorColor: _Zal.limeDark,
          style: GoogleFonts.manrope(
              color: _Zal.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800),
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
                    color: _Zal.limeDark,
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
    final hCtrl = TextEditingController(
        text: pedo.heightCm.round().toString());
    final wCtrl = TextEditingController(
        text: pedo.weightKg.round().toString());
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _Zal.paper,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22)),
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
              cursorColor: _Zal.limeDark,
              style: GoogleFonts.manrope(
                  color: _Zal.ink, fontWeight: FontWeight.w800),
              decoration: _inputDec(label: 'Рост (см)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: wCtrl,
              keyboardType: TextInputType.number,
              cursorColor: _Zal.limeDark,
              style: GoogleFonts.manrope(
                  color: _Zal.ink, fontWeight: FontWeight.w800),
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
                    color: _Zal.limeDark,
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
//  SHARED WIDGETS — эталон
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
                      color: accent,
                      borderRadius: BorderRadius.circular(4))),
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
                            color: _Zal.muted,
                            fontSize: 10,
                            height: 1.2)),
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
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(label,
                                style: GoogleFonts.inter(
                                    color: _Zal.ink,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(width: 5),
                            const Icon(Icons.arrow_outward_rounded,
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
  final Color color;
  final EdgeInsets padding;
  const _PressCard({
    required this.child,
    this.onTap,
    this.color = _Zal.paper,
    this.padding = const EdgeInsets.all(14),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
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
              color: color,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _Zal.line, width: 1)),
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
                    color: color,
                    borderRadius: BorderRadius.circular(99)),
              ),
              if (progress > 0.025)
                Positioned(
                  left: (constraints.maxWidth * progress -
                      height * 0.72)
                      .clamp(0.0, constraints.maxWidth)
                      .toDouble(),
                  top: height * 0.16,
                  child: Container(
                      width: height * 0.68,
                      height: height * 0.68,
                      decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle)),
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
      {required this.icon,
        required this.color,
        required this.background});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(12),
          border:
          Border.all(color: Colors.white.withOpacity(.045))),
      child: Icon(icon, size: 17, color: color),
    );
  }
}

class _AppImage extends StatelessWidget {
  final String? path;
  final BoxFit fit;
  final Widget? fallback;
  const _AppImage(
      {this.path, this.fit = BoxFit.cover, this.fallback});

  @override
  Widget build(BuildContext context) {
    final source = path;
    final placeholder = fallback ?? const SizedBox.shrink();
    if (source == null || source.isEmpty) return placeholder;
    if (source.startsWith('assets/')) {
      return Image.asset(source,
          fit: fit, errorBuilder: (_, __, ___) => placeholder);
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
    return Image.file(File(source),
        fit: fit, errorBuilder: (_, __, ___) => placeholder);
  }
}

class _SheetFrame extends StatelessWidget {
  final Widget child;
  final double heightFactor;
  const _SheetFrame(
      {required this.child, required this.heightFactor});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.sizeOf(context).height * heightFactor,
      decoration: const BoxDecoration(
          color: _Zal.canvas,
          borderRadius:
          BorderRadius.vertical(top: Radius.circular(30))),
      child: SafeArea(
        top: false,
        child: Padding(
            padding: const EdgeInsets.fromLTRB(19, 10, 19, 10),
            child: child),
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
            borderRadius: BorderRadius.circular(5))),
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
          padding:
          const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                  width: 39,
                  height: 39,
                  decoration: BoxDecoration(
                      color: _Zal.canvas,
                      borderRadius: BorderRadius.circular(13)),
                  child: Icon(icon, color: _Zal.lime, size: 19)),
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
                      ])),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
              const Icon(Icons.chevron_right_rounded,
                  color: _Zal.muted, size: 20),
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
          Text('Фон экрана шагов',
              style: GoogleFonts.manrope(
                  color: _Zal.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text('${backgrounds.length} природных сюжетов',
              style: GoogleFonts.inter(
                  color: _Zal.muted, fontSize: 10.5)),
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
                            fallback: const ColoredBox(
                                color: _Zal.forest2)),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Color(0xB9000000)
                              ],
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
                                      fontWeight:
                                      FontWeight.w800)),
                            ),
                            if (isSelected)
                              const Icon(
                                  Icons.check_circle_rounded,
                                  color: _Zal.lime,
                                  size: 15),
                          ]),
                        ),
                        if (isSelected)
                          Positioned.fill(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: _Zal.lime, width: 3),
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

// ═══════════════════════════════════════════════════════════════════
//  MULTI-RING PAINTER — адаптирован под тёмную палитру
// ═══════════════════════════════════════════════════════════════════
class _MultiRingPainter extends CustomPainter {
  final double stepProgress;
  final double distanceProgress;
  final double calorieProgress;
  final double activeProgress;
  final Color stepColor;

  _MultiRingPainter({
    required this.stepProgress,
    required this.distanceProgress,
    required this.calorieProgress,
    required this.activeProgress,
    required this.stepColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final s = size.width;
    final stroke = s * 0.034;
    _drawRing(canvas, center, s * 0.460, stroke, stepProgress, stepColor);
    _drawRing(canvas, center, s * 0.390, stroke, distanceProgress, _Zal.blue);
    _drawRing(canvas, center, s * 0.320, stroke, calorieProgress, _Zal.peach);
    _drawRing(canvas, center, s * 0.250, stroke, activeProgress, _Zal.rose);
  }

  void _drawRing(Canvas canvas, Offset center, double radius,
      double stroke, double progress, Color color) {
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
          old.stepColor != stepColor;
}

// ═══════════════════════════════════════════════════════════════════
//  CONFETTI — собственный painter, как в эталоне HomeScreen
// ═══════════════════════════════════════════════════════════════════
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